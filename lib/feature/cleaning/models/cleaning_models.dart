import 'package:flutter/foundation.dart';

/// Service Offering (e.g. Standard Cleaning, Deep Cleaning)
@immutable
class ServiceOffering {
  final String id;
  final String name;
  final String? description;
  final double priceRangeMin;
  final double? priceRangeMax;
  final String pricingUnit;
  final double? estimatedHours;
  final bool isActive;

  const ServiceOffering({
    required this.id,
    required this.name,
    this.description,
    required this.priceRangeMin,
    this.priceRangeMax,
    this.pricingUnit = 'per_job',
    this.estimatedHours,
    this.isActive = true,
  });

  String get formattedPrice {
    if (priceRangeMax != null && priceRangeMax! > priceRangeMin) {
      return '₦${priceRangeMin.toInt()} – ₦${priceRangeMax!.toInt()}';
    }
    return 'From ₦${priceRangeMin.toInt()}';
  }

  factory ServiceOffering.fromJson(Map<String, dynamic> json) {
    return ServiceOffering(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? 'Service',
      description: json['description'] as String?,
      priceRangeMin: (json['priceRangeMin'] as num?)?.toDouble() ?? 0.0,
      priceRangeMax: (json['priceRangeMax'] as num?)?.toDouble(),
      pricingUnit: json['pricingUnit'] as String? ?? 'per_job',
      estimatedHours: (json['estimatedHours'] as num?)?.toDouble(),
      isActive: json['isActive'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'priceRangeMin': priceRangeMin,
        'priceRangeMax': priceRangeMax,
        'pricingUnit': pricingUnit,
        'estimatedHours': estimatedHours,
        'isActive': isActive,
      };
}

/// Nearby Cleaning Service Provider
@immutable
class NearbyServiceProvider {
  final String id;
  final String businessName;
  final String? description;
  final String? photoUrl;
  final double rating;
  final int ratingCount;
  final int totalJobs;
  final double distanceKm;
  final double coverageRadiusKm;
  final Map<String, dynamic>? operatingHours;
  final double priceRangeMin;
  final double? priceRangeMax;
  final List<ServiceOffering> offerings;

  const NearbyServiceProvider({
    required this.id,
    required this.businessName,
    this.description,
    this.photoUrl,
    required this.rating,
    this.ratingCount = 0,
    this.totalJobs = 0,
    required this.distanceKm,
    this.coverageRadiusKm = 15.0,
    this.operatingHours,
    required this.priceRangeMin,
    this.priceRangeMax,
    this.offerings = const [],
  });

  bool get isNew => ratingCount == 0 || rating == 0.0;
  String get formattedRating => isNew ? 'New' : '★ ${rating.toStringAsFixed(1)} ($ratingCount)';

  String get startingPriceText {
    if (offerings.isEmpty) return 'Contact for quote';
    if (priceRangeMin > 0) {
      return 'From ₦${priceRangeMin.toInt()}';
    }
    return 'Quote on request';
  }

  factory NearbyServiceProvider.fromJson(Map<String, dynamic> json) {
    final rawOfferings = json['offerings'];
    final parsedOfferings = <ServiceOffering>[];
    if (rawOfferings is List) {
      for (final item in rawOfferings) {
        if (item is Map<String, dynamic>) {
          parsedOfferings.add(ServiceOffering.fromJson(item));
        }
      }
    }

    return NearbyServiceProvider(
      id: json['id']?.toString() ?? '',
      businessName: json['businessName'] as String? ?? 'Service Provider',
      description: json['description'] as String?,
      photoUrl: json['photoUrl'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (json['ratingCount'] as num?)?.toInt() ?? 0,
      totalJobs: (json['totalJobs'] as num?)?.toInt() ?? 0,
      distanceKm: (json['distanceKm'] as num?)?.toDouble() ?? 0.0,
      coverageRadiusKm: (json['coverageRadiusKm'] as num?)?.toDouble() ?? 15.0,
      operatingHours: json['operatingHours'] is Map<String, dynamic>
          ? json['operatingHours'] as Map<String, dynamic>
          : null,
      priceRangeMin: (json['priceRangeMin'] as num?)?.toDouble() ?? 0.0,
      priceRangeMax: (json['priceRangeMax'] as num?)?.toDouble(),
      offerings: parsedOfferings,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'businessName': businessName,
        'description': description,
        'photoUrl': photoUrl,
        'rating': rating,
        'ratingCount': ratingCount,
        'totalJobs': totalJobs,
        'distanceKm': distanceKm,
        'coverageRadiusKm': coverageRadiusKm,
        'operatingHours': operatingHours,
        'priceRangeMin': priceRangeMin,
        'priceRangeMax': priceRangeMax,
        'offerings': offerings.map((o) => o.toJson()).toList(),
      };
}

/// A quote negotiation message in the chat thread
@immutable
class QuoteMessage {
  final String id;
  final String requestId;
  final String senderType; // 'PROVIDER' | 'CUSTOMER'
  final String senderId;
  final double? amount;
  final String? breakdown;
  final double? estimatedHours;
  final String message;
  final bool isAccepted;
  final bool isDeclined;
  final String? declineReason;
  final DateTime createdAt;

  const QuoteMessage({
    required this.id,
    required this.requestId,
    required this.senderType,
    required this.senderId,
    this.amount,
    this.breakdown,
    this.estimatedHours,
    required this.message,
    this.isAccepted = false,
    this.isDeclined = false,
    this.declineReason,
    required this.createdAt,
  });

  bool get isProviderQuote => senderType == 'PROVIDER' && amount != null;
  bool get isCustomerDecline => senderType == 'CUSTOMER' && isDeclined;
  bool get isFromProvider => senderType == 'PROVIDER';

  String get status {
    if (isAccepted) return 'ACCEPTED';
    if (isDeclined) return 'DECLINED';
    return 'PENDING';
  }

  factory QuoteMessage.fromJson(Map<String, dynamic> json) {
    return QuoteMessage(
      id: json['id']?.toString() ?? '',
      requestId: json['requestId']?.toString() ?? '',
      senderType: json['senderType'] as String? ?? 'CUSTOMER',
      senderId: json['senderId']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble(),
      breakdown: json['breakdown'] as String?,
      estimatedHours: (json['estimatedHours'] as num?)?.toDouble(),
      message: json['message'] as String? ?? '',
      isAccepted: json['isAccepted'] as bool? ?? false,
      isDeclined: json['isDeclined'] as bool? ?? false,
      declineReason: json['declineReason'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'requestId': requestId,
        'senderType': senderType,
        'senderId': senderId,
        'amount': amount,
        'breakdown': breakdown,
        'estimatedHours': estimatedHours,
        'message': message,
        'isAccepted': isAccepted,
        'isDeclined': isDeclined,
        'declineReason': declineReason,
        'createdAt': createdAt.toIso8601String(),
      };
}

/// Service Request (RFQ)
@immutable
class ServiceRequestModel {
  final String id;
  final String requestNumber;
  final String customerId;
  final String providerId;
  final String serviceTitle;
  final String description;
  final String serviceAddress;
  final double? latitude;
  final double? longitude;
  final DateTime preferredDate;
  final String? preferredTime;
  final String status; // PENDING_QUOTE, QUOTED, DECLINED, ACCEPTED, CANCELLED
  final String? acceptedQuoteId;
  final double? acceptedAmount;
  final String? paymentStatus;
  final String? paymentMethod;
  final String customerName;
  final String? customerPhone;
  final NearbyServiceProvider? provider;
  final List<QuoteMessage> quotes;
  final ServiceJobModel? job;
  final DateTime createdAt;

  const ServiceRequestModel({
    required this.id,
    required this.requestNumber,
    required this.customerId,
    required this.providerId,
    required this.serviceTitle,
    required this.description,
    required this.serviceAddress,
    this.latitude,
    this.longitude,
    required this.preferredDate,
    this.preferredTime,
    required this.status,
    this.acceptedQuoteId,
    this.acceptedAmount,
    this.paymentStatus,
    this.paymentMethod,
    this.customerName = 'Customer',
    this.customerPhone,
    this.provider,
    this.quotes = const [],
    this.job,
    required this.createdAt,
  });

  String get serviceName => serviceTitle;
  String get customerAddress => serviceAddress;
  DateTime get scheduledDate => preferredDate;
  String? get scheduledTimeSlot => preferredTime;

  bool get isPendingQuote => status == 'PENDING_QUOTE';
  bool get isQuoted => status == 'QUOTED';
  bool get isDeclined => status == 'DECLINED';
  bool get isAccepted => status == 'ACCEPTED';
  bool get isPaid => paymentStatus == 'PAID';

  QuoteMessage? get latestQuote {
    final providerQuotes = quotes.where((q) => q.isProviderQuote).toList();
    return providerQuotes.isNotEmpty ? providerQuotes.last : null;
  }

  /// Builds a display name from the API's customer payload
  /// (`customer: {firstName, lastName}` or a legacy `customerName`).
  static String customerDisplayName(Map<String, dynamic> json) {
    final customer = json['customer'];
    if (customer is Map<String, dynamic>) {
      final name = (customer['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) return name;
      final full =
          '${customer['firstName'] ?? ''} ${customer['lastName'] ?? ''}'.trim();
      if (full.isNotEmpty) return full;
    }
    final fallback = (json['customerName'] as String?)?.trim();
    return (fallback == null || fallback.isEmpty) ? 'Customer' : fallback;
  }

  factory ServiceRequestModel.fromJson(Map<String, dynamic> json) {
    final rawQuotes = json['quotes'];
    final parsedQuotes = <QuoteMessage>[];
    if (rawQuotes is List) {
      for (final item in rawQuotes) {
        if (item is Map<String, dynamic>) {
          parsedQuotes.add(QuoteMessage.fromJson(item));
        }
      }
    }

    return ServiceRequestModel(
      id: json['id']?.toString() ?? '',
      requestNumber: json['requestNumber'] as String? ?? '',
      customerId: json['customerId']?.toString() ?? '',
      providerId: json['providerId']?.toString() ?? '',
      serviceTitle: json['serviceTitle'] as String? ?? 'House Cleaning',
      description: json['description'] as String? ?? '',
      serviceAddress: json['serviceAddress'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      preferredDate: json['preferredDate'] != null
          ? (DateTime.tryParse(json['preferredDate'].toString())?.toLocal()) ??
              DateTime.now()
          : DateTime.now(),
      preferredTime: json['preferredTime'] as String?,
      status: json['status'] as String? ?? 'PENDING_QUOTE',
      acceptedQuoteId: json['acceptedQuoteId'] as String?,
      acceptedAmount: (json['acceptedAmount'] as num?)?.toDouble(),
      paymentStatus: json['paymentStatus'] as String?,
      paymentMethod: json['paymentMethod'] as String?,
      customerName: ServiceRequestModel.customerDisplayName(json),
      customerPhone: json['customer'] is Map<String, dynamic>
          ? (json['customer']['phone'] as String?)
          : (json['customerPhone'] as String?),
      provider: json['provider'] is Map<String, dynamic>
          ? NearbyServiceProvider.fromJson(json['provider'] as Map<String, dynamic>)
          : null,
      quotes: parsedQuotes,
      job: json['job'] is Map<String, dynamic>
          ? ServiceJobModel.fromJson(json['job'] as Map<String, dynamic>)
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Service Job Execution
@immutable
class ServiceJobModel {
  final String id;
  final String requestId;
  final String status; // SCHEDULED, IN_PROGRESS, PROVIDER_DONE, COMPLETED, CANCELLED
  final double agreedPrice;
  final DateTime scheduledDate;
  final String? scheduledTime;
  final String serviceAddress;
  final String customerName;
  final String? customerPhone;
  final String? serviceTitle;
  final NearbyServiceProvider? provider;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final DateTime? confirmedAt;

  const ServiceJobModel({
    required this.id,
    required this.requestId,
    required this.status,
    this.agreedPrice = 0.0,
    required this.scheduledDate,
    this.scheduledTime,
    required this.serviceAddress,
    this.customerName = 'Customer',
    this.customerPhone,
    this.serviceTitle,
    this.provider,
    this.startedAt,
    this.completedAt,
    this.confirmedAt,
  });

  String get customerAddress => serviceAddress;

  bool get isScheduled => status == 'SCHEDULED';
  bool get isInProgress => status == 'IN_PROGRESS';
  bool get isProviderDone => status == 'PROVIDER_DONE';
  bool get isCompleted => status == 'COMPLETED';

  String get readableStatus {
    switch (status) {
      case 'SCHEDULED':
        return 'Scheduled';
      case 'IN_PROGRESS':
        return 'In Progress';
      case 'PROVIDER_DONE':
        return 'Cleaning Done — Please Confirm';
      case 'COMPLETED':
        return 'Completed';
      default:
        return status;
    }
  }

  factory ServiceJobModel.fromJson(Map<String, dynamic> json) {
    final reqObj = json['request'] is Map<String, dynamic> ? json['request'] as Map<String, dynamic> : null;
    final customerObj = reqObj != null && reqObj['customer'] is Map<String, dynamic> ? reqObj['customer'] as Map<String, dynamic> : null;
    final fullName = [
      customerObj?['firstName'],
      customerObj?['lastName'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(' ');

    return ServiceJobModel(
      id: json['id']?.toString() ?? '',
      requestId: json['requestId']?.toString() ?? '',
      status: json['status'] as String? ?? 'SCHEDULED',
      agreedPrice: (json['agreedPrice'] as num?)?.toDouble() ??
          (reqObj?['acceptedAmount'] as num?)?.toDouble() ??
          0.0,
      scheduledDate: json['scheduledDate'] != null
          ? DateTime.tryParse(json['scheduledDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      scheduledTime: json['scheduledTime'] as String?,
      serviceAddress: json['serviceAddress'] as String? ?? reqObj?['serviceAddress'] as String? ?? '',
      customerName: customerObj?['name'] as String? ??
          (fullName.isNotEmpty ? fullName : null) ??
          json['customerName'] as String? ??
          'Customer',
      customerPhone: customerObj?['phone'] as String? ?? json['customerPhone'] as String?,
      serviceTitle: reqObj?['serviceTitle'] as String?,
      provider: reqObj != null && reqObj['provider'] is Map<String, dynamic>
          ? NearbyServiceProvider.fromJson(reqObj['provider'] as Map<String, dynamic>)
          : null,
      startedAt: json['startedAt'] != null
          ? DateTime.tryParse(json['startedAt'].toString())
          : null,
      completedAt: json['completedAt'] != null
          ? DateTime.tryParse(json['completedAt'].toString())
          : null,
      confirmedAt: json['confirmedAt'] != null
          ? DateTime.tryParse(json['confirmedAt'].toString())
          : null,
    );
  }
}
