import 'package:cloud_firestore/cloud_firestore.dart';

/// Centralizes Firestore access for the users collection.
class UserRepository {
  UserRepository._();
  static final UserRepository _instance = UserRepository._();
  static UserRepository get instance => _instance;

  final _firestore = FirebaseFirestore.instance;

  Stream<DocumentSnapshot<Map<String, dynamic>>>? watchUser(String? uid) {
    if (uid == null || uid.isEmpty) return null;
    return _firestore.collection('users').doc(uid).snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getUser(String uid) =>
      _firestore.collection('users').doc(uid).get();

  Future<void> setUser(String uid, Map<String, dynamic> data) =>
      _firestore.collection('users').doc(uid).set(data);

  Future<void> updateUser(String uid, Map<String, dynamic> data) =>
      _firestore.collection('users').doc(uid).update(data);

  /// Add order to user's orders subcollection (when restaurant approves member).
  Future<void> addUserOrder(String userId, String restaurantId,
      Map<String, dynamic> orderData) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('orders')
        .doc(restaurantId)
        .set(orderData);
  }

  /// Delete joined restaurant reference.
  Future<void> deleteJoinedRestaurant(String userId, String restaurantId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('joinedRestaurants')
          .doc(restaurantId)
          .delete();

  /// Stream of completed queue history for a user.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchUserOrders(String userId) =>
      _firestore
          .collection('users')
          .doc(userId)
          .collection('orders')
          .snapshots();
}
