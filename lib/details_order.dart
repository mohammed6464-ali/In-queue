// ignore_for_file: unused_local_variable, unnecessary_cast, unused_element_parameter

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:url_launcher/url_launcher.dart'; // ✅ لإضافة فتح الخرائط

class OrderDetailsPage extends StatefulWidget {
  final String restaurantId;
  final String memberId;

  const OrderDetailsPage({
    super.key,
    required this.restaurantId,
    required this.memberId,
  });

  @override
  State<OrderDetailsPage> createState() => _OrderDetailsPageState();
}

class _OrderDetailsPageState extends State<OrderDetailsPage> {
  late Stream<int> _countdownStream;
  bool _readyDialogShown = false;

  String _fmtJoinTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    final mo = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$mo/$dd  $hh:$mm';
  }

  Future<void> _leaveQueue(BuildContext parentContext) async {
    try {
      final memberRef = FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .collection('members')
          .doc(widget.memberId);

      final memberSnap = await memberRef.get();
      final memberData = memberSnap.data() as Map<String, dynamic>?;

      String? userIdFromMember;
      if (memberData != null) {
        final uid = (memberData['userId'] ?? '').toString().trim();
        if (uid.isNotEmpty) {
          userIdFromMember = uid;
        }
      }

      await memberRef.delete().catchError((_) {});
      if (userIdFromMember != null && userIdFromMember.isNotEmpty) {
        final userJoinedRef = FirebaseFirestore.instance
            .collection('users')
            .doc(userIdFromMember)
            .collection('joinedRestaurants')
            .doc(widget.restaurantId);
        await userJoinedRef.delete().catchError((_) {});
      }

      if (parentContext.mounted) {
        Navigator.of(parentContext, rootNavigator: true).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const MainNavigationPage(initialIndex: 0),
          ),
          (route) => false,
        );
      }
    } catch (e) {
      if (parentContext.mounted) {
        ScaffoldMessenger.of(parentContext).showSnackBar(
          SnackBar(content: Text('Error leaving queue: $e')),
        );
      }
    }
  }

  void _confirmLeaveQueue(BuildContext parentContext, bool isArabic) {
    showDialog(
      context: parentContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          isArabic ? 'تأكيد الخروج' : 'Confirm Exit',
          style: const TextStyle(fontFamily: 'Tajawal'),
        ),
        content: Text(
          isArabic
              ? 'هل أنت متأكد أنك تريد الخروج من الطابور؟'
              : 'Are you sure you want to leave the queue?',
          style: const TextStyle(fontFamily: 'Tajawal'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(
              isArabic ? 'إلغاء' : 'Cancel',
              style: const TextStyle(fontFamily: 'Tajawal', color: Colors.red),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _leaveQueue(parentContext);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF0E3B2E),
            ),
            child: Text(
              isArabic ? 'تأكيد' : 'Confirm',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showReadyDialog(BuildContext context, bool isArabic) {
    if (_readyDialogShown) return;
    _readyDialogShown = true;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const _PulsingIcon(icon: Icons.notifications_active, size: 72),
            const SizedBox(height: 16),
            Text(
              isArabic ? 'حان دورك الآن في الطابور' : "It's your turn now",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isArabic
                  ? 'يُرجى التوجه للموظف لإتمام الطلب'
                  : 'Please proceed to the counter to be served',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontFamily: 'Tajawal', color: Colors.black54),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF0E3B2E),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  isArabic ? 'حسناً' : 'OK',
                  style: const TextStyle(
                      fontFamily: 'Tajawal', color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openMaps(String url) async {
    final Uri uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(uri, mode: LaunchMode.inAppWebView);
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isArabic = langProvider.isArabic;

    const brand = Color(0xFF0E3B2E);

    final restaurantRef =
        FirebaseFirestore.instance.collection('restaurants').doc(widget.restaurantId);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 251, 250, 249),
        body: StreamBuilder<DocumentSnapshot>(
          stream: restaurantRef.snapshots(),
          builder: (context, restSnap) {
            if (restSnap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (!restSnap.hasData || !restSnap.data!.exists) {
              return Center(
                child: Text(
                  isArabic ? 'المطعم غير موجود' : 'Restaurant not found',
                ),
              );
            }

            final restData = restSnap.data!.data() as Map<String, dynamic>;
            final restaurantName = restData['name'] ?? '';
            final imageUrl = restData['image_url'] ?? '';
            final address = restData['address'] ?? '';
            final mapsUrl = restData['mapsUrl'] ?? '';

            return StreamBuilder<QuerySnapshot>(
              stream: restaurantRef
                  .collection('members')
                  .orderBy('joinedAt', descending: false)
                  .snapshots(),
              builder: (context, membersSnap) {
                if (membersSnap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!membersSnap.hasData || membersSnap.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      isArabic
                          ? 'لا يوجد أعضاء في الطابور'
                          : 'No members in queue',
                    ),
                  );
                }

                final membersDocs = membersSnap.data!.docs;
                final index =
                    membersDocs.indexWhere((doc) => doc.id == widget.memberId);

                if (index == -1) {
                  return Center(
                    child: Text(
                      isArabic
                          ? 'لم يتم العثور على العضو في الطابور'
                          : 'Member not found in queue',
                    ),
                  );
                }

                final position = index + 1;
                final beforeYou = position - 1;

                final memberData =
                    membersDocs[index].data() as Map<String, dynamic>;
                final joinTime =
                    _fmtJoinTime(memberData['joinedAt'] as Timestamp?);

                // ✅ هنا التغيير الأساسي: استخدم expectedReadyAt بدل الحساب
                final ts = memberData['expectedReadyAt'] as Timestamp?;
                int initialSeconds = 0;
                if (ts != null) {
                  final endTime = ts.toDate();
                  initialSeconds =
                      endTime.difference(DateTime.now()).inSeconds;
                  if (initialSeconds < 0) initialSeconds = 0;
                }
                _countdownStream = Stream.periodic(const Duration(seconds: 1),
                    (tick) {
                  final remaining = initialSeconds - tick;
                  return remaining > 0 ? remaining : 0;
                }).take(initialSeconds + 1);

                return SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const SizedBox(height: 50),
                        // الهيدر + زر رجوع
                        Stack(
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: Transform.translate(
                                offset: const Offset(0, -11),
                                child: IconButton(
                                  icon: const Icon(Icons.arrow_back_ios_new),
                                  color: brand,
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                ),
                              ),
                            ),
                            Center(
                              child: Text(
                                isArabic
                                    ? 'تفاصيل الطلب'
                                    : 'Order Details',
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: brand,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                isArabic ? 'وقت الانضمام' : 'Join Time',
                                style: TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                joinTime,
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 8),
                        Center(
                          child: Container(
                            width: 320,
                            height: 2,
                            color: Colors.grey,
                          ),
                        ),

                        const SizedBox(height: 20),
                        Center(
                          child: Text(
                            restaurantName,
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          height: 160,
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(12),
                            image: imageUrl.isNotEmpty
                                ? DecorationImage(
                                    image: NetworkImage(imageUrl),
                                    fit: BoxFit.cover,
                                  )
                                : null,
                          ),
                        ),

                        const SizedBox(height: 15),
                        if (address.isNotEmpty || mapsUrl.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.location_on,
                                size: 18,
                                color: Colors.redAccent,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  address,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (mapsUrl.isNotEmpty)
                                IconButton(
                                  icon: const Icon(Icons.map,
                                      color: Colors.blue),
                                  tooltip: 'افتح في خرائط جوجل',
                                  onPressed: () => _openMaps(mapsUrl),
                                ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 18),
                        Text(
                          isArabic
                              ? 'تم الانضمام للطابور '
                              : '! You have joined the queue',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.green,
                          ),
                        ),

                        const SizedBox(height: 10),
                        ElevatedButton(
                          onPressed: () =>
                              _confirmLeaveQueue(context, isArabic),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: brand,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          child: Text(
                            isArabic ? 'الخروج من الطابور' : 'Leave Queue',
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 15,
                                ),
                                children: [
                                  TextSpan(
                                    text: isArabic
                                        ? 'قبلك في الطابور: '
                                        : 'Before you in queue: ',
                                    style: const TextStyle(color: Colors.black),
                                  ),
                                  TextSpan(
                                    text: '$beforeYou',
                                    style:
                                        const TextStyle(color: Colors.green),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 15,
                                ),
                                children: [
                                  TextSpan(
                                    text: isArabic
                                        ? 'رقمك في الطابور: '
                                        : 'Your position: ',
                                    style: const TextStyle(color: Colors.black),
                                  ),
                                  TextSpan(
                                    text: '$position',
                                    style:
                                        const TextStyle(color: Colors.green),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            StreamBuilder<int>(
                              stream: _countdownStream,
                              builder: (context, snapshot) {
                                final totalSeconds =
                                    snapshot.data ?? initialSeconds;
                                final mm = (totalSeconds ~/ 60)
                                    .toString()
                                    .padLeft(2, '0');
                                final ss = (totalSeconds % 60)
                                    .toString()
                                    .padLeft(2, '0');

                                if (totalSeconds == 0 && !_readyDialogShown) {
                                  WidgetsBinding.instance
                                      .addPostFrameCallback((_) {
                                    if (mounted) {
                                      _showReadyDialog(context, isArabic);
                                    }
                                  });
                                }

                                return RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 15,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: isArabic
                                            ? 'مدة الانتظار المتوقعة: '
                                            : 'Estimated wait time: ',
                                        style: const TextStyle(
                                          color: Colors.black,
                                        ),
                                      ),
                                      TextSpan(
                                        text: '$mm:$ss',
                                        style: const TextStyle(
                                          color: Colors.green,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _PulsingIcon extends StatefulWidget {
  final IconData icon;
  final double size;
  const _PulsingIcon({required this.icon, this.size = 64, super.key});

  @override
  State<_PulsingIcon> createState() => _PulsingIconState();
}

class _PulsingIconState extends State<_PulsingIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
        ..repeat(reverse: true);
  late final Animation<double> _scale =
      Tween(begin: 0.9, end: 1.1).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Icon(widget.icon, size: widget.size, color: Color(0xFF0E3B2E)),
    );
  }
}
