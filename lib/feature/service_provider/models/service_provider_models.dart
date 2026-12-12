import 'package:flutter/foundation.dart';
import 'package:foam_mobile/feature/cleaning/models/cleaning_models.dart';

@immutable
class ServiceProviderProfile {
  final String id;
  final String userId;
  final String businessName;
  final String? description;
  final String? photoUrl;
  final double coverageLatitude;
  final double coverageLongitude;
  final double coverageRadiusKm;
  final String status; // PENDING, APPROVED, SUSPENDED, REJECTED
  final String? rejectionReason;
  final String? idDocUrl;
  final String? cacDocUrl;
  final String? proofOfAddressUrl;
  final String? bankName;
  final String? bankCode;
  final String? bankAccountNumber;
  final String? bankAccountName;
  final double rating;
  final int ratingCount;
  final int totalJobs;
  final double walletBalance;
  final List<ServiceOffering> offerings;
  final Map<String, dynamic>? operatingHours;

  /// Extra coverage areas beyond the primary one (stored in `operatingHours`).
  List<Map<String, dynamic>> get extraCoverageAreas {
    final raw = operatingHours?['coverageAreas'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
  }

  const ServiceProviderProfile({
    required this.id,
    required this.userId,
    required this.businessName,
    this.description,
    this.photoUrl,
    required this.coverageLatitude,
    required this.coverageLongitude,
    this.coverageRadiusKm = 15.0,
    required this.status,
    this.rejectionReason,
    this.idDocUrl,
    this.cacDocUrl,
    this.proofOfAddressUrl,
    this.bankName,
    this.bankCode,
    this.bankAccountNumber,
    this.bankAccountName,
    this.rating = 0.0,
    this.ratingCount = 0,
    this.totalJobs = 0,
    this.walletBalance = 0.0,
    this.offerings = const [],
    this.operatingHours,
  });

  bool get isApproved => status == 'APPROVED';
  bool get isPending => status == 'PENDING';
  bool get isRejected => status == 'REJECTED';

  factory ServiceProviderProfile.fromJson(Map<String, dynamic> json) {
    final rawOfferings = json['offerings'];
    final parsedOfferings = <ServiceOffering>[];
    if (rawOfferings is List) {
      for (final item in rawOfferings) {
        if (item is Map<String, dynamic>) {
          parsedOfferings.add(ServiceOffering.fromJson(item));
        }
      }
    }

    return ServiceProviderProfile(
      id: json['id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      businessName: json['businessName'] as String? ?? 'Service Provider',
      description: json['description'] as String?,
      photoUrl: json['photoUrl'] as String?,
      coverageLatitude: (json['coverageLatitude'] as num?)?.toDouble() ?? 6.4474,
      coverageLongitude: (json['coverageLongitude'] as num?)?.toDouble() ?? 3.4723,
      coverageRadiusKm: (json['coverageRadiusKm'] as num?)?.toDouble() ?? 15.0,
      status: json['status'] as String? ?? 'PENDING',
      rejectionReason: json['rejectionReason'] as String?,
      idDocUrl: json['idDocUrl'] as String?,
      cacDocUrl: json['cacDocUrl'] as String?,
      proofOfAddressUrl: json['proofOfAddressUrl'] as String?,
      bankName: json['bankName'] as String?,
      bankCode: json['bankCode'] as String?,
      bankAccountNumber: json['bankAccountNumber'] as String?,
      bankAccountName: json['bankAccountName'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      totalJobs: (json['totalJobs'] as num?)?.toInt() ?? 0,
      walletBalance: (json['walletBalance'] as num?)?.toDouble() ?? 0.0,
      offerings: parsedOfferings,
      operatingHours: json['operatingHours'] is Map
          ? Map<String, dynamic>.from(json['operatingHours'] as Map)
          : null,
    );
  }
}

@immutable
class ProviderTransactionItem {
  final String id;
  final String type;
  final double amount;
  final String description;
  final String status;
  final DateTime createdAt;

  const ProviderTransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.description,
    required this.status,
    required this.createdAt,
  });

  bool get isCredit => type == 'JOB_EARNING';

  factory ProviderTransactionItem.fromJson(Map<String, dynamic> json) {
    return ProviderTransactionItem(
      id: json['id']?.toString() ?? '',
      type: json['type'] as String? ?? 'JOB_EARNING',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      description: json['description'] as String? ?? '',
      status: json['status'] as String? ?? 'COMPLETED',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
