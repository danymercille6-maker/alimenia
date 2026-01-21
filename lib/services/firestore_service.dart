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

  Future<void> updateIngredient(
      String userId, String docId, Map<String, dynamic> data) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('inventory')
        .doc(docId)
        .set(data, SetOptions(merge: true));
  }

  Future<void> deleteIngredient(String userId, String docId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('inventory')
        .doc(docId)
        .delete();
  }

  Future<void> deleteInventoryForStorage(
      String userId, String storageKey) async {
    final collection = _firestore
        .collection('users')
        .doc(userId)
        .collection('inventory');

    Future<void> deleteSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) async {
      WriteBatch batch = _firestore.batch();
      int count = 0;
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
        count++;
        if (count >= 450) {
          await batch.commit();
          batch = _firestore.batch();
          count = 0;
        }
      }
      if (count > 0) {
        await batch.commit();
      }
    }

    final storageSnapshot =
        await collection.where('storageKey', isEqualTo: storageKey).get();
    await deleteSnapshot(storageSnapshot);

    final nullStorageSnapshot =
        await collection.where('storageKey', isNull: true).get();
    await deleteSnapshot(nullStorageSnapshot);
  }
}

