import 'package:cloud_firestore/cloud_firestore.dart';

class Pass {
  final String id;
  final String userId;
  final String passTypeId;
  final String passTypeName;
  final String status;
  final DateTime validFrom;
  final DateTime validUntil;
  final int ridesUsed;
  final int? maxRides;
  final DateTime createdAt;

  const Pass({
    required this.id,
    required this.userId,
    required this.passTypeId,
    required this.passTypeName,
    required this.status,
    required this.validFrom,
    required this.validUntil,
    required this.ridesUsed,
    this.maxRides,
    required this.createdAt,
  });

  factory Pass.fromFirestore(DocumentSnapshot doc, String passTypeName) {
    final d = doc.data() as Map<String, dynamic>;
    return Pass(
      id: doc.id,
      userId: d['user_id'] as String,
      passTypeId: d['pass_type_id'] as String,
      passTypeName: passTypeName,
      status: d['status'] as String? ?? 'active',
      validFrom: (d['valid_from'] as Timestamp).toDate(),
      validUntil: (d['valid_until'] as Timestamp).toDate(),
      ridesUsed: d['rides_used'] as int? ?? 0,
      maxRides: d['max_rides'] as int?,
      createdAt: (d['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  bool get isActive =>
      status == 'active' && validUntil.isAfter(DateTime.now());

  String get ridesText {
    if (maxRides == null) return '무제한';
    final remaining = maxRides! - ridesUsed;
    return '잔여 $remaining회';
  }
}
