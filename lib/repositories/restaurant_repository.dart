import 'package:cloud_firestore/cloud_firestore.dart';

/// Centralizes Firestore access for the restaurants collection.
/// Enables reuse of streams and easier caching/optimization.
class RestaurantRepository {
  RestaurantRepository._();
  static final RestaurantRepository _instance = RestaurantRepository._();
  static RestaurantRepository get instance => _instance;

  final _firestore = FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _restaurants =>
      _firestore.collection('restaurants');

  /// All restaurants stream - used by HomePage, OrderPage, ListOfRest.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchRestaurants() =>
      _restaurants.snapshots();

  /// Restaurants ordered by created_at for admin list.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchRestaurantsOrdered() =>
      _restaurants.orderBy('created_at', descending: true).snapshots();

  /// Single restaurant by ID.
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchRestaurant(String id) =>
      _restaurants.doc(id).snapshots();

  /// One-time fetch for restaurant.
  Future<DocumentSnapshot<Map<String, dynamic>>> getRestaurant(String id) =>
      _restaurants.doc(id).get();

  /// Find restaurant by password (activation code).
  Future<QuerySnapshot<Map<String, dynamic>>> findByPassword(String password) =>
      _restaurants
          .where('password', isEqualTo: password)
          .limit(1)
          .get();

  /// Update restaurant document.
  Future<void> updateRestaurant(String id, Map<String, dynamic> data) =>
      _restaurants.doc(id).update(data);

  /// Add new restaurant.
  Future<DocumentReference<Map<String, dynamic>>> addRestaurant(
          Map<String, dynamic> data) =>
      _restaurants.add(data);

  /// Check if password is used by another restaurant (for add/edit validation).
  Future<bool> isPasswordUsedByOther(String password, {String? excludeId}) async {
    final query = await _restaurants
        .where('password', isEqualTo: password)
        .limit(2)
        .get();
    if (query.docs.isEmpty) return false;
    if (excludeId == null) return true;
    return query.docs.any((d) => d.id != excludeId);
  }
}
