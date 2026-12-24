import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:foam_mobile/core/hive/hive.dart';
import 'package:foam_mobile/core/services/notification_service.dart';
import 'package:foam_mobile/core/services/socket_service.dart';
import 'package:foam_mobile/feature/rider/models/rider_models.dart';
import 'package:foam_mobile/feature/rider/views/rider_dashboard_screen.dart';
import 'package:foam_mobile/feature/rider/views/rider_registration_screen.dart';
import 'package:foam_mobile/feature/schedule_pickup/models/rate_model.dart';
import 'package:foam_mobile/utils/values.dart';

class RiderProvider extends ChangeNotifier {
  RiderProfile? _currentRider;
  String? _token;
  bool _isLoading = false;
  String? _errorMessage;

  List<AvailableRide> _availableRides = [];
  ActiveRide? _currentActiveRide;
  List<RiderDeliveryHistoryItem> _history = [];
  List<RiderTransactionItem> _transactions = [];
  double _walletBalance = 0.0;
  List<RateModel> _reviews = [];
  RatingSummary _ratingSummary = const RatingSummary();

  List<RateModel> get reviews => _reviews;
  RatingSummary get ratingSummary => _ratingSummary;

  RiderProfile? get currentRider => _currentRider;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<AvailableRide> get availableRides => _availableRides;
  ActiveRide? get currentActiveRide => _currentActiveRide;
  List<RiderDeliveryHistoryItem> get history => _history;
  List<RiderTransactionItem> get transactions => _transactions;
  double get walletBalance => _walletBalance;

  bool get isRegistered => _currentRider != null;
  bool get isApproved => _currentRider?.isApproved ?? false;
  bool get isPending => _currentRider?.approvalStatus == 'PENDING';
  bool get isOnline => _currentRider?.isOnline ?? false;

  String get _baseUrl {
    String url = Constants.url;
    // Replace localhost with 10.0.2.2 on Android emulator if needed, or keep standard
    if (kIsWeb) return 'http://127.0.0.1:8545';
    return url;
  }

