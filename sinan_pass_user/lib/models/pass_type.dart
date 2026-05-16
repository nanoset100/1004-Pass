import 'package:cloud_firestore/cloud_firestore.dart';

class PassType {
  final String id;
  final String name;
  final int price;
  final int? durationHours;
  final int? maxRides;
  final String description;
  final bool isActive;

  const PassType({
    required this.id,
    required this.name,
    required this.price,
    this.durationHours,
    this.maxRides,
    required this.description,
    required this.isActive,
  });

  factory PassType.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return PassType(
      id: doc.id,
      name: d['name'] as String,
      price: d['price'] as int,
      durationHours: d['duration_hours'] as int?,
      maxRides: d['max_rides'] as int?,
      description: d['description'] as String? ?? '',
      isActive: d['is_active'] as bool? ?? true,
    );
  }

  String get priceFormatted => '${price.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}원';

  String get durationText {
    if (durationHours == null) return '당일권';
    if (durationHours! >= 72) return '3일';
    if (durationHours! >= 48) return '2일';
    return '1일';
  }
}
