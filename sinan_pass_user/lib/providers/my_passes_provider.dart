import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/pass.dart';

final myPassesProvider = FutureProvider<List<Pass>>((ref) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return [];

  final passesSnap = await FirebaseFirestore.instance
      .collection('passes')
      .where('user_id', isEqualTo: uid)
      .orderBy('created_at', descending: true)
      .get();

  // pass_type 이름 일괄 조회
  final typeIds = passesSnap.docs.map((d) => d['pass_type_id'] as String).toSet();
  final typeNames = <String, String>{};
  for (final id in typeIds) {
    final snap = await FirebaseFirestore.instance.collection('pass_types').doc(id).get();
    typeNames[id] = snap.data()?['name'] as String? ?? id;
  }

  return passesSnap.docs.map((doc) {
    final typeId = doc['pass_type_id'] as String;
    return Pass.fromFirestore(doc, typeNames[typeId] ?? typeId);
  }).toList();
});