  Map<String, String> get _authHeaders {
    final activeToken = (_token != null && _token!.isNotEmpty) ? _token! : HiveClass.getToken();
    return {
      'Content-Type': 'application/json',
      if (activeToken.isNotEmpty) 'Authorization': 'Bearer $activeToken',
    };
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Clear the whole rider session (sign out).
  void clearSession() {
    _currentRider = null;
    _token = null;
    _currentActiveRide = null;
    _availableRides = [];
    _history = [];
    _transactions = [];
    _walletBalance = 0.0;
    _reviews = [];
    _ratingSummary = const RatingSummary();
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Drop a stale local active ride without touching the backend.
  void discardActiveRide() {
    _currentActiveRide = null;
    notifyListeners();
  }

  void setCurrentRiderForTesting(RiderProfile profile, {String? token}) {
    _currentRider = profile;
    _token = token ?? 'mock_rider_token';
    _walletBalance = profile.walletBalance;
    notifyListeners();
  }

  void setActiveRideForTesting(ActiveRide ride) {
    _currentActiveRide = ride;
    notifyListeners();
  }

  /// Fetch rider profile using active rider or user token
  Future<RiderProfile?> fetchRiderProfile() async {
    try {
      final activeToken = (_token != null && _token!.isNotEmpty) ? _token! : HiveClass.getToken();
      if (activeToken.isEmpty) return null;

      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/rider/profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $activeToken',
            },
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['rider'] != null) {
          _currentRider = RiderProfile.fromJson(data['rider']);
          _walletBalance = _currentRider!.walletBalance;
          notifyListeners();
          return _currentRider;
        }
      } else if (response.statusCode == 404) {
        // User is not registered as a rider yet
        _currentRider = null;
        notifyListeners();
        return null;
      }
    } catch (_) {}
    return _currentRider;
  }

  /// Check verification status and navigate appropriately (mirroring checkAndNavigateToVendor)
  Future<void> checkAndNavigateToRider(BuildContext context) async {
    final token = HiveClass.getToken();
    if (token.isEmpty) {
      Navigator.pushNamed(context, '/log_in');
      return;
    }

    // Show lightweight loader
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      ),
    );

    await fetchRiderProfile();

    if (!context.mounted) return;
    Navigator.of(context, rootNavigator: true).pop(); // dismiss loader

    if (_currentRider != null) {
      final status = _currentRider!.approvalStatus.toUpperCase();
      if (status == 'APPROVED') {
        Navigator.pushNamed(context, RiderDashboardScreen.id);
      } else if (status == 'PENDING') {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.hourglass_top_rounded, color: AppColors.tertiary, size: 28),
                const SizedBox(width: 8),
                Text(
                  'Application Pending',
                  style: FoamText.titleLg(),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your rider application has been received and is currently under administrative review.',
                  style: FoamText.bodyLg(),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.onTertiaryContainer),
                  ),
                  child: Text(
                    'Once approved by Foam Administrators, dispatch broadcast rides will become available to accept.',
                    style: FoamText.bodyMd(color: AppColors.onTertiaryContainer),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Dismiss', style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, RiderDashboardScreen.id);
                },
                child: Text(
                  'View Dashboard',
                  style: FoamText.titleMd(color: AppColors.onPrimary),
                ),
              ),
            ],
          ),
        );
      } else if (status == 'REJECTED') {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Icon(Icons.cancel_rounded, color: AppColors.error, size: 28),
                const SizedBox(width: 8),
                Text(
                  'Application Declined',
                  style: FoamText.titleLg(),
                ),
              ],
            ),
            content: Text(
              'Your rider application was not approved. You can review your details and re-apply.',
              style: FoamText.bodyLg(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Close', style: FoamText.labelMd(color: AppColors.onSurfaceVariant)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, RiderRegistrationScreen.id);
                },
                child: Text(
                  'Update & Reapply',
                  style: FoamText.titleMd(color: AppColors.onPrimary),
                ),
              ),
            ],
          ),
        );
      } else {
        Navigator.pushNamed(context, RiderDashboardScreen.id);
      }
    } else {
      // User is not yet a rider -> Navigate to RiderRegistrationScreen
      Navigator.pushNamed(context, RiderRegistrationScreen.id);
    }
  }

  /// Register a new Rider (or register an existing user as a Rider)
  Future<bool> register({
    required String name,
    required String phone,
    String? email,
    String? password,
    String? profileImageUrl,
    String? driverLicenseUrl,
    required String vehicleType,
    required String vehiclePlate,
    String? licenseNumber,
    String? homeAddress,
    String? guarantorName,
    String? guarantorPhone,
    String? guarantorRelationship,
    String? guarantorAddress,
    double? coverageLatitude,
    double? coverageLongitude,
    double coverageRadiusKm = 10.0,
    String? coverageRoute,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final headers = _authHeaders;
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/rider/register'),
            headers: headers,
            body: jsonEncode({
              'name': name.trim(),
              'phone': phone.trim(),
              'email': email?.trim(),
              if (password != null && password.isNotEmpty) 'password': password,
              if (profileImageUrl != null && profileImageUrl.isNotEmpty) 'profileImageUrl': profileImageUrl.trim(),
              if (driverLicenseUrl != null && driverLicenseUrl.isNotEmpty) 'driverLicenseUrl': driverLicenseUrl.trim(),
              'vehicleType': vehicleType.toUpperCase(),
              'vehiclePlate': vehiclePlate.trim(),
              'licenseNumber': licenseNumber?.trim(),
              if (homeAddress != null && homeAddress.isNotEmpty) 'homeAddress': homeAddress.trim(),
              if (guarantorName != null && guarantorName.isNotEmpty) 'guarantorName': guarantorName.trim(),
              if (guarantorPhone != null && guarantorPhone.isNotEmpty) 'guarantorPhone': guarantorPhone.trim(),
              if (guarantorRelationship != null && guarantorRelationship.isNotEmpty) 'guarantorRelationship': guarantorRelationship.trim(),
              if (guarantorAddress != null && guarantorAddress.isNotEmpty) 'guarantorAddress': guarantorAddress.trim(),
              'coverageLatitude': coverageLatitude ?? 4.8633,
              'coverageLongitude': coverageLongitude ?? 7.0292,
              'coverageRadiusKm': coverageRadiusKm,
              if (coverageRoute != null) 'coverageRoute': coverageRoute,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (data['rider'] != null) {
          _currentRider = RiderProfile.fromJson(data['rider']);
          _token = data['token'];
          if (HiveClass.getToken().isEmpty && data['userToken'] != null) {
            HiveClass.insertToken(data['userToken'].toString());
          }
          final pushId = data['user']?['id'] ??
              data['rider']?['userId'] ??
              data['rider']?['id'];
          if (pushId != null && pushId.toString().isNotEmpty) {
            NotificationService.registerUser(pushId);
            SocketService.connect();
          }
        }
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['error'] ?? 'Registration failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      // Local fallback for offline mode
      _currentRider = RiderProfile(
        id: '101',
        name: name,
        phone: phone,
        email: email,
        profileImageUrl: profileImageUrl,
        driverLicenseUrl: driverLicenseUrl,
        vehicleType: vehicleType,
        vehiclePlate: vehiclePlate,
        licenseNumber: licenseNumber,
        homeAddress: homeAddress,
        guarantorName: guarantorName,
        guarantorPhone: guarantorPhone,
        guarantorRelationship: guarantorRelationship,
        guarantorAddress: guarantorAddress,
        coverageLatitude: coverageLatitude ?? 4.8633,
        coverageLongitude: coverageLongitude ?? 7.0292,
        coverageRadiusKm: coverageRadiusKm,
        approvalStatus: 'PENDING',
        isOnline: false,
      );
      _token = 'offline_token';
      _isLoading = false;
      notifyListeners();
      return true;
    }
  }

  /// Login Rider
  Future<bool> login(String identifier, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/rider/login'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'identifier': identifier.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == true) {
        _token = data['token'];
        if (data['rider'] != null) {
          _currentRider = RiderProfile.fromJson(data['rider']);
          _walletBalance = _currentRider!.walletBalance;
          if (HiveClass.getToken().isEmpty && data['token'] != null) {
            HiveClass.insertToken(data['token'].toString());
          }
          final pushId = data['rider']?['userId'] ?? data['rider']?['id'];
          if (pushId != null && pushId.toString().isNotEmpty) {
            NotificationService.registerUser(pushId);
            SocketService.connect();
          }
        }
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['error'] ?? 'Invalid credentials';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Network connection failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Toggle Online/Offline Status
  Future<bool> toggleOnlineStatus(bool online) async {
    if (_currentRider == null) return false;

    try {
      final response = await http
          .patch(
            Uri.parse('$_baseUrl/api/rider/status'),
            headers: _authHeaders,
            body: jsonEncode({'isOnline': online}),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['rider'] != null) {
          _currentRider = RiderProfile.fromJson(data['rider']);
        }
      } else {
        // Fallback update
        _currentRider = RiderProfile(
          id: _currentRider!.id,
          name: _currentRider!.name,
          phone: _currentRider!.phone,
          email: _currentRider!.email,
          vehicleType: _currentRider!.vehicleType,
          vehiclePlate: _currentRider!.vehiclePlate,
          licenseNumber: _currentRider!.licenseNumber,
          coverageLatitude: _currentRider!.coverageLatitude,
          coverageLongitude: _currentRider!.coverageLongitude,
          coverageRadiusKm: _currentRider!.coverageRadiusKm,
          approvalStatus: _currentRider!.approvalStatus,
          isOnline: online,
          rating: _currentRider!.rating,
          totalRides: _currentRider!.totalRides,
          walletBalance: _currentRider!.walletBalance,
        );
      }
    } catch (_) {
      // Local offline state update
      _currentRider = RiderProfile(
        id: _currentRider!.id,
        name: _currentRider!.name,
        phone: _currentRider!.phone,
        email: _currentRider!.email,
        vehicleType: _currentRider!.vehicleType,
        vehiclePlate: _currentRider!.vehiclePlate,
        licenseNumber: _currentRider!.licenseNumber,
        coverageLatitude: _currentRider!.coverageLatitude,
        coverageLongitude: _currentRider!.coverageLongitude,
        coverageRadiusKm: _currentRider!.coverageRadiusKm,
        approvalStatus: _currentRider!.approvalStatus,
        isOnline: online,
        rating: _currentRider!.rating,
        totalRides: _currentRider!.totalRides,
        walletBalance: _currentRider!.walletBalance,
      );
    }
    notifyListeners();
    return true;
  }

  /// Update Rider Coverage Area & Radius
  Future<bool> updateCoverage({
    required double latitude,
    required double longitude,
    required double radiusKm,
    String? routeDescription,
  }) async {
    if (_currentRider == null) return false;

    try {
      final response = await http
          .patch(
            Uri.parse('$_baseUrl/api/rider/status'),
            headers: _authHeaders,
            body: jsonEncode({
              'coverageLatitude': latitude,
              'coverageLongitude': longitude,
              'coverageRadiusKm': radiusKm,
              if (routeDescription != null) 'coverageRoute': routeDescription,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['rider'] != null) {
          _currentRider = RiderProfile.fromJson(data['rider']);
        }
      } else {
        _currentRider = RiderProfile(
          id: _currentRider!.id,
          name: _currentRider!.name,
          phone: _currentRider!.phone,
          email: _currentRider!.email,
          vehicleType: _currentRider!.vehicleType,
          vehiclePlate: _currentRider!.vehiclePlate,
          licenseNumber: _currentRider!.licenseNumber,
          coverageLatitude: latitude,
          coverageLongitude: longitude,
          coverageRadiusKm: radiusKm,
          approvalStatus: _currentRider!.approvalStatus,
          isOnline: _currentRider!.isOnline,
          rating: _currentRider!.rating,
          totalRides: _currentRider!.totalRides,
          walletBalance: _currentRider!.walletBalance,
        );
      }
    } catch (_) {
      _currentRider = RiderProfile(
        id: _currentRider!.id,
        name: _currentRider!.name,
        phone: _currentRider!.phone,
        email: _currentRider!.email,
        vehicleType: _currentRider!.vehicleType,
        vehiclePlate: _currentRider!.vehiclePlate,
        licenseNumber: _currentRider!.licenseNumber,
        coverageLatitude: latitude,
        coverageLongitude: longitude,
        coverageRadiusKm: radiusKm,
        approvalStatus: _currentRider!.approvalStatus,
        isOnline: _currentRider!.isOnline,
        rating: _currentRider!.rating,
        totalRides: _currentRider!.totalRides,
        walletBalance: _currentRider!.walletBalance,
      );
    }
    notifyListeners();
    if (isApproved) {
      await fetchAvailableRides();
    }
    return true;
  }

  /// Fetch Available Broadcast Rides
  Future<void> fetchAvailableRides() async {
    if (_currentRider == null || !_currentRider!.isApproved) {
      _availableRides = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/rider/rides/available'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['rides'] is List) {
          final maxRadius = _currentRider?.coverageRadiusKm ?? 10.0;
          _availableRides = (data['rides'] as List)
              .map((r) => AvailableRide.fromJson(r))
              .where((r) => r.distanceKm <= maxRadius)
              .toList();
        }
      } else {
        _setMockAvailableRides();
      }
    } catch (_) {
      _setMockAvailableRides();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _setMockAvailableRides() {
    _availableRides = [
      AvailableRide(
        id: 'demo-201',
        orderNumber: 'FOAM-8491',
        storeName: 'Royal Cleaners - Eneka Junction',
        storeAddress: 'Eneka Roundabout, Port Harcourt',
        pickupAddress: 'Plot 4, Eneka Road, Port Harcourt',
        deliveryAddress: 'Woji Estate Phase 2, Port Harcourt',
        customerName: 'Chidi Okafor',
        customerPhone: '+2348039988771',
        totalPrice: 4200,
        earnings: 2000,
        deliveryFee: 2000,
        distanceKm: 5.2,
        createdAt: DateTime.now(),
      ),
      AvailableRide(
        id: 'demo-202',
        orderNumber: 'FOAM-8492',
        storeName: 'Sparkle Fresh Wash',
        storeAddress: '12 Aba Road, Port Harcourt',
        pickupAddress: 'G.R.A Phase 2, Port Harcourt',
        deliveryAddress: 'Rumuola Road, Port Harcourt',
        customerName: 'Amina Mohammed',
        customerPhone: '+2348021122334',
        totalPrice: 3500,
        earnings: 1750,
        deliveryFee: 1750,
        distanceKm: 3.8,
        createdAt: DateTime.now(),
      ),
    ];
  }

  /// Accept an available ride (Atomic concurrency check)
  Future<bool> acceptRide(AvailableRide ride) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/rider/rides/${ride.id}/accept'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['order'] != null) {
          _currentActiveRide = ActiveRide.fromJson({
            ...data,
            'scheduledPickupTime': data['scheduledPickupTime'] ?? ride.scheduledPickupTime,
          });
        } else {
          _currentActiveRide = ActiveRide.fromAvailable(ride);
        }
        _availableRides.removeWhere((r) => r.id == ride.id);
        _isLoading = false;
        notifyListeners();
        return true;
      } else if (response.statusCode == 409) {
        _errorMessage = 'Ride already accepted by another rider!';
        _availableRides.removeWhere((r) => r.id == ride.id);
        _isLoading = false;
        notifyListeners();
        return false;
      } else {
        final data = jsonDecode(response.body);
        _errorMessage = data['error'] ?? 'Failed to accept ride';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Could not reach the server. Ride was not accepted: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Cancel an accepted ride before customer PIN entry
  /// Releases ride back to pool and makes it available to other nearby riders
  Future<bool> cancelRide(String orderId, {String? reason}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/rider/rides/$orderId/cancel'),
            headers: _authHeaders,
            body: jsonEncode({
              if (reason != null && reason.isNotEmpty) 'reason': reason,
            }),
          )
          .timeout(const Duration(seconds: 8));

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['status'] == true) {
        _currentActiveRide = null;
        await fetchAvailableRides();
        _isLoading = false;
        notifyListeners();
        return true;
      } else if (response.statusCode == 404 || response.statusCode == 409) {
        // The backend already released this ride (e.g. auto-release watcher):
        // clear the stale local ride instead of trapping the rider on it.
        _currentActiveRide = null;
        await fetchAvailableRides();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = data['error'] ?? data['message'] ?? 'Failed to cancel ride';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Could not reach the server. Ride was not cancelled: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Progress ride lifecycle
  /// Stages: EN_ROUTE_TO_STORE, PICKED_UP, OUT_FOR_DELIVERY, DELIVERED
  Future<bool> progressLifecycle(String nextStage, {String? pin}) async {
    if (_currentActiveRide == null) return false;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .patch(
            Uri.parse(
                '$_baseUrl/api/rider/rides/${_currentActiveRide!.orderId}/lifecycle'),
            headers: _authHeaders,
            body: jsonEncode({
              'stage': nextStage,
              if (pin != null) 'pin': pin.trim(),
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _currentActiveRide!.stage = nextStage;

        if (nextStage == 'DELIVERED' || nextStage == 'DROPPED_AT_STORE') {
          if (data['newWalletBalance'] != null) {
            _walletBalance = double.tryParse(data['newWalletBalance'].toString()) ?? _walletBalance;
          } else {
            // Never credit the wallet locally; refresh from the server ledger.
            await fetchWallet();
          }
          // Add to local history
          _history.insert(
            0,
            RiderDeliveryHistoryItem(
              orderId: _currentActiveRide!.orderId,
              orderNumber: _currentActiveRide!.orderNumber,
              date: DateTime.now().toIso8601String(),
              storeName: _currentActiveRide!.storeName,
              pickupAddress: _currentActiveRide!.pickupAddress,
              deliveryAddress: _currentActiveRide!.deliveryAddress,
              distanceKm: 4.5,
              earnings: _currentActiveRide!.earnings,
              totalPrice: 4000,
            ),
          );
        }

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _errorMessage = data['error'] ?? 'Failed to update lifecycle';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (_) {
      // Local fallback (UI only; wallet stays untouched until the server confirms)
      _currentActiveRide!.stage = nextStage;
      if (nextStage == 'DELIVERED') {
        _history.insert(
          0,
          RiderDeliveryHistoryItem(
            orderId: _currentActiveRide!.orderId,
            orderNumber: _currentActiveRide!.orderNumber,
            date: DateTime.now().toIso8601String(),
            storeName: _currentActiveRide!.storeName,
            pickupAddress: _currentActiveRide!.pickupAddress,
            deliveryAddress: _currentActiveRide!.deliveryAddress,
            distanceKm: 4.5,
            earnings: _currentActiveRide!.earnings,
            totalPrice: 4000,
          ),
        );
      }
      _isLoading = false;
      notifyListeners();
      return true;
    }
  }

  void finishActiveRide() {
    _currentActiveRide = null;
    notifyListeners();
  }

  /// Fetch past delivery history
  Future<void> fetchHistory() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/rider/rides/history'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['history'] is List) {
          _history = (data['history'] as List)
              .map((h) => RiderDeliveryHistoryItem.fromJson(h))
              .toList();
        }
      } else {
        _populateMockHistoryIfEmpty();
      }
    } catch (_) {
      _populateMockHistoryIfEmpty();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _populateMockHistoryIfEmpty() {
    if (_history.isEmpty) {
      _history = [
        RiderDeliveryHistoryItem(
          orderId: '101',
          orderNumber: 'FOAM-8412',
          date: DateTime.now().subtract(const Duration(hours: 3)).toIso8601String(),
          storeName: 'Royal Cleaners - Eneka',
          pickupAddress: 'Eneka Roundabout',
          deliveryAddress: 'Plot 12 Eneka Link Road',
          distanceKm: 3.5,
          earnings: 1850,
          totalPrice: 3200,
        ),
        RiderDeliveryHistoryItem(
          orderId: '102',
          orderNumber: 'FOAM-8399',
          date: DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
          storeName: 'Sparkle Fresh Wash',
          pickupAddress: '14 Aba Road',
          deliveryAddress: 'Woji Estate',
          distanceKm: 6.0,
          earnings: 2100,
          totalPrice: 4500,
        ),
      ];
    }
  }

  /// Fetch Wallet balance & transaction history
  Future<void> fetchWallet() async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await http
          .get(
            Uri.parse('$_baseUrl/api/rider/wallet'),
            headers: _authHeaders,
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _walletBalance = (data['walletBalance'] != null)
            ? (double.tryParse(data['walletBalance'].toString()) ?? _walletBalance)
            : _walletBalance;

        if (data['transactions'] is List) {
          _transactions = (data['transactions'] as List)
              .map((t) => RiderTransactionItem.fromJson(t))
              .toList();
        }
      }
    } catch (_) {
      // Keep the last server-known wallet state; never invent a balance.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Request Bank Withdrawal
  Future<bool> requestWithdrawal({
    required double amount,
    required String bankName,
    required String accountNumber,
    required String accountName,
  }) async {
    if (amount <= 0 || amount > _walletBalance) {
      _errorMessage = 'Invalid withdrawal amount';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await http
          .post(
            Uri.parse('$_baseUrl/api/rider/wallet/withdraw'),
            headers: _authHeaders,
            body: jsonEncode({
              'amount': amount,
              'bankName': bankName.trim(),
              'accountNumber': accountNumber.trim(),
              'accountName': accountName.trim(),
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['newBalance'] != null) {
          _walletBalance = double.tryParse(data['newBalance'].toString()) ?? _walletBalance;
        } else {
          // Balance is server-owned; never guess it locally.
          await fetchWallet();
        }

        _transactions.insert(
          0,
          RiderTransactionItem(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            type: 'DEBIT',
            amount: amount,
            description: 'Withdrawal to $bankName ($accountNumber)',
            status: 'PENDING',
            createdAt: DateTime.now(),
          ),
        );

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        final data = jsonDecode(response.body);
        _errorMessage = data['error'] ?? 'Withdrawal failed';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (_) {
      // Never pretend an offline withdrawal succeeded or debit locally.
      _errorMessage = 'Network error: withdrawal was not submitted';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Fetch real customer reviews and ratings for this rider
  Future<void> fetchRiderReviews() async {
    try {
      final activeToken =
          (_token != null && _token!.isNotEmpty) ? _token! : HiveClass.getToken();
      if (activeToken.isEmpty) return;

      final response = await http.get(
        Uri.parse('$_baseUrl/api/rider/reviews'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $activeToken',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['summary'] is Map<String, dynamic>) {
          _ratingSummary =
              RatingSummary.fromJson(data['summary'] as Map<String, dynamic>);
        }
        if (data['ratings'] is List) {
          _reviews = (data['ratings'] as List)
              .map((r) => RateModel.fromJson(r as Map<String, dynamic>))
              .toList();
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error fetching rider reviews: $e');
    }
  }
}
