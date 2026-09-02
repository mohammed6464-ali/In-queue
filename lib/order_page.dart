// ignore_for_file: unused_local_variable

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/details_order.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:flutter_application_in_queue_mac/repositories/queue_repository.dart';
import 'package:flutter_application_in_queue_mac/repositories/restaurant_repository.dart';
import 'package:flutter_application_in_queue_mac/repositories/user_repository.dart';
import 'package:flutter_application_in_queue_mac/services/auth_service.dart';
import 'package:provider/provider.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFF4F4F2);
const _textSecondary = Color(0xFF8A8A8A);

const _arabicMonths = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  int _selectedTab = 0;

  String _queueLabel(String name, int position) {
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'Q';
    return '$letter-$position';
  }

  int _expectedMinutes(Timestamp? ts) {
    if (ts == null) return 0;
    final diff = ts.toDate().difference(DateTime.now()).inMinutes;
    return diff < 0 ? 0 : diff;
  }

  String _formatHistoryDate(Timestamp? ts, bool isArabic) {
    if (ts == null) return '';
    final dt = ts.toDate();
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? (isArabic ? 'م' : 'PM') : (isArabic ? 'ص' : 'AM');

    if (isArabic) {
      final month = _arabicMonths[dt.month - 1];
      return '${dt.day} $month ${dt.year} • $hour:$minute $period';
    }

    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} • $hour:$minute $period';
  }

  String _historyQueueLabel(String name, Timestamp? ts) {
    final letter = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : 'Q';
    final number = ts?.toDate().day ?? 0;
    return '$letter-$number';
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AuthService.instance.currentUser;
    final uid = currentUser?.uid;
    final langProvider = Provider.of<LanguageProvider>(context);
    final isArabic = langProvider.isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: uid == null
              ? _GuestState(isArabic: isArabic)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: Row(
                              children: [
                                Image.asset(
                                  'assets/img/in_queue_logo.png',
                                  width: 56,
                                  height: 56,
                                  fit: BoxFit.contain,
                                ),
                                const Spacer(),
                                Text(
                                  isArabic
                                      ? 'طوابير الانتظار'
                                      : 'Waiting Queues',
                                  style: const TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A2B3C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isArabic
                                ? 'تتبع وإدارة طوابيرك الحالية والسابقة.'
                                : 'Track and manage your current and past queues.',
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 14,
                              color: _textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _TabSwitcher(
                            isArabic: isArabic,
                            selectedTab: _selectedTab,
                            onChanged: (index) =>
                                setState(() => _selectedTab = index),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: _selectedTab == 0
                          ? _CurrentTab(
                              uid: uid,
                              isArabic: isArabic,
                              queueLabel: _queueLabel,
                              expectedMinutes: _expectedMinutes,
                              formatHistoryDate: _formatHistoryDate,
                              historyQueueLabel: _historyQueueLabel,
                            )
                          : _HistoryTab(
                              uid: uid,
                              isArabic: isArabic,
                              formatHistoryDate: _formatHistoryDate,
                              historyQueueLabel: _historyQueueLabel,
                            ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _GuestState extends StatelessWidget {
  final bool isArabic;

  const _GuestState({required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          isArabic
              ? 'من فضلك قم بتسجيل الدخول لعرض الطوابير الخاصة بك'
              : 'Please log in to view your queues',
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: _primary,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _TabSwitcher extends StatelessWidget {
  final bool isArabic;
  final int selectedTab;
  final ValueChanged<int> onChanged;

  const _TabSwitcher({
    required this.isArabic,
    required this.selectedTab,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final labels = isArabic ? ['الحالية', 'السجل'] : ['Current', 'History'];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFECECEA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(2, (index) {
          final isActive = selectedTab == index;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isActive ? _primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: Text(
                  labels[index],
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: isActive ? Colors.white : const Color(0xFF1A2B3C),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _CurrentTab extends StatelessWidget {
  final String uid;
  final bool isArabic;
  final String Function(String name, int position) queueLabel;
  final int Function(Timestamp? ts) expectedMinutes;
  final String Function(Timestamp? ts, bool isArabic) formatHistoryDate;
  final String Function(String name, Timestamp? ts) historyQueueLabel;

  const _CurrentTab({
    required this.uid,
    required this.isArabic,
    required this.queueLabel,
    required this.expectedMinutes,
    required this.formatHistoryDate,
    required this.historyQueueLabel,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: RestaurantRepository.instance.watchRestaurants(),
      builder: (context, restaurantsSnap) {
        if (restaurantsSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: _primary));
        }

        final restaurants = restaurantsSnap.data?.docs ?? [];

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: UserRepository.instance.watchUserOrders(uid),
          builder: (context, ordersSnap) {
            final historyDocs = (ordersSnap.data?.docs ?? []).toList()
              ..sort((a, b) {
                final aTs = a.data()['createdAt'] as Timestamp?;
                final bTs = b.data()['createdAt'] as Timestamp?;
                if (aTs == null && bTs == null) return 0;
                if (aTs == null) return 1;
                if (bTs == null) return -1;
                return bTs.compareTo(aTs);
              });

            if (restaurants.isEmpty && historyDocs.isEmpty) {
              return _EmptyState(
                isArabic: isArabic,
                message: isArabic ? 'لا يوجد طلبات حالياً' : 'No orders currently',
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              children: [
                _SectionTitle(title: isArabic ? 'نشط الآن' : 'Active Now'),
                const SizedBox(height: 12),
                ...restaurants.map((restDoc) {
                  return _ActiveRestaurantSection(
                    restaurantId: restDoc.id,
                    restaurantData: restDoc.data(),
                    uid: uid,
                    isArabic: isArabic,
                    queueLabel: queueLabel,
                    expectedMinutes: expectedMinutes,
                  );
                }),
                if (historyDocs.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _SectionTitle(
                    title: isArabic ? 'السابق' : 'Previous',
                  ),
                  const SizedBox(height: 12),
                  ...historyDocs.map((doc) {
                    final data = doc.data();
                    final name = data['restaurantName']?.toString() ?? '';
                    final imageUrl = data['image_url']?.toString() ?? '';
                    final createdAt = data['createdAt'] as Timestamp?;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _HistoryQueueCard(
                        restaurantName: name,
                        imageUrl: imageUrl,
                        dateText: formatHistoryDate(createdAt, isArabic),
                        queueLabel: historyQueueLabel(name, createdAt),
                        isArabic: isArabic,
                      ),
                    );
                  }),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

class _ActiveRestaurantSection extends StatelessWidget {
  final String restaurantId;
  final Map<String, dynamic> restaurantData;
  final String uid;
  final bool isArabic;
  final String Function(String name, int position) queueLabel;
  final int Function(Timestamp? ts) expectedMinutes;

  const _ActiveRestaurantSection({
    required this.restaurantId,
    required this.restaurantData,
    required this.uid,
    required this.isArabic,
    required this.queueLabel,
    required this.expectedMinutes,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: QueueRepository.instance.watchMembersByUser(restaurantId, uid),
      builder: (context, memberSnap) {
        if (!memberSnap.hasData || memberSnap.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        final memberDoc = memberSnap.data!.docs.first;
        final memberData = memberDoc.data();
        final restaurantName =
            restaurantData['name']?.toString() ?? (isArabic ? 'مطعم' : 'Restaurant');
        final imageUrl = restaurantData['image_url']?.toString() ?? '';

        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: QueueRepository.instance.watchMembers(restaurantId),
          builder: (context, allMembersSnap) {
            int position = 1;
            if (allMembersSnap.hasData) {
              final docs = allMembersSnap.data!.docs;
              final index = docs.indexWhere((d) => d.id == memberDoc.id);
              if (index != -1) position = index + 1;
            }

            final waitMinutes = expectedMinutes(
              memberData['expectedReadyAt'] as Timestamp?,
            );

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _ActiveQueueCard(
                  restaurantName: restaurantName,
                  imageUrl: imageUrl,
                  queueLabel: queueLabel(restaurantName, position),
                  waitMinutes: waitMinutes,
                  isArabic: isArabic,
                  onViewDetails: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => OrderDetailsPage(
                          restaurantId: restaurantId,
                          memberId: memberDoc.id,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),
              ],
            );
          },
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  final String uid;
  final bool isArabic;
  final String Function(Timestamp? ts, bool isArabic) formatHistoryDate;
  final String Function(String name, Timestamp? ts) historyQueueLabel;

  const _HistoryTab({
    required this.uid,
    required this.isArabic,
    required this.formatHistoryDate,
    required this.historyQueueLabel,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: UserRepository.instance.watchUserOrders(uid),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: _primary));
        }

        final docs = (snapshot.data?.docs ?? []).toList()
          ..sort((a, b) {
            final aTs = a.data()['createdAt'] as Timestamp?;
            final bTs = b.data()['createdAt'] as Timestamp?;
            if (aTs == null && bTs == null) return 0;
            if (aTs == null) return 1;
            if (bTs == null) return -1;
            return bTs.compareTo(aTs);
          });

        if (docs.isEmpty) {
          return _EmptyState(
            isArabic: isArabic,
            message: isArabic ? 'لا يوجد سجل سابق' : 'No queue history yet',
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            _SectionTitle(title: isArabic ? 'السجل' : 'History'),
            const SizedBox(height: 12),
            ...docs.map((doc) {
              final data = doc.data();
              final name = data['restaurantName']?.toString() ?? '';
              final imageUrl = data['image_url']?.toString() ?? '';
              final createdAt = data['createdAt'] as Timestamp?;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _HistoryQueueCard(
                  restaurantName: name,
                  imageUrl: imageUrl,
                  dateText: formatHistoryDate(createdAt, isArabic),
                  queueLabel: historyQueueLabel(name, createdAt),
                  isArabic: isArabic,
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;

  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Tajawal',
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF1A2B3C),
      ),
    );
  }
}

class _ActiveQueueCard extends StatelessWidget {
  final String restaurantName;
  final String imageUrl;
  final String queueLabel;
  final int waitMinutes;
  final bool isArabic;
  final VoidCallback onViewDetails;

  const _ActiveQueueCard({
    required this.restaurantName,
    required this.imageUrl,
    required this.queueLabel,
    required this.waitMinutes,
    required this.isArabic,
    required this.onViewDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _RestaurantThumb(imageUrl: imageUrl),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      restaurantName,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A2B3C),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isArabic ? 'في الانتظار' : 'Waiting',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 13,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F6F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _StatColumn(
                    label: isArabic ? 'رقمك' : 'Your Number',
                    value: queueLabel,
                  ),
                ),
                Container(
                  width: 1,
                  height: 44,
                  color: Colors.grey.shade300,
                ),
                Expanded(
                  child: _StatColumn(
                    label: isArabic ? 'الوقت المتوقع' : 'Expected Time',
                    value: isArabic
                        ? '$waitMinutes دقيقة'
                        : '$waitMinutes min',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onViewDetails,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isArabic ? 'عرض التفاصيل' : 'View Details',
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isArabic ? Icons.arrow_back : Icons.arrow_forward,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryQueueCard extends StatelessWidget {
  final String restaurantName;
  final String imageUrl;
  final String dateText;
  final String queueLabel;
  final bool isArabic;

  const _HistoryQueueCard({
    required this.restaurantName,
    required this.imageUrl,
    required this.dateText,
    required this.queueLabel,
    required this.isArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          _RestaurantThumb(imageUrl: imageUrl, size: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  restaurantName,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A2B3C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  dateText,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    color: _textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F1FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isArabic ? 'مكتمل' : 'Completed',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3B82C4),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                queueLabel,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RestaurantThumb extends StatelessWidget {
  final String imageUrl;
  final double size;

  const _RestaurantThumb({
    required this.imageUrl,
    this.size = 48,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFF0F0EE),
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.restaurant,
                  color: Colors.grey.shade500,
                  size: size * 0.45,
                ),
              )
            : Icon(
                Icons.restaurant,
                color: Colors.grey.shade500,
                size: size * 0.45,
              ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;

  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 12,
            color: _textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A2B3C),
          ),
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isArabic;
  final String message;

  const _EmptyState({required this.isArabic, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 16,
            color: _textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
