import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';
import 'package:foam_mobile/feature/service_provider/models/service_provider_models.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_main_screen.dart';
import 'package:foam_mobile/feature/service_provider/views/sp_registration_screen.dart';
import 'package:foam_mobile/feature/vendor/models/vendor_models.dart';
import 'package:foam_mobile/feature/vendor/onboarding/vendor_pending_verification_screen.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:http/http.dart' as http;

class ServiceProviderProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;
  String? get lastError => _errorMessage;

  String? _lastResolveError;
  String? get lastResolveError => _lastResolveError;

  List<PaystackBankModel> _paystackBanks = [];
  List<PaystackBankModel> get paystackBanks => _paystackBanks;

  ServiceProviderProfile? _profile;
  ServiceProviderProfile? get profile => _profile;

  List<ServiceRequestModel> _incomingRequests = [];
  List<ServiceRequestModel> get incomingRequests => _incomingRequests;

  List<ServiceJobModel> _jobs = [];
  List<ServiceJobModel> get jobs => _jobs;

  List<ProviderTransactionItem> _transactions = [];
  List<ProviderTransactionItem> get transactions => _transactions;

  double _walletBalance = 0.0;
  double get walletBalance => _walletBalance;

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

  /// 1. Register as Service Provider
  Future<bool> registerProvider({
    required String businessName,
    String? description,
    String? photoUrl,
    required double coverageLatitude,
    required double coverageLongitude,
    double coverageRadiusKm = 15.0,
    String? bankName,
    String? bankCode,
    String? bankAccountNumber,
    String? bankAccountName,
    List<Map<String, dynamic>>? offerings,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/register');
      final payload = {
        'businessName': businessName,
        'description': description,
        'photoUrl': photoUrl,
        'coverageLatitude': coverageLatitude,
        'coverageLongitude': coverageLongitude,
        'coverageRadiusKm': coverageRadiusKm,
        'bankName': bankName,
        'bankCode': bankCode,
        'bankAccountNumber': bankAccountNumber,
        'bankAccountName': bankAccountName,
        'offerings': offerings,
      };

      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        if (data['provider'] != null) {
          _profile = ServiceProviderProfile.fromJson(data['provider']);
          notifyListeners();
          return true;
        }
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Registration failed');
      }
    } catch (e) {
      _setError('Error registering as service provider: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 2. Fetch Provider Profile
  Future<void> fetchProfile() async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/profile');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['hasProfile'] == true && data['provider'] != null) {
          _profile = ServiceProviderProfile.fromJson(data['provider']);
          _walletBalance = _profile!.walletBalance;
          notifyListeners();
        } else {
          _profile = null;
          notifyListeners();
        }
      }
    } catch (e) {
      _setError('Error loading profile: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// 2b. Save or continue onboarding draft (mirrors VendorProvider.saveOnboardingDraft)
  Future<bool> saveOnboardingDraft({
    String? businessName,
    String? description,
    String? firstName,
    String? lastName,
    String? phone,
    String? photoUrl,
    double? coverageLatitude,
    double? coverageLongitude,
    double? coverageRadiusKm,
    String? idDocUrl,
    String? cacDocUrl,
    String? proofOfAddressUrl,
    String? bankName,
    String? bankCode,
    String? bankAccountNumber,
    String? bankAccountName,
    List<Map<String, dynamic>>? offerings,
    Map<String, dynamic>? operatingHours,
    bool isFinalSubmit = false,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/onboarding/draft');
      final payload = <String, dynamic>{
        if (businessName != null) 'businessName': businessName,
        if (description != null) 'description': description,
        if (firstName != null) 'firstName': firstName,
        if (lastName != null) 'lastName': lastName,
        if (phone != null) 'phone': phone,
        if (photoUrl != null) 'photoUrl': photoUrl,
        if (coverageLatitude != null) 'coverageLatitude': coverageLatitude,
        if (coverageLongitude != null) 'coverageLongitude': coverageLongitude,
        if (coverageRadiusKm != null) 'coverageRadiusKm': coverageRadiusKm,
        if (idDocUrl != null) 'idDocUrl': idDocUrl,
        if (cacDocUrl != null) 'cacDocUrl': cacDocUrl,
        if (proofOfAddressUrl != null) 'proofOfAddressUrl': proofOfAddressUrl,
        if (bankName != null) 'bankName': bankName,
        if (bankCode != null) 'bankCode': bankCode,
        if (bankAccountNumber != null) 'bankAccountNumber': bankAccountNumber,
        if (bankAccountName != null) 'bankAccountName': bankAccountName,
        if (offerings != null) 'offerings': offerings,
        if (operatingHours != null) 'operatingHours': operatingHours,
        'isFinalSubmit': isFinalSubmit,
      };

      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        if (data['provider'] != null) {
          _profile = ServiceProviderProfile.fromJson(data['provider']);
          _walletBalance = _profile!.walletBalance;
          notifyListeners();
        }
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to save draft');
      }
    } catch (e) {
      _setError('Error saving onboarding draft: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 2c. Fetch Nigerian banks from Paystack API
  Future<List<PaystackBankModel>> fetchPaystackBanks() async {
    if (_paystackBanks.isNotEmpty) return _paystackBanks;
    try {
      final res = await http.get(
        Uri.parse('${Constants.url}/api/payment/banks'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['banks'] is List) {
          _paystackBanks = (data['banks'] as List)
              .map((b) => PaystackBankModel.fromJson(b))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('Error fetching Paystack banks: $e');
    }
    return _paystackBanks;
  }

  /// 2d. Resolve and verify account number with bank code via Paystack
  Future<String?> resolvePaystackAccount({
    required String accountNumber,
    required String bankCode,
  }) async {
    _lastResolveError = null;
    try {
      final res = await http.post(
        Uri.parse('${Constants.url}/api/payment/resolve-account'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'account_number': accountNumber,
          'bank_code': bankCode,
        }),
      );
      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['status'] == true) {
        return data['accountName'] as String?;
      }
      _lastResolveError = data['error']?.toString() ?? 'Could not resolve bank account';
    } catch (e) {
      _lastResolveError = 'Error verifying account: $e';
    }
    return null;
  }

  /// 2e. Check verification status and navigate appropriately (mirrors VendorProvider)
  Future<void> checkAndNavigateToServiceProvider(BuildContext context) async {
    final token = HiveClass.getToken();
    if (token.isEmpty) {
      Navigator.of(context, rootNavigator: true).pushNamed(SPRegistrationScreen.id);
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    await fetchProfile();

    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    if (_profile != null && _profile!.isApproved) {
      Navigator.pushNamed(context, SPMainScreen.id);
    } else if (_profile != null &&
        (_profile!.isPending || _profile!.isRejected) &&
        (_profile!.bankAccountNumber?.isNotEmpty == true)) {
      Navigator.pushNamed(context, VendorPendingVerificationScreen.id);
    } else {
      Navigator.pushNamed(context, SPRegistrationScreen.id);
    }
  }

  /// 3. Fetch Incoming Service Requests
  Future<void> fetchRequests() async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/requests');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['requests'] is List) {
          _incomingRequests = (data['requests'] as List)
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

  /// 4. Send Quote on a Request
  Future<bool> sendQuote({
    required String requestId,
    required double amount,
    String? breakdown,
    double? estimatedHours,
    String? message,
  }) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/requests/$requestId/quote');
      final payload = {
        'amount': amount,
        'breakdown': breakdown,
        'estimatedHours': estimatedHours,
        'message': message,
      };

      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode(payload),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        await fetchRequests();
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Failed to send quote');
      }
    } catch (e) {
      _setError('Error sending quote: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 5. Fetch Provider Jobs
  Future<void> fetchJobs() async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/jobs');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['jobs'] is List) {
          _jobs = (data['jobs'] as List)
              .map((j) => ServiceJobModel.fromJson(j as Map<String, dynamic>))
              .toList();
          notifyListeners();
        }
      }
    } catch (e) {
      _setError('Error loading jobs: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// 6. Mark Job Started
  Future<bool> startJob(String jobId) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/jobs/$jobId/start');
      final res = await http.patch(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        await fetchJobs();
        return true;
      }
    } catch (e) {
      _setError('Error starting job: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 7. Mark Job Complete
  Future<bool> completeJob(String jobId) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/jobs/$jobId/complete');
      final res = await http.patch(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        await fetchJobs();
        return true;
      }
    } catch (e) {
      _setError('Error completing job: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }

  /// 8. Fetch Provider Wallet & Transactions
  Future<void> fetchWallet() async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/wallet');
      final res = await http.get(uri, headers: _getHeaders());

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        _walletBalance = (data['walletBalance'] as num?)?.toDouble() ?? 0.0;
        if (data['transactions'] is List) {
          _transactions = (data['transactions'] as List)
              .map((t) => ProviderTransactionItem.fromJson(t as Map<String, dynamic>))
              .toList();
        }
        notifyListeners();
      }
    } catch (e) {
      _setError('Error loading wallet: $e');
    } finally {
      _setLoading(false);
    }
  }

  /// 9. Request Bank Withdrawal
  Future<bool> requestWithdrawal(double amount) async {
    _setLoading(true);
    _setError(null);

    try {
      final uri = Uri.parse('${Constants.url}/api/service-provider/wallet/withdraw');
      final res = await http.post(
        uri,
        headers: _getHeaders(),
        body: jsonEncode({'amount': amount}),
      );

      if (res.statusCode == 200) {
        await fetchWallet();
        return true;
      } else {
        final data = jsonDecode(res.body);
        _setError(data['error'] ?? 'Withdrawal failed');
      }
    } catch (e) {
      _setError('Error requesting withdrawal: $e');
    } finally {
      _setLoading(false);
    }
    return false;
  }
}
