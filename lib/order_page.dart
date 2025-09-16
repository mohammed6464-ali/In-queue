// ignore_for_file: unused_local_variable

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_in_queue_mac/details_order.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';

class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  String _fmtJoinTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    final mo = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$mo/$dd  $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    const brand = Color(0xFF0E3B2E);
    final currentUser = FirebaseAuth.instance.currentUser;
    final uid = currentUser?.uid; // ✅ لو ضيف هتكون null
    final langProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 251, 250, 249),
      body: SafeArea(
        child: Directionality(
          textDirection:
              langProvider.isArabic ? TextDirection.rtl : TextDirection.ltr,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 25),
                Text(
                  langProvider.isArabic ? 'طوابير الإنتظار' : 'Waiting Queues',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color:Color(0xFF0E3B2E),
                  ),
                ),
                const SizedBox(height: 20),

                // ✅ لو المستخدم ضيف
                if (uid == null)
                  Expanded(
                    child: Center(
                      child: Text(
                        langProvider.isArabic
                            ? 'من فضلك قم بتسجيل الدخول لعرض الطوابير الخاصة بك'
                            : 'Please log in to view your queues',
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:Color(0xFF0E3B2E),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  // ✅ لو المستخدم مسجل دخول
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('restaurants')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (!snapshot.hasData ||
                            snapshot.data!.docs.isEmpty) {
                          return Center(
                            child: Text(
                              langProvider.isArabic
                                  ? 'لا يوجد طلبات حالياً'
                                  : 'No orders currently',
                            ),
                          );
                        }

                        final allRestaurants = snapshot.data!.docs;

                        return ListView(
                          children: allRestaurants.map((restDoc) {
                            return StreamBuilder<QuerySnapshot>(
                              stream: restDoc.reference
                                  .collection('members')
                                  .where('userId', isEqualTo: uid)
                                  .snapshots(),
                              builder: (context, memberSnap) {
                                if (!memberSnap.hasData ||
                                    memberSnap.data!.docs.isEmpty) {
                                  return const SizedBox.shrink();
                                }

                                final restData =
                                    restDoc.data() as Map<String, dynamic>;
                                final memberData = memberSnap
                                        .data!.docs.first
                                        .data()
                                    as Map<String, dynamic>;
                                final joinTime = _fmtJoinTime(
                                  memberData['joinedAt'] as Timestamp?,
                                );

                                return Column(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        restData['image_url'] ?? '',
                                        height: 160,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      restData['name'] ??
                                          (langProvider.isArabic
                                              ? 'مطعم'
                                              : 'Restaurant'),
                                      style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      joinTime,
                                      style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black54,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      langProvider.isArabic
                                          ? 'في الإنتظار'
                                          : 'Waiting',
                                      style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ElevatedButton(
                                      onPressed: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => OrderDetailsPage(
                                              restaurantId: restDoc.id,
                                              memberId: memberSnap
                                                  .data!.docs.first.id,
                                            ),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: brand,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 40,
                                          vertical: 10,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                      ),
                                      child: Text(
                                        langProvider.isArabic
                                            ? 'عرض التفاصيل'
                                            : 'View Details',
                                        style: const TextStyle(
                                          fontFamily: 'Tajawal',
                                          fontSize: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Container(
                                      width: 320,
                                      height: 1,
                                      color: const Color.fromARGB(
                                        255,
                                        35,
                                        34,
                                        34,
                                      ),
                                    ),
                                    const SizedBox(height: 30),
                                  ],
                                );
                              },
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
