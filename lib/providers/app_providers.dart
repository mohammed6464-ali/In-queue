import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../repositories/restaurant_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/queue_repository.dart';

/// Provider for current user - avoids redundant auth checks.
final currentUserProvider = StreamProvider<User?>((ref) {
  return AuthService.instance.authStateChanges;
});

/// Provider for restaurants stream. Single source reduces duplicate listeners.
final restaurantsStreamProvider = StreamProvider<QuerySnapshot<Map<String, dynamic>>>((ref) {
  return RestaurantRepository.instance.watchRestaurants();
});

/// Provider for current user's Firestore document (when logged in).
/// Pass empty string for guest - returns stream that emits null.
final currentUserDocProvider = StreamProvider.family<DocumentSnapshot<Map<String, dynamic>>?, String>((ref, uid) {
  if (uid.isEmpty) return Stream.value(null);
  return UserRepository.instance.watchUser(uid) ?? Stream.value(null);
});

/// Provider for queue members of a restaurant.
final queueMembersProvider = StreamProvider.family<QuerySnapshot<Map<String, dynamic>>, String>((ref, restaurantId) {
  return QueueRepository.instance.watchMembers(restaurantId);
});
