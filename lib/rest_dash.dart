import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RestDash extends StatelessWidget {
  final String restaurantId;
  final String? restaurantName;

  const RestDash({
    super.key,
    required this.restaurantId,
    this.restaurantName,
  });

  String _fmt(dynamic ts) {
    DateTime dt;
    if (ts is Timestamp) {
      dt = ts.toDate();
    } else if (ts is DateTime) {
      dt = ts;
    } else {
      dt = DateTime.now();
    }
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    return '$mo/$dd  $hh:$mm';
  }

  Future<void> _approveAndRemove(
      String memberId, Map<String, dynamic> memberData) async {
    try {
      final restaurantRef =
          FirebaseFirestore.instance.collection('restaurants').doc(restaurantId);

      final userId = memberData['userId'] ?? '';
      if (userId.isEmpty) {
        debugPrint("User ID not found for member $memberId");
        return;
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('orders')
          .doc(restaurantId)
          .set({
        'restaurantId': restaurantId,
        'restaurantName': restaurantName ?? '',
        'image_url': memberData['image_url'] ?? '',
        'status': 'تم التحضير',
        'createdAt': memberData['joinedAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await restaurantRef.collection('members').doc(memberId).delete();
      await restaurantRef.update({'queueLength': FieldValue.increment(-1)});

      debugPrint(
          "Member approved, moved to orders and removed from queue: $memberId");
    } catch (e) {
      debugPrint("Error approving/removing member: $e");
    }
  }

  Future<void> _openQueueSettings(BuildContext context) async {
    final doc = await FirebaseFirestore.instance
        .collection('restaurants')
        .doc(restaurantId)
        .get();

    bool isOpen = (doc.data()?['isQueueOpen'] as bool?) ?? true;
    bool isCrowded = (doc.data()?['isCrowded'] as bool?) ?? false;
    int baseWait = (doc.data()?['baseWaitMinutes'] as int?) ?? 2;
    int incrementWait = (doc.data()?['incrementWaitMinutes'] as int?) ?? 3;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const Text(
                      'إعدادات الطابور',
                      style: TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    SwitchListTile(
                      title: const Text(
                        'حالة الطابور',
                        style: TextStyle(
                            fontFamily: 'Tajawal', fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        isOpen ? 'مفتوح' : 'مغلق',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          color: isOpen ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      value: isOpen,
                      onChanged: (v) => setModalState(() => isOpen = v),
                      activeColor: Color(0xFF0E3B2E),
                    ),

                    SwitchListTile(
                      title: const Text(
                        'المطعم مزدحم',
                        style: TextStyle(
                            fontFamily: 'Tajawal', fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        isCrowded ? 'نعم، يوجد ازدحام' : 'لا، غير مزدحم',
                        style: TextStyle(
                          fontFamily: 'Tajawal',
                          color: isCrowded ? Colors.orange : Colors.blueGrey,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      value: isCrowded,
                      onChanged: (v) => setModalState(() => isCrowded = v),
                      activeColor: Color(0xFF0E3B2E),
                    ),

                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Text(
                          'الوقت لأول زبون (دقيقة): ',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            initialValue: baseWait.toString(),
                            keyboardType: TextInputType.number,
                            onChanged: (v) {
                              final val = int.tryParse(v) ?? 2;
                              setModalState(() => baseWait = val);
                            },
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 6),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        const Text(
                          'الوقت لكل زبون بعده (دقيقة): ',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            initialValue: incrementWait.toString(),
                            keyboardType: TextInputType.number,
                            onChanged: (v) {
                              final val = int.tryParse(v) ?? 3;
                              setModalState(() => incrementWait = val);
                            },
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 6),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          try {
                            await FirebaseFirestore.instance
                                .collection('restaurants')
                                .doc(restaurantId)
                                .update({
                              'isQueueOpen': isOpen,
                              'isCrowded': isCrowded,
                              'baseWaitMinutes': baseWait,
                              'incrementWaitMinutes': incrementWait,
                            });

                            if (context.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'تم حفظ الإعدادات بنجاح ✅',
                                    style: TextStyle(fontFamily: 'Tajawal'),
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text('تعذر حفظ الإعدادات: $e')),
                              );
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF0E3B2E),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: const Text(
                          'حفظ',
                          style: TextStyle(
                              fontFamily: 'Tajawal',
                              color: Colors.white,
                              fontSize: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(restaurantId.isNotEmpty, 'restaurantId must not be empty');

    final stream = FirebaseFirestore.instance
        .collection('restaurants')
        .doc(restaurantId)
        .collection('members')
        .orderBy('joinedAt')
        .snapshots();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8EFE7),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF8EFE7),
          elevation: 0,
          centerTitle: true,
          title: Text(
            restaurantName ?? 'قائمة الانضمام',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF6F6A63),
            ),
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.settings, color: Color(0xFF6F6A63)),
              onPressed: () => _openQueueSettings(context),
              tooltip: 'إعدادات الطابور',
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: stream,
                        builder: (context, snap) {
                          if (snap.connectionState == ConnectionState.waiting) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          if (snap.hasError) {
                            return Center(
                              child: Text(
                                'تعذّر جلب القائمة:\n${snap.error}',
                                textAlign: TextAlign.center,
                                style:
                                    const TextStyle(fontFamily: 'Tajawal'),
                              ),
                            );
                          }

                          final docs = snap.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return const Center(
                              child: Text(
                                'لا يوجد منضمّون حتى الآن',
                                style: TextStyle(
                                    fontFamily: 'Tajawal', fontSize: 16),
                              ),
                            );
                          }

                          return ListView.separated(
                            itemCount: docs.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final d = docs[index].data();
                              final memberId = docs[index].id;
                              final userId = (d['userId'] ?? '').toString();
                              final when = _fmt(d['joinedAt']);

                              return FutureBuilder<
                                  DocumentSnapshot<Map<String, dynamic>>>(
                                future: FirebaseFirestore.instance
                                    .collection('users')
                                    .doc(userId)
                                    .get(),
                                builder: (context, userSnap) {
                                  String name = 'بدون اسم';
                                  String phone = 'بدون رقم';

                                  if (userSnap.hasData &&
                                      userSnap.data!.exists) {
                                    final userData =
                                        userSnap.data!.data()!;
                                    name = (userData['name'] ?? 'بدون اسم')
                                        .toString();
                                    phone =
                                        (userData['phone'] ?? 'بدون رقم')
                                            .toString();
                                  }

                                  int partySize = 1;
                                  final ps = d['partySize'];
                                  if (ps is int && ps > 0) {
                                    partySize = ps;
                                  } else if (ps is num && ps > 0) {
                                    partySize = ps.toInt();
                                  }

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(22),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.04),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () => _approveAndRemove(
                                              memberId, d),
                                          child: Container(
                                            width: 28,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: Colors.black54,
                                                  width: 1),
                                              color: Colors.white,
                                            ),
                                            child: const Icon(
                                              Icons.check,
                                              size: 18,
                                              color: Color(0xFF6FAF6B),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                style: const TextStyle(
                                                  fontFamily: 'Tajawal',
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.black87,
                                                ),
                                                overflow:
                                                    TextOverflow.ellipsis,
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                phone,
                                                style: const TextStyle(
                                                  fontFamily: 'Tajawal',
                                                  fontSize: 14,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Row(
                                                children: [
                                                  const Icon(
                                                      Icons
                                                          .people_alt_outlined,
                                                      size: 16,
                                                      color: Colors.black54),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    'عدد الأشخاص: $partySize',
                                                    style: const TextStyle(
                                                      fontFamily: 'Tajawal',
                                                      fontSize: 13,
                                                      color: Colors.black87,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                when,
                                                style: const TextStyle(
                                                  fontFamily: 'Tajawal',
                                                  fontSize: 13,
                                                  color: Colors.black54,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
