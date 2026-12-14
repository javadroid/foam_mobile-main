class DisputeModel {
  final String id;
  final String disputeNumber;
  final String raisedById;
  final String raisedByRole;
  final String? againstUserId;
  final String category; // ORDER, PAYMENT, SERVICE_JOB, WALLET, WITHDRAWAL, OTHER
  final String subject;
  final String details;
  final List<String> evidenceUrls;

  // Context links
  final String? orderId;
  final String? serviceRequestId;
  final String? serviceJobId;
  final String? paymentRef;
  final double? amount;

  final String status; // OPEN, UNDER_REVIEW, RESOLVED, REJECTED
  final String? adminNotes;
  final String? resolution;
  final String? resolvedById;
  final DateTime? resolvedAt;

  final DateTime createdAt;
  final DateTime updatedAt;

  // Populated by the detail endpoint
  final String? raisedByName;
  final String? againstUserName;
  final String? resolvedByName;

  DisputeModel({
    required this.id,
    required this.disputeNumber,
    required this.raisedById,
    required this.raisedByRole,
    this.againstUserId,
    required this.category,
    required this.subject,
    required this.details,
    required this.evidenceUrls,
    this.orderId,
    this.serviceRequestId,
    this.serviceJobId,
    this.paymentRef,
    this.amount,
    required this.status,
    this.adminNotes,
    this.resolution,
    this.resolvedById,
    this.resolvedAt,
    required this.createdAt,
    required this.updatedAt,
    this.raisedByName,
    this.againstUserName,
    this.resolvedByName,
  });

  factory DisputeModel.fromJson(Map<String, dynamic> json) {
    final evidence = json['evidenceUrls'];
    final raisedBy = json['raisedBy'];
    final againstUser = json['againstUser'];
    final resolvedBy = json['resolvedBy'];

    return DisputeModel(
      id: json['id'] ?? '',
      disputeNumber: json['disputeNumber'] ?? '',
      raisedById: json['raisedById'] ?? '',
      raisedByRole: json['raisedByRole'] ?? 'USER',
      againstUserId: json['againstUserId'],
      category: json['category'] ?? 'OTHER',
      subject: json['subject'] ?? '',
      details: json['details'] ?? '',
      evidenceUrls: evidence is List
          ? evidence.whereType<String>().toList()
          : const [],
      orderId: json['orderId'],
      serviceRequestId: json['serviceRequestId'],
      serviceJobId: json['serviceJobId'],
      paymentRef: json['paymentRef'],
      amount: (json['amount'] as num?)?.toDouble(),
      status: json['status'] ?? 'OPEN',
      adminNotes: json['adminNotes'],
      resolution: json['resolution'],
      resolvedById: json['resolvedById'],
      resolvedAt: json['resolvedAt'] != null
          ? DateTime.tryParse(json['resolvedAt'])
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt']) ?? DateTime.now()
          : DateTime.now(),
      raisedByName: _personName(raisedBy),
      againstUserName: _personName(againstUser),
      resolvedByName: _personName(resolvedBy),
    );
  }

  static String? _personName(dynamic person) {
    if (person is! Map) return null;
    final first = person['firstName'] ?? '';
    final last = person['lastName'] ?? '';
    final name = '$first $last'.trim();
    return name.isEmpty ? null : name;
  }

  DisputeModel copyWith({String? status, String? resolution}) {
    return DisputeModel(
      id: id,
      disputeNumber: disputeNumber,
      raisedById: raisedById,
      raisedByRole: raisedByRole,
      againstUserId: againstUserId,
      category: category,
      subject: subject,
      details: details,
      evidenceUrls: evidenceUrls,
      orderId: orderId,
      serviceRequestId: serviceRequestId,
      serviceJobId: serviceJobId,
      paymentRef: paymentRef,
      amount: amount,
      status: status ?? this.status,
      adminNotes: adminNotes,
      resolution: resolution ?? this.resolution,
      resolvedById: resolvedById,
      resolvedAt: resolvedAt,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      raisedByName: raisedByName,
      againstUserName: againstUserName,
      resolvedByName: resolvedByName,
    );
  }

  bool get isOpen => status == 'OPEN' || status == 'UNDER_REVIEW';
  bool get isResolved => status == 'RESOLVED';
  bool get isRejected => status == 'REJECTED';

  String get categoryLabel {
    switch (category) {
      case 'ORDER':
        return 'Order';
      case 'PAYMENT':
        return 'Payment';
      case 'SERVICE_JOB':
        return 'Service job';
      case 'WALLET':
        return 'Wallet';
      case 'WITHDRAWAL':
        return 'Withdrawal';
      default:
        return 'Other';
    }
  }

  String get statusLabel {
    switch (status) {
      case 'OPEN':
        return 'Open';
      case 'UNDER_REVIEW':
        return 'Under review';
      case 'RESOLVED':
        return 'Resolved';
      case 'REJECTED':
        return 'Rejected';
      default:
        return status.replaceAll('_', ' ').toLowerCase();
    }
  }
}
