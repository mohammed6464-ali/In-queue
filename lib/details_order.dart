// ignore_for_file: unused_local_variable, unnecessary_cast, unused_element_parameter

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_in_queue_mac/app_navigation.dart';
import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:url_launcher/url_launcher.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFF4F4F2);
const _textSecondary = Color(0xFF8A8A8A);
const _successBg = Color(0xFFE8F5EE);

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
  bool _readyDialogShown = false;
  bool _leaving = false;
  bool _navigatedAway = false;

  void _goHome() {
    if (_navigatedAway) return;
    _navigatedAway = true;

    final navigator = appNavigatorKey.currentState;
    if (navigator != null) {
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const MainNavigationPage(initialIndex: 0),
        ),
        (route) => false,
      );
      return;
    }

    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const MainNavigationPage(initialIndex: 0),
      ),
      (route) => false,
    );
  }

  String _fmtJoinTime(Timestamp? ts) {
    if (ts == null) return '';
    final dt = ts.toDate();
    final mo = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$mo/$dd  $hh:$mm';
  }

  Future<void> _leaveQueue() async {
    if (_leaving) return;
    _leaving = true;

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

      await memberRef.update({'leftBy': 'user'}).catchError((_) {});
      await memberRef.delete().catchError((_) {});
      if (userIdFromMember != null && userIdFromMember.isNotEmpty) {
        final userJoinedRef = FirebaseFirestore.instance
            .collection('users')
            .doc(userIdFromMember)
            .collection('joinedRestaurants')
            .doc(widget.restaurantId);
        await userJoinedRef.delete().catchError((_) {});
      }
    } catch (_) {
      // Still navigate home so the user is not stuck on a blank page.
    } finally {
      _goHome();
    }
  }

  void _confirmLeaveQueue(bool isArabic) {
    showDialog(
      context: context,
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
              await _leaveQueue();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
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
                fontFamily: 'Tajawal',
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(
                  isArabic ? 'حسناً' : 'OK',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    color: Colors.white,
                  ),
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

  int _totalWaitSeconds(
    Timestamp? joinedAt,
    Timestamp? expectedReadyAt,
    int initialSeconds,
  ) {
    if (joinedAt != null && expectedReadyAt != null) {
      final total =
          expectedReadyAt.toDate().difference(joinedAt.toDate()).inSeconds;
      if (total > 0) return total;
    }
    return initialSeconds > 0 ? initialSeconds : 1;
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isArabic = langProvider.isArabic;

    final restaurantRef = FirebaseFirestore.instance
        .collection('restaurants')
        .doc(widget.restaurantId);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: StreamBuilder<DocumentSnapshot>(
          stream: restaurantRef.snapshots(),
          builder: (context, restSnap) {
            if (restSnap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: _primary),
              );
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
            final address = restData['address'] ?? '';
            final mapsUrl = restData['mapsUrl'] ?? '';

            return StreamBuilder<QuerySnapshot>(
              stream: restaurantRef
                  .collection('members')
                  .orderBy('joinedAt', descending: false)
                  .snapshots(),
              builder: (context, membersSnap) {
                if (membersSnap.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: _primary),
                  );
                }
                if (!membersSnap.hasData || membersSnap.data!.docs.isEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!_leaving && !_navigatedAway) _goHome();
                  });
                  return const SizedBox.shrink();
                }

                final membersDocs = membersSnap.data!.docs;
                final index =
                    membersDocs.indexWhere((doc) => doc.id == widget.memberId);

                if (index == -1) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!_leaving && !_navigatedAway) _goHome();
                  });
                  return const SizedBox.shrink();
                }

                final position = index + 1;
                final beforeYou = position - 1;

                final memberData =
                    membersDocs[index].data() as Map<String, dynamic>;
                final joinTime =
                    _fmtJoinTime(memberData['joinedAt'] as Timestamp?);
                final joinedAt = memberData['joinedAt'] as Timestamp?;
                final ts = memberData['expectedReadyAt'] as Timestamp?;

                int initialSeconds = 0;
                if (ts != null) {
                  final endTime = ts.toDate();
                  initialSeconds =
                      endTime.difference(DateTime.now()).inSeconds;
                  if (initialSeconds < 0) initialSeconds = 0;
                }

                final totalWaitSeconds =
                    _totalWaitSeconds(joinedAt, ts, initialSeconds);

                return SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: () {
                                if (Navigator.canPop(context)) {
                                  Navigator.pop(context);
                                } else {
                                  _goHome();
                                }
                              },
                              icon: Icon(
                                isArabic
                                    ? Icons.arrow_forward_ios_rounded
                                    : Icons.arrow_back_ios_new_rounded,
                                color: _primary,
                                size: 20,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                isArabic ? 'تفاصيل الطلب' : 'Order Details',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: _primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 48),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _SuccessBanner(isArabic: isArabic),
                        const SizedBox(height: 16),
                        _QueueStatusCard(
                          key: ValueKey(
                            '${widget.memberId}_${ts?.millisecondsSinceEpoch ?? 0}',
                          ),
                          isArabic: isArabic,
                          position: position,
                          beforeYou: beforeYou,
                          initialSeconds: initialSeconds,
                          totalWaitSeconds: totalWaitSeconds,
                          onCountdownZero: () {
                            if (_readyDialogShown || !mounted) return;
                            _readyDialogShown = true;
                            _showReadyDialog(context, isArabic);
                          },
                        ),
                        const SizedBox(height: 20),
                        if (joinTime.isNotEmpty) ...[
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: Text(
                              isArabic
                                  ? 'وقت الانضمام: $joinTime'
                                  : 'Join time: $joinTime',
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 13,
                                color: _textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        _LocationSection(
                          isArabic: isArabic,
                          restaurantName: restaurantName,
                          address: address,
                          mapsUrl: mapsUrl,
                          onOpenMaps: mapsUrl.isNotEmpty
                              ? () => _openMaps(mapsUrl)
                              : null,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _leaving
                                ? null
                                : () => _confirmLeaveQueue(isArabic),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primary,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Text(
                              isArabic ? 'الخروج من الطابور' : 'Leave Queue',
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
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

class _SuccessBanner extends StatelessWidget {
  final bool isArabic;

  const _SuccessBanner({required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: _successBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB8DFC8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              isArabic
                  ? 'تم الانضمام للطابور بنجاح'
                  : 'Successfully joined the queue',
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _primary,
              ),
            ),
          ),
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: _primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              color: Colors.white,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueStatusCard extends StatefulWidget {
  final bool isArabic;
  final int position;
  final int beforeYou;
  final int initialSeconds;
  final int totalWaitSeconds;
  final VoidCallback onCountdownZero;

  const _QueueStatusCard({
    super.key,
    required this.isArabic,
    required this.position,
    required this.beforeYou,
    required this.initialSeconds,
    required this.totalWaitSeconds,
    required this.onCountdownZero,
  });

  @override
  State<_QueueStatusCard> createState() => _QueueStatusCardState();
}

class _QueueStatusCardState extends State<_QueueStatusCard> {
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.initialSeconds;
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _QueueStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSeconds != widget.initialSeconds) {
      _remainingSeconds = widget.initialSeconds;
      _startTimer();
    }
    if (oldWidget.position != widget.position ||
        oldWidget.beforeYou != widget.beforeYou) {
      setState(() {});
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (_remainingSeconds <= 0) {
      widget.onCountdownZero();
      return;
    }

    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        }
        if (_remainingSeconds == 0) {
          _timer?.cancel();
          widget.onCountdownZero();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mm = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final ss = (_remainingSeconds % 60).toString().padLeft(2, '0');
    final progress = widget.totalWaitSeconds > 0
        ? (1 - (_remainingSeconds / widget.totalWaitSeconds)).clamp(0.0, 1.0)
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            widget.isArabic ? 'رقمك هو' : 'Your number is',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 14,
              color: _textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '#${widget.position}',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 52,
              fontWeight: FontWeight.bold,
              color: _primary,
              height: 1,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _InfoTile(
                  icon: Icons.people_outline,
                  label: widget.isArabic
                      ? 'الأشخاص أمامك'
                      : 'People ahead',
                  value: widget.isArabic
                      ? '${widget.beforeYou} أشخاص'
                      : '${widget.beforeYou} people',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _InfoTile(
                  icon: Icons.schedule_outlined,
                  label:
                      widget.isArabic ? 'الوقت المقدر' : 'Estimated time',
                  value: '$mm:$ss',
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.isArabic ? 'دورك يقترب' : 'Your turn is near',
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: _textSecondary,
                ),
              ),
              Text(
                widget.isArabic ? 'البداية' : 'Start',
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 10,
              child: Stack(
                children: [
                  Container(color: const Color(0xFFE8EBF5)),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FractionallySizedBox(
                      widthFactor: progress,
                      child: Container(color: _primary),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _QueueStatLine(
            isArabic: widget.isArabic,
            label: widget.isArabic
                ? 'قبلك في الطابور: '
                : 'Before you in queue: ',
            value: '${widget.beforeYou}',
          ),
          const SizedBox(height: 6),
          _QueueStatLine(
            isArabic: widget.isArabic,
            label: widget.isArabic
                ? 'رقمك في الطابور: '
                : 'Your position: ',
            value: '${widget.position}',
          ),
          const SizedBox(height: 6),
          _QueueStatLine(
            isArabic: widget.isArabic,
            label: widget.isArabic
                ? 'مدة الانتظار المتوقعة: '
                : 'Estimated wait time: ',
            value: '$mm:$ss',
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7F8FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECECEC)),
      ),
      child: Column(
        children: [
          Icon(icon, color: _primary, size: 22),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 12,
              color: _textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A2B3C),
            ),
          ),
        ],
      ),
    );
  }
}

class _QueueStatLine extends StatelessWidget {
  final bool isArabic;
  final String label;
  final String value;

  const _QueueStatLine({
    required this.isArabic,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return RichText(
      textAlign: TextAlign.center,
      text: TextSpan(
        style: const TextStyle(
          fontFamily: 'Tajawal',
          fontSize: 14,
        ),
        children: [
          TextSpan(
            text: label,
            style: const TextStyle(color: Color(0xFF1A2B3C)),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(
              color: Colors.green,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationSection extends StatelessWidget {
  final bool isArabic;
  final String restaurantName;
  final String address;
  final String mapsUrl;
  final VoidCallback? onOpenMaps;

  const _LocationSection({
    required this.isArabic,
    required this.restaurantName,
    required this.address,
    required this.mapsUrl,
    required this.onOpenMaps,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isArabic ? 'الموقع الحالي' : 'Current Location',
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A2B3C),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/img/location_map_hero.png',
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                    Center(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: _primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    if (onOpenMaps != null)
                      GestureDetector(
                        onTap: onOpenMaps,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F1FF),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.near_me_outlined,
                            color: Color(0xFF3B82C4),
                            size: 20,
                          ),
                        ),
                      ),
                    if (onOpenMaps != null) const SizedBox(width: 12),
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
                          if (address.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              address,
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 13,
                                color: _textSecondary,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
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
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);
  late final Animation<double> _scale = Tween(begin: 0.9, end: 1.1).animate(
    CurvedAnimation(parent: _c, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Icon(widget.icon, size: widget.size, color: _primary),
    );
  }
}
