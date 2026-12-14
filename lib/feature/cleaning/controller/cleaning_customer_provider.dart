import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:http/http.dart' as http;

class CleaningCustomerProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<NearbyServiceProvider> _providers = [];
  List<NearbyServiceProvider> get providers => _providers;

  NearbyServiceProvider? _selectedProvider;
  NearbyServiceProvider? get selectedProvider => _selectedProvider;

  List<ServiceRequestModel> _myRequests = [];
  List<ServiceRequestModel> get myRequests => _myRequests;

  ServiceRequestModel? _currentRequest;
  ServiceRequestModel? get currentRequest => _currentRequest;

  List<QuoteMessage> _currentThread = [];
  List<QuoteMessage> get currentThread => _currentThread;

  ServiceJobModel? _currentJob;
  ServiceJobModel? get currentJob => _currentJob;

  void _setLoading(bool val) {
    _isLoading = val;
    notifyListeners();
  }

  void _setError(String? msg) {
    _errorMessage = msg;
    notifyListeners();
  }

  Map<String, String> _getHeaders() {
    final token = HiveClass.getToken();
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// 1. Fetch nearby cleaning service providers
  Future<void> fetchNearbyProviders({double? lat, double? lng, double? radius}) async {
    _setLoading(true);
    _setError(null);

    final latitude = lat ?? 6.4474;
    final longitude = lng ?? 3.4723;
    final r = radius ?? 30.0;

    try {
      final uri = Uri.parse(
        '${Constants.url}/api/service-providers/nearby?lat=$latitude&lng=$longitude&radius=$r',
      );
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['providers'] is List) {
          _providers = (data['providers'] as List)
              .map((p) => NearbyServiceProvider.fromJson(p as Map<String, dynamic>))
              .toList();
        }
      } else {
        _setError('Failed to load nearby providers (${res.statusCode})');
      }
    } catch (e) {
      _setError('Error fetching providers: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// 2. Fetch specific provider details
  Future<NearbyServiceProvider?> fetchProviderDetails(String providerId) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-providers/$providerId');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['provider'] != null) {
          _selectedProvider = NearbyServiceProvider.fromJson(data['provider']);
          notifyListeners();
          return _selectedProvider;
        }
      }
    } catch (e) {
      _setError('Error fetching provider details: $e');
    } finally {
      _setLoading(false);
    }
    return null;
  }

  /// 3. Submit a Request for Quote (RFQ)
  Future<ServiceRequestModel?> submitRequest({
    required String providerId,
    required String serviceTitle,
    required String description,
    required String serviceAddress,
    double? latitude,
    double? longitude,
    required DateTime preferredDate,
    String? preferredTime,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests');
      final payload = {
        'providerId': providerId,
        'serviceTitle': serviceTitle,
        'description': description,
        'serviceAddress': serviceAddress,
        'latitude': latitude,
        'longitude': longitude,
        'preferredDate': preferredDate.toIso8601String(),
        'preferredTime': preferredTime,
      };

      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        if (data['request'] != null) {
          final newReq = ServiceRequestModel.fromJson(data['request']);
          _currentRequest = newReq;
          _myRequests.insert(0, newReq);
          notifyListeners();
          return newReq;
        }
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to submit request');
      }
    } catch (e) {
      _setError('Error submitting quote request: $e');
    } finally {
      _setLoading(false);
    }
    return null;
  }

  /// 4. Fetch customer's service requests
  Future<void> fetchMyRequests() async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/my-requests');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['requests'] is List) {
          _myRequests = (data['requests'] as List)
              .map((r) => ServiceRequestModel.fromJson(r as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      _setError('Error loading requests: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// 5. Fetch full negotiation thread for a request
  Future<void> fetchThread(String requestId) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/$requestId/thread');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['request'] != null) {
          _currentRequest = ServiceRequestModel.fromJson(data['request']);
        }
        if (data['thread'] is List) {
          _currentThread = (data['thread'] as List)
              .map((q) => QuoteMessage.fromJson(q as Map<String, dynamic>))
              .toList();
        }
        notifyListeners();
      }
    } catch (e) {
      _setError('Error loading negotiation thread: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// 6. Accept a quote
  Future<bool> acceptQuote({required String requestId, String? quoteId}) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/$requestId/accept');
      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode({'quoteId': quoteId}),
      );

      if (res.statusCode == 200) {
        await fetchThread(requestId);
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to accept quote');
      }
    } catch (e) {
      _setError('Error accepting quote: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 7. Decline a quote with a counter-offer reason
  Future<bool> declineQuote({required String requestId, required String reason}) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/$requestId/decline');
      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode({'reason': reason}),
      );

      if (res.statusCode == 200) {
        await fetchThread(requestId);
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to decline quote');
      }
    } catch (e) {
      _setError('Error declining quote: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 8a. Initialize Paystack checkout for an accepted quote.
  /// Returns {reference, authorization_url} or null on failure.
  Future<Map<String, dynamic>?> initializeQuotePayment(String requestId) async {
    _setError(null);
    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/$requestId/pay/initialize');
      final res = await http.post(uri, headers: _getHeaders());

      final data = jsonDecode(res.body);
      if (res.statusCode == 200) {
        return {
          'reference': data['reference'],
          'authorization_url': data['authorization_url'],
        };
      }
      _setError(data['message'] ?? data['error'] ?? 'Failed to start card payment');
    } catch (e) {
      _setError('Error starting card payment: $e');
    }
    return null;
  }

  /// 8. Pay for an agreed quote
  Future<bool> payQuote({
    required String requestId,
    required String paymentMethod,
    String? reference,
    String? token,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/$requestId/pay');
      final payload = {
        'paymentMethod': paymentMethod,
        if (reference != null) 'reference': reference,
        if (reference != null) 'paystackReference': reference,
        if (token != null) 'token': token,
      };

      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['job'] != null) {
          _currentJob = ServiceJobModel.fromJson(data['job']);
        }
        await fetchThread(requestId);
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['message'] ?? data['error'] ?? 'Payment failed');
      }
    } catch (e) {
      _setError('Error completing payment: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 9. Fetch Job Tracking Status
  Future<ServiceJobModel?> fetchJob(String jobId) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/jobs/$jobId');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['job'] != null) {
          _currentJob = ServiceJobModel.fromJson(data['job']);
          notifyListeners();
          return _currentJob;
        }
      }
    } catch (e) {
      _setError('Error fetching job: $e');
    } finally {
      _setLoading(false);
    }
    return null;
  }

  /// 10. Confirm job completed (releases payment)
  Future<bool> confirmJob(String jobId) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/jobs/$jobId/confirm');
      final res = await http.patch(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        await fetchJob(jobId);
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to confirm job');
      }
    } catch (e) {
      _setError('Error confirming job: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 11. Rate and review completed service
  Future<bool> submitReview({
    required String jobId,
    required double rating,
    String? comment,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-requests/jobs/$jobId/review');
      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode({
          'rating': rating,
          'comment': comment,
        }),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to submit review');
      }
    } catch (e) {
      _setError('Error submitting review: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }
}
