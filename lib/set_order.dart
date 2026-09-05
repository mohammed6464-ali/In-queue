// ignore_for_file: unused_local_variable

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/app_navigation.dart';
import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';
import 'package:flutter_application_in_queue_mac/details_order.dart';
import 'package:flutter_application_in_queue_mac/sign_in_register.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:flutter_application_in_queue_mac/repositories/queue_repository.dart';
import 'package:flutter_application_in_queue_mac/repositories/restaurant_repository.dart';
import 'package:flutter_application_in_queue_mac/services/auth_service.dart';
import 'package:url_launcher/url_launcher.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFFCFBF5);
const _textSecondary = Color(0xFF707070);
const _minutesPerCustomer = 5;

class SetOrder extends StatefulWidget {
  final String restaurantId;
  final String restaurantName;
  final bool isQueueOpen;
  final String imageUrl;

  const SetOrder({
    super.key,
    required this.restaurantId,
    required this.restaurantName,
    required this.isQueueOpen,
    required this.imageUrl,
    required int queueLength,
  });

  @override
  State<SetOrder> createState() => _SetOrderState();
}

class _SetOrderState extends State<SetOrder> {
  bool _isJoining = false;
  bool _alreadyJoined = false;
  int _queueGroupCount = 0;
  String? _instagramUrl;
  String _address = '';
  String _mapsUrl = '';

