import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFF4F4F2);
const _textSecondary = Color(0xFF8A8A8A);

enum _NotificationType { queueUpdate, reminder, offer }

class _NotificationItem {
  final String sectionKey;
  final String title;
  final String body;
  final String time;
  final _NotificationType type;

  const _NotificationItem({
    required this.sectionKey,
    required this.title,
    required this.body,
    required this.time,
    required this.type,
  });
}

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  static const _arItems = [
    _NotificationItem(
      sectionKey: 'today',
      title: 'تحديث الطابور',
      body: 'حان دورك الآن في مطعم أغاني لونج! يرجى التوجه للمدخل.',
      time: 'الآن',
      type: _NotificationType.queueUpdate,
    ),
    _NotificationItem(
      sectionKey: 'today',
      title: 'تذكير',
      body: 'بقي 5 دقائق على دورك في محمصة أكسير.',
      time: 'قبل 15 دقيقة',
      type: _NotificationType.reminder,
    ),
    _NotificationItem(
      sectionKey: 'yesterday',
      title: 'عرض خاص',
      body: 'احصل على خصم 20% في مطعم البيتزا عند الانضمام للطابور اليوم.',
      time: 'أمس',
      type: _NotificationType.offer,
    ),
  ];

  static const _enItems = [
    _NotificationItem(
      sectionKey: 'today',
      title: 'Queue Update',
      body: "It's your turn at Aghani Lounge! Please head to the entrance.",
      time: 'Now',
      type: _NotificationType.queueUpdate,
    ),
    _NotificationItem(
      sectionKey: 'today',
      title: 'Reminder',
      body: '5 minutes left until your turn at Aseer Roastery.',
      time: '15 min ago',
      type: _NotificationType.reminder,
    ),
    _NotificationItem(
      sectionKey: 'yesterday',
      title: 'Special Offer',
      body: 'Get 20% off at Pizza Restaurant when you join the queue today.',
      time: 'Yesterday',
      type: _NotificationType.offer,
    ),
  ];

  String _sectionTitle(String key, bool isArabic) {
    switch (key) {
      case 'today':
        return isArabic ? 'اليوم' : 'Today';
      case 'yesterday':
        return isArabic ? 'الأمس' : 'Yesterday';
      default:
        return key;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageProvider>().isArabic;
    final items = isArabic ? _arItems : _enItems;

    final sections = <String>[];
    for (final item in items) {
      if (!sections.contains(item.sectionKey)) {
        sections.add(item.sectionKey);
      }
    }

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
              Container(
                height: 1,
                color: Colors.grey.shade200,
              ),
              Expanded(
                child: ListView(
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
                      ...items
                          .where((item) => item.sectionKey == section)
                          .map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _NotificationCard(item: item),
                            ),
                          ),
                      const SizedBox(height: 8),
                    ],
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

class _NotificationCard extends StatelessWidget {
  final _NotificationItem item;

  const _NotificationCard({required this.item});

  ({IconData icon, Color bg, Color color}) _style() {
    switch (item.type) {
      case _NotificationType.queueUpdate:
        return (
          icon: Icons.check_rounded,
          bg: const Color(0xFFE8F5EE),
          color: _primary,
        );
      case _NotificationType.reminder:
        return (
          icon: Icons.schedule_rounded,
          bg: const Color(0xFFE8EBF5),
          color: const Color(0xFF5B6B8A),
        );
      case _NotificationType.offer:
        return (
          icon: Icons.local_offer_outlined,
          bg: const Color(0xFFFFF4D6),
          color: const Color(0xFFB8860B),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = _style();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECECEC)),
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
                        item.title,
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1A2B3C),
                        ),
                      ),
                    ),
                    Text(
                      item.time,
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
                  item.body,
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
    );
  }
}

/// Number of demo notifications shown on the home badge.
int get demoNotificationsCount => NotificationsPage._arItems.length;
