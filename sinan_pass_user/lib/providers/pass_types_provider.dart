import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/pass_type.dart';

final passTypesProvider = FutureProvider<List<PassType>>((ref) async {
  final snap = await FirebaseFirestore.instance
      .collection('pass_types')
      .get();
  return snap.docs.map(PassType.fromFirestore).toList();
});
