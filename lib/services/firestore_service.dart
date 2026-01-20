import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addIngredient(String userId, Map<String, dynamic> data) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('inventory')
        .add(data);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getInventoryStream(
      String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('inventory')
        .orderBy('name')
        .snapshots();
  }

  Future<void> deleteIngredient(String userId, String docId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('inventory')
        .doc(docId)
        .delete();
  }
}

