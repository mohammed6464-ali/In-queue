import 'package:cloud_firestore/cloud_firestore.dart';

/// Centralizes access to queue members (restaurants/{id}/members).
class QueueRepository {
  QueueRepository._();
  static final QueueRepository _instance = QueueRepository._();
  static QueueRepository get instance => _instance;

  final _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _members(String restaurantId) =>
      _firestore
          .collection('restaurants')
          .doc(restaurantId)
          .collection('members');

  /// Stream of all members in a restaurant's queue (ordered).
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMembers(String restaurantId) =>
      _members(restaurantId).orderBy('joinedAt').snapshots();

  /// Stream for accurate queue count — no orderBy so all members are included.
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMembersCount(
    String restaurantId,
  ) =>
      _members(restaurantId).snapshots();

  /// Number of parties currently in the queue.
  static int queuePartyCount(QuerySnapshot<Map<String, dynamic>>? snapshot) {
    return snapshot?.docs.length ?? 0;
  }

  /// Stream of members filtered by userId (for OrderPage).
  Stream<QuerySnapshot<Map<String, dynamic>>> watchMembersByUser(
    String restaurantId,
    String userId,
  ) =>
      _members(restaurantId).where('userId', isEqualTo: userId).snapshots();

  /// One-time get of member count.
  Future<int> getMemberCount(String restaurantId) async {
    final snap = await _members(restaurantId).get();
    return snap.docs.length;
  }

  /// Check if user already joined.
  Future<DocumentSnapshot<Map<String, dynamic>>> getMemberDoc(
    String restaurantId,
    String userId,
  ) =>
      _members(restaurantId).doc(userId).get();

  /// Add member to queue.
  Future<void> addMember(
    String restaurantId,
    String userId,
    Map<String, dynamic> data,
  ) =>
      _members(restaurantId).doc(userId).set(data);

  /// Remove member from queue.
  Future<void> removeMember(String restaurantId, String memberId) =>
      _members(restaurantId).doc(memberId).delete();

  /// Decrement queue length on restaurant doc.
  Future<void> decrementQueueLength(String restaurantId) =>
      _firestore.collection('restaurants').doc(restaurantId).update({
        'queueLength': FieldValue.increment(-1),
      });
}
