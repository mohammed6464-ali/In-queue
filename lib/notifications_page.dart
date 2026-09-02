import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/details_order.dart';
import 'package:flutter_application_in_queue_mac/services/auth_service.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFF4F4F2);
const _textSecondary = Color(0xFF8A8A8A);

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>>? _notificationsStream(
    String? uid,
  ) {
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  String _sectionKey(Timestamp? createdAt) {
    if (createdAt == null) return 'earlier';
    final date = createdAt.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'today';
    if (diff == 1) return 'yesterday';
    return 'earlier';
  }

  String _sectionTitle(String key, bool isArabic) {
    switch (key) {
      case 'today':
        return isArabic ? 'اليوم' : 'Today';
      case 'yesterday':
        return isArabic ? 'الأمس' : 'Yesterday';
      default:
        return isArabic ? 'سابقاً' : 'Earlier';
    }
  }

  String _relativeTime(Timestamp? createdAt, bool isArabic) {
    if (createdAt == null) return '';
    final date = createdAt.toDate();
    final diff = DateTime.now().difference(date);

    if (diff.inMinutes < 1) {
      return isArabic ? 'الآن' : 'Now';
    }
    if (diff.inMinutes < 60) {
      return isArabic
          ? 'قبل ${diff.inMinutes} دقيقة'
          : '${diff.inMinutes} min ago';
    }
    if (diff.inHours < 24) {
      return isArabic
          ? 'قبل ${diff.inHours} ساعة'
          : '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) {
      return isArabic ? 'أمس' : 'Yesterday';
    }
    if (diff.inDays < 7) {
      return isArabic ? 'قبل ${diff.inDays} أيام' : '${diff.inDays}d ago';
    }
    final dd = date.day.toString().padLeft(2, '0');
    final mm = date.month.toString().padLeft(2, '0');
    return '$dd/$mm/${date.year}';
  }

  Future<void> _openNotification(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data() ?? {};
    if (data['read'] != true) {
      await doc.reference.update({'read': true}).catchError((_) {});
    }

    final type = (data['type'] ?? '').toString();
    final restaurantId = (data['restaurantId'] ?? '').toString();
    final memberId = (data['memberId'] ?? '').toString();

    const detailTypes = {
      'queue_joined',
      'queue_near_turn',
      'queue_turn',
      'queue_accepted',
    };

    if (detailTypes.contains(type) &&
        restaurantId.isNotEmpty &&
        memberId.isNotEmpty &&
        context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OrderDetailsPage(
            restaurantId: restaurantId,
            memberId: memberId,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageProvider>().isArabic;
    final uid = AuthService.instance.currentUser?.uid;
    final stream = _notificationsStream(uid);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(
                        isArabic
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_back_ios_new_rounded,
                        color: const Color(0xFF1A2B3C),
                        size: 20,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        isArabic ? 'الإشعارات' : 'Notifications',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A2B3C),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),
              Container(height: 1, color: Colors.grey.shade200),
              Expanded(
                child: uid == null
                    ? _EmptyState(
                        isArabic: isArabic,
                        message: isArabic
                            ? 'سجّل الدخول لعرض إشعاراتك'
                            : 'Sign in to see your notifications',
                      )
                    : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: stream,
                        builder: (context, snap) {
                          if (snap.connectionState ==
                              ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: _primary,
                              ),
                            );
                          }

                          if (snap.hasError) {
                            return _EmptyState(
                              isArabic: isArabic,
                              message: isArabic
                                  ? 'تعذّر تحميل الإشعارات'
                                  : 'Could not load notifications',
                            );
                          }

                          final docs = snap.data?.docs ?? [];
                          if (docs.isEmpty) {
                            return _EmptyState(
                              isArabic: isArabic,
                              message: isArabic
                                  ? 'لا توجد إشعارات بعد'
                                  : 'No notifications yet',
                            );
                          }

                          final sections = <String>[];
                          final grouped =
                              <String, List<QueryDocumentSnapshot<Map<String, dynamic>>>>{};

                          for (final doc in docs) {
                            final key = _sectionKey(
                              doc.data()['createdAt'] as Timestamp?,
                            );
                            grouped.putIfAbsent(key, () => []).add(doc);
                            if (!sections.contains(key)) sections.add(key);
                          }

                          return ListView(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                            children: [
                              for (final section in sections) ...[
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Text(
                                    _sectionTitle(section, isArabic),
                                    style: const TextStyle(
                                      fontFamily: 'Tajawal',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A2B3C),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ...(grouped[section] ?? []).map(
                                  (doc) {
                                    final data = doc.data();
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 12),
                                      child: _NotificationCard(
                                        title:
                                            (data['title'] ?? '').toString(),
                                        body: (data['body'] ?? '').toString(),
                                        time: _relativeTime(
                                          data['createdAt'] as Timestamp?,
                                          isArabic,
                                        ),
                                        type:
                                            (data['type'] ?? '').toString(),
                                        isUnread: data['read'] != true,
                                        onTap: () =>
                                            _openNotification(context, doc),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 8),
                              ],
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool isArabic;
  final String message;

  const _EmptyState({
    required this.isArabic,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.notifications_none_rounded,
              size: 56,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 15,
                color: _textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final String title;
  final String body;
  final String time;
  final String type;
  final bool isUnread;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.title,
    required this.body,
    required this.time,
    required this.type,
    required this.isUnread,
    required this.onTap,
  });

  ({IconData icon, Color bg, Color color}) _style() {
    switch (type) {
      case 'queue_turn':
      case 'queue_accepted':
        return (
          icon: Icons.check_rounded,
          bg: const Color(0xFFE8F5EE),
          color: _primary,
        );
      case 'queue_near_turn':
        return (
          icon: Icons.schedule_rounded,
          bg: const Color(0xFFE8EBF5),
          color: const Color(0xFF5B6B8A),
        );
      case 'queue_removed':
      case 'queue_cancelled':
        return (
          icon: Icons.cancel_outlined,
          bg: const Color(0xFFFDECEC),
          color: const Color(0xFFB3261E),
        );
      case 'queue_joined':
      default:
        return (
          icon: Icons.notifications_none_rounded,
          bg: const Color(0xFFE8F5EE),
          color: _primary,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _style();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isUnread ? const Color(0xFFF3FAF6) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isUnread
                  ? _primary.withValues(alpha: 0.18)
                  : const Color(0xFFECECEC),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: style.bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(style.icon, color: style.color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title.isEmpty ? type : title,
                            style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 15,
                              fontWeight:
                                  isUnread ? FontWeight.bold : FontWeight.w600,
                              color: const Color(0xFF1A2B3C),
                            ),
                          ),
                        ),
                        if (isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsetsDirectional.only(end: 6),
                            decoration: const BoxDecoration(
                              color: _primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        Text(
                          time,
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 12,
                            color: _textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      body,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 13,
                        color: _textSecondary,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Live unread notifications count for the home badge.
Stream<int> watchUnreadNotificationsCount() {
  final uid = AuthService.instance.currentUser?.uid;
  if (uid == null) {
    return Stream.value(0);
  }

  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('notifications')
      .where('read', isEqualTo: false)
      .snapshots()
      .map((snap) => snap.docs.length);
}