  @override
  void initState() {
    super.initState();
    _getQueueGroupCount();
    _checkIfJoined();
    _loadRestaurantDetails();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _getQueueGroupCount() async {
    try {
      final count =
          await QueueRepository.instance.getMemberCount(widget.restaurantId);
      if (mounted) setState(() => _queueGroupCount = count);
    } catch (_) {}
  }

  Future<void> _checkIfJoined() async {
    final user = AuthService.instance.currentUser;
    if (user == null) return;

    try {
      final joinDoc = await QueueRepository.instance.getMemberDoc(
        widget.restaurantId,
        user.uid,
      );

      if (!mounted) return;
      setState(() => _alreadyJoined = joinDoc.exists);
    } catch (_) {}
  }

  Future<void> _loadRestaurantDetails() async {
    try {
      final doc =
          await RestaurantRepository.instance.getRestaurant(widget.restaurantId);
      if (doc.exists && mounted) {
        final data = doc.data() ?? {};
        setState(() {
          _instagramUrl = (data['instagram'] ?? '').toString();
          _address = (data['address'] ?? '').toString();
          _mapsUrl = (data['mapsUrl'] ?? '').toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _startJoinFlow() async {
    final int? size = await _showPartySizeDialog();
    if (size == null) return;

    final joined = await _joinQueue(partySize: size);
    if (!mounted || !joined) return;
    _showSuccessDialog();
  }

  Future<int?> _showPartySizeDialog() async {
    final lang = context.read<LanguageProvider>().isArabic;
    int partySize = 1;

    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSt) {
            return AlertDialog(
              backgroundColor: _background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                lang ? 'عدد الأشخاص' : 'Party size',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lang
                        ? 'من فضلك حدّد عدد الأشخاص المرافقين لك'
                        : 'Please choose how many people are with you.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontFamily: 'Tajawal'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        onPressed: () {
                          if (partySize > 1) setSt(() => partySize--);
                        },
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text(
                        '$partySize',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Tajawal',
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (partySize < 12) setSt(() => partySize++);
                        },
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Text(
                    lang ? 'الحد الأقصى 12 شخص' : 'Max 12 people',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.black54,
                      fontFamily: 'Tajawal',
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: Text(
                    lang ? 'إلغاء' : 'Cancel',
                    style: const TextStyle(fontFamily: 'Tajawal', color: Colors.red),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => Navigator.pop(ctx, partySize),
                  child: Text(
                    lang ? 'تأكيد' : 'Confirm',
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool> _joinQueue({required int partySize}) async {
    final user = AuthService.instance.currentUser;
    if (user == null) return false;

    setState(() => _isJoining = true);

    try {
      final memberRef = FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .collection('members')
          .doc(user.uid);

      final existsSnap = await memberRef.get();
      if (existsSnap.exists) {
        if (!mounted) return false;
        setState(() => _alreadyJoined = true);
        return true;
      }

      final position = _queueGroupCount + 1;
      final expectedMinutes = _expectedWaitMinutes(position - 1);
      final expectedAt = DateTime.now().add(Duration(minutes: expectedMinutes));

      await memberRef.set({
        'userId': user.uid,
        'partySize': partySize,
        'status': 'waiting',
        'joinedAt': FieldValue.serverTimestamp(),
        'expectedReadyAt': Timestamp.fromDate(expectedAt),
      });

      if (mounted) {
        setState(() {
          _alreadyJoined = true;
          _queueGroupCount += 1;
        });
      }
      return true;
    } on FirebaseException {
      if (mounted) {
        final lang = context.read<LanguageProvider>().isArabic;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang
                  ? 'تعذّر الانضمام للطابور. حاول مرة أخرى.'
                  : 'Could not join the queue. Please try again.',
              style: const TextStyle(fontFamily: 'Tajawal'),
            ),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  int _expectedWaitMinutes(int peopleAhead) {
    if (peopleAhead <= 0) return 0;
    return peopleAhead * _minutesPerCustomer;
  }

  ({int position, int ahead}) _queueStatsFromDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final user = AuthService.instance.currentUser;
    if (user == null) {
      final previewPosition = _queueGroupCount + 1;
      return (position: previewPosition, ahead: _queueGroupCount);
    }

    final index = docs.indexWhere((d) => d.id == user.uid);
    if (index == -1) {
      final previewPosition = docs.length + 1;
      return (position: previewPosition, ahead: docs.length);
    }

    final position = index + 1;
    return (position: position, ahead: position - 1);
  }

  void _showSuccessDialog() {
    final lang = context.read<LanguageProvider>().isArabic;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_circle, color: Colors.green, size: 80),
              const SizedBox(height: 16),
              Text(
                lang
                    ? 'تم الانضمام للطابور بنجاح 🎉'
                    : 'Successfully joined the queue 🎉',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  final user = AuthService.instance.currentUser;
                  Navigator.pop(context); // close dialog
                  if (user == null || !mounted) return;

                  final navigator = appNavigatorKey.currentState;
                  if (navigator != null) {
                    navigator.pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) =>
                            const MainNavigationPage(initialIndex: 0),
                      ),
                      (route) => false,
                    );
                    navigator.push(
                      MaterialPageRoute(
                        builder: (_) => OrderDetailsPage(
                          restaurantId: widget.restaurantId,
                          memberId: user.uid,
                        ),
                      ),
                    );
                    return;
                  }

                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(
                      builder: (_) =>
                          const MainNavigationPage(initialIndex: 0),
                    ),
                    (route) => false,
                  );
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => OrderDetailsPage(
                        restaurantId: widget.restaurantId,
                        memberId: user.uid,
                      ),
                    ),
                  );
                },
                child: Text(lang ? 'موافق' : 'OK'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openInstagram() async {
    if (_instagramUrl == null || _instagramUrl!.isEmpty) return;
    final uri = Uri.parse(_instagramUrl!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openMaps() async {
    if (_mapsUrl.isEmpty) return;
    final uri = Uri.parse(_mapsUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _promptLoginAndJoin() async {
    final lang = context.read<LanguageProvider>().isArabic;
    final shouldLogin = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          title: Text(lang ? 'تنبيه' : 'Alert'),
          content: Text(
            lang
                ? 'من فضلك قم بتسجيل الدخول أولاً للانضمام للطابور.'
                : 'Please log in first to join the queue.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                lang ? 'إلغاء' : 'Cancel',
                style: const TextStyle(color: Colors.red),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(lang ? 'تسجيل الدخول' : 'Sign in'),
            ),
          ],
        );
      },
    );

    if (shouldLogin != true || !mounted) return;

    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const SignInPage(returnToPrevious: true),
      ),
    );

    if (loggedIn == true && mounted) {
      await _startJoinFlow();
    }
  }

  void _showLoginDialog() {
    _promptLoginAndJoin();
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>().isArabic;

    return Directionality(
      textDirection: lang ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: QueueRepository.instance.watchMembers(widget.restaurantId),
          builder: (context, membersSnap) {
            final docs = membersSnap.data?.docs ?? [];
            final stats = _queueStatsFromDocs(docs);
            final expectedWaitMinutes = _expectedWaitMinutes(stats.ahead);

            return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          SizedBox(
                            height: 220,
                            width: double.infinity,
                            child: widget.imageUrl.isEmpty
                                ? Container(color: Colors.grey.shade300)
                                : Image.network(
                                    widget.imageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Container(
                                      color: Colors.grey.shade300,
                                      child: const Icon(Icons.image_not_supported),
                                    ),
                                  ),
                          ),
                          Positioned(
                            top: MediaQuery.of(context).padding.top + 8,
                            right: 16,
                            child: _CircleIconButton(
                              icon: Icons.arrow_back_ios_new,
                              onTap: () {
                                Navigator.pushAndRemoveUntil(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        MainNavigationPage(initialIndex: 0),
                                  ),
                                  (route) => false,
                                );
                              },
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: -56,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.08),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(14),
                                        child: widget.imageUrl.isEmpty
                                            ? Container(
                                                width: 72,
                                                height: 72,
                                                color: _primary,
                                                child: const Icon(
                                                  Icons.restaurant,
                                                  color: Colors.white,
                                                  size: 32,
                                                ),
                                              )
                                            : Image.network(
                                                widget.imageUrl,
                                                width: 72,
                                                height: 72,
                                                fit: BoxFit.cover,
                                              ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              widget.restaurantName,
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                fontFamily: 'Tajawal',
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            if (_address.isNotEmpty) ...[
                                              const SizedBox(height: 6),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Flexible(
                                                    child: Text(
                                                      _address,
                                                      textAlign: TextAlign.right,
                                                      style: const TextStyle(
                                                        fontFamily: 'Tajawal',
                                                        fontSize: 12,
                                                        color: _textSecondary,
                                                      ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 4),
                                                  const Icon(
                                                    Icons.location_on_outlined,
                                                    size: 16,
                                                    color: _textSecondary,
                                                  ),
                                                ],
                                              ),
                                            ],
                                            const SizedBox(height: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 5,
                                              ),
                                              decoration: BoxDecoration(
                                                color: widget.isQueueOpen
                                                    ? const Color(0xFFE8F5E9)
                                                    : Colors.red.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.circle,
                                                    size: 8,
                                                    color: widget.isQueueOpen
                                                        ? Colors.green
                                                        : Colors.red,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    widget.isQueueOpen
                                                        ? (lang
                                                            ? 'مفتوح الآن'
                                                            : 'Open now')
                                                        : (lang
                                                            ? 'مغلق الآن'
                                                            : 'Closed now'),
                                                    style: TextStyle(
                                                      fontFamily: 'Tajawal',
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: widget.isQueueOpen
                                                          ? Colors
                                                              .green.shade800
                                                          : Colors.red.shade800,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SliverToBoxAdapter(child: const SizedBox(height: 72)),
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: IntrinsicHeight(
                            child: Row(
                              children: [
                                _StatColumn(
                                  title: lang
                                      ? 'أمامك في الطابور'
                                      : 'Ahead of you',
                                  value: '${stats.ahead}',
                                  subtitle: null,
                                  trailingIcon: Icons.people_outline,
                                ),
                                _verticalDivider(),
                                _StatColumn(
                                  title: lang
                                      ? 'رقمك في الطابور'
                                      : 'Your queue number',
                                  value: '${stats.position}',
                                  subtitle: null,
                                ),
                                _verticalDivider(),
                                _StatColumn(
                                  title: lang
                                      ? 'الوقت المتوقع للانتظار'
                                      : 'Expected wait time',
                                  value: '$expectedWaitMinutes',
                                  subtitle: lang ? 'دقيقة' : 'min',
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                        child: Column(
                          children: [
                            if (_alreadyJoined)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  lang
                                      ? 'لقد انضممت بالفعل إلى هذا المطعم'
                                      : 'You have already joined this restaurant',
                                  style: const TextStyle(
                                    fontFamily: 'Tajawal',
                                    color: Colors.red,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _alreadyJoined ||
                                        !widget.isQueueOpen ||
                                        _isJoining
                                    ? null
                                    : () {
                                        final user =
                                            AuthService.instance.currentUser;
                                        if (user == null) {
                                          _showLoginDialog();
                                        } else {
                                          _startJoinFlow();
                                        }
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _primary,
                                  disabledBackgroundColor: Colors.grey.shade400,
                                  foregroundColor: Colors.white,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                                child: _isJoining
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : Text(
                                        _alreadyJoined
                                            ? (lang
                                                ? 'أنت في الطابور'
                                                : 'Already in queue')
                                            : (lang
                                                ? 'انضم إلى الطابور'
                                                : 'Join the queue'),
                                        style: const TextStyle(
                                          fontFamily: 'Tajawal',
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              lang
                                  ? 'سيتم إشعارك عند اقتراب دورك'
                                  : 'You will be notified when your turn is near',
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 12,
                                color: _textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: _primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.eco_outlined,
                                    color: _primary,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  lang ? 'تفاصيل المطعم' : 'Restaurant details',
                                  style: const TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              lang
                                  ? 'انضم إلى الطابور وتابع دورك بسهولة من التطبيق.'
                                  : 'Join the queue and track your turn easily from the app.',
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 13,
                                color: _textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Row(
                          children: [
                            if (_instagramUrl != null &&
                                _instagramUrl!.isNotEmpty)
                              Expanded(
                                child: _ActionCard(
                                  icon: const FaIcon(
                                    FontAwesomeIcons.instagram,
                                    color: Colors.purple,
                                    size: 22,
                                  ),
                                  label: lang ? 'إنستغرام' : 'Instagram',
                                  value: _instagramUrl!,
                                  onTap: _openInstagram,
                                ),
                              ),
                            if (_instagramUrl != null &&
                                _instagramUrl!.isNotEmpty &&
                                _mapsUrl.isNotEmpty)
                              const SizedBox(width: 10),
                            if (_mapsUrl.isNotEmpty)
                              Expanded(
                                child: _ActionCard(
                                  icon: const Icon(
                                    Icons.location_on_outlined,
                                    color: _primary,
                                    size: 22,
                                  ),
                                  label: lang ? 'الموقع' : 'Location',
                                  value: lang ? 'الاتجاهات' : 'Directions',
                                  onTap: _openMaps,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: _ImportantInfoBox(lang: lang),
                      ),
                    ),
                  ],
                );
          },
        ),
      ),
    );
  }
}

Widget _verticalDivider() {
  return VerticalDivider(
    width: 1,
    thickness: 1,
    color: Colors.grey.shade200,
  );
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 18, color: _primary),
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String title;
  final String value;
  final String? subtitle;
  final IconData? trailingIcon;

  const _StatColumn({
    required this.title,
    required this.value,
    this.subtitle,
    this.trailingIcon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Tajawal',
                fontSize: 11,
                color: _textSecondary,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _primary,
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 4),
                  Icon(trailingIcon, size: 18, color: _primary),
                ],
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle!,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 11,
                  color: _textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportantInfoBox extends StatelessWidget {
  final bool lang;

  const _ImportantInfoBox({required this.lang});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8EDE9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5EE),
              borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.info_outline_rounded,
                    color: _primary,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  lang ? 'معلومات مهمة' : 'Important information',
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: _primary,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              children: [
                _InfoPoint(
                  icon: Icons.near_me_outlined,
                  text: lang
                      ? 'يرجى التواجد بالقرب من المطعم عند انضمامك للطابور.'
                      : 'Please stay near the restaurant when you join the queue.',
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(
                    height: 1,
                    color: Colors.grey.shade200,
                  ),
                ),
                _InfoPoint(
                  icon: Icons.schedule_outlined,
                  text: lang
                      ? 'عند استلام إشعار طاولتك جاهزة، سيتم حجز الطاولة لمدة 10 دقائق فقط. في حال عدم الحضور، سيتم منح دورك للعميل التالي.'
                      : 'When you receive a notification that your table is ready, the table will be held for 10 minutes only. If you do not arrive, your turn will be given to the next customer.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPoint extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoPoint({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.only(top: 1),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F4F2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: _primary),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 13,
              color: Color(0xFF4A4A4A),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final Widget icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            children: [
              icon,
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 10,
                  color: _textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
