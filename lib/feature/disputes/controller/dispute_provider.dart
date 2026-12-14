import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/feature/disputes/models/dispute_models.dart';
import 'package:foam_mobile/utils/values.dart';
import 'package:http/http.dart' as http;

class DisputeProvider extends ChangeNotifier {
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  List<DisputeModel> _disputes = [];
  DisputeModel? _selected;

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  List<DisputeModel> get disputes => _disputes;
  DisputeModel? get selected => _selected;

  Map<String, String> get _headers => {
        "Authorization": "Bearer ${HiveClass.getToken()}",
        "Accept": "application/json",
        "Content-Type": "application/json",
      };

  Future<void> fetchMyDisputes() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await http.get(
        Uri.parse("${Constants.url}/api/disputes/my"),
        headers: _headers,
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List list = data['disputes'] ?? [];
        _disputes = list
            .whereType<Map>()
            .map((e) => DisputeModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } else {
        _errorMessage = _parseError(res.body, 'Could not load your disputes');
      }
    } catch (e) {
      debugPrint("Error fetching disputes: $e");
      _errorMessage = 'Network error. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> fetchDispute(String id) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await http.get(
        Uri.parse("${Constants.url}/api/disputes/$id"),
        headers: _headers,
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['dispute'] is Map) {
          _selected =
              DisputeModel.fromJson(Map<String, dynamic>.from(data['dispute']));
        }
      } else {
        _errorMessage = _parseError(res.body, 'Could not load this dispute');
      }
    } catch (e) {
      debugPrint("Error fetching dispute: $e");
      _errorMessage = 'Network error. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Returns the created dispute on success, or null on failure
  /// ([errorMessage] carries the reason).
  Future<DisputeModel?> createDispute({
    required String category,
    required String subject,
    required String details,
    List<String> evidenceUrls = const [],
    String? againstUserId,
    String? orderId,
    String? serviceRequestId,
    String? serviceJobId,
    String? paymentRef,
    double? amount,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final res = await http.post(
        Uri.parse("${Constants.url}/api/disputes"),
        headers: _headers,
        body: jsonEncode({
          "category": category,
          "subject": subject,
          "details": details,
          "evidenceUrls": evidenceUrls,
          if (againstUserId != null) "againstUserId": againstUserId,
          if (orderId != null) "orderId": orderId,
          if (serviceRequestId != null) "serviceRequestId": serviceRequestId,
          if (serviceJobId != null) "serviceJobId": serviceJobId,
          if (paymentRef != null) "paymentRef": paymentRef,
          if (amount != null) "amount": amount,
        }),
      );

      if (res.statusCode == 201 || res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final created = data['dispute'] is Map
            ? DisputeModel.fromJson(
                Map<String, dynamic>.from(data['dispute']))
            : null;
        if (created != null) {
          _disputes = [created, ..._disputes];
        }
        return created;
      }
      _errorMessage = _parseError(res.body, 'Could not submit your dispute');
      return null;
    } catch (e) {
      debugPrint("Error creating dispute: $e");
      _errorMessage = 'Network error. Please try again.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Upsert a dispute pushed over the socket so lists/details stay fresh.
  void upsertFromSocket(Map<String, dynamic> data) {
    final id = data['disputeId'];
    if (id is! String) return;
    final index = _disputes.indexWhere((d) => d.id == id);
    if (index == -1) return; // unknown dispute; a refresh will pull it in
    final status = data['status'];
    if (status is String) {
      _disputes[index] = _disputes[index].copyWith(
        status: status,
        resolution: data['resolution'] is String ? data['resolution'] : null,
      );
      if (_selected?.id == id) _selected = _disputes[index];
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _parseError(String body, String fallback) {
    try {
      final data = jsonDecode(body);
      if (data is Map && data['error'] is String) return data['error'];
      if (data is Map && data['message'] is String) return data['message'];
    } catch (_) {}
    return fallback;
  }
}
