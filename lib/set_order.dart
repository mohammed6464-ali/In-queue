// ignore_for_file: unused_local_variable

import 'dart:async'; // 👈 للتايمر
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';
import 'package:flutter_application_in_queue_mac/sign_in_register.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:url_launcher/url_launcher.dart'; // 👈 لفتح الرابط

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

  Timer? _ticker;
  Duration _remaining = Duration.zero;
  bool _hasPersonalETA = false;

  @override
  void initState() {
    super.initState();
    _getQueueGroupCount();
    _checkIfJoined();
    _loadInstagramUrl();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _getQueueGroupCount() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .collection('members')
          .get();

      if (mounted) {
        setState(() {
          _queueGroupCount = snapshot.docs.length;
        });
      }
    } catch (_) {}
  }

  Future<void> _checkIfJoined() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final joinDoc = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .collection('members')
          .doc(user.uid)
          .get();

      if (!mounted) return;
      _alreadyJoined = joinDoc.exists;
      setState(() {});

      if (joinDoc.exists) {
        final data = joinDoc.data();
        if (data != null && data['expectedReadyAt'] is Timestamp) {
          final ts = (data['expectedReadyAt'] as Timestamp).toDate();
          _startCountdownFrom(ts);
        }
      }
    } catch (_) {}
  }

  void _startCountdownFrom(DateTime expectedReadyAt) {
    _ticker?.cancel();
    _hasPersonalETA = true;

    void tick() {
      final now = DateTime.now();
      final diff = expectedReadyAt.difference(now);
      if (diff.isNegative) {
        _remaining = Duration.zero;
        _ticker?.cancel();
      } else {
        _remaining = diff;
      }
      if (mounted) setState(() {});
    }

    tick();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  Future<void> _loadInstagramUrl() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .get();
      if (doc.exists) {
        final data = doc.data() ?? {};
        setState(() {
          _instagramUrl = data['instagram'] ?? '';
        });
      }
    } catch (_) {}
  }

  Future<void> _startJoinFlow() async {
    final int? size = await _showPartySizeDialog();
    if (size == null) return;
    await _joinQueue(partySize: size);
    if (!mounted) return;
    _showSuccessDialog();
  }

  Future<int?> _showPartySizeDialog() async {
    final lang = context.read<LanguageProvider>().isArabic;
    int partySize = 1;
    final primary = Color(0xFF0E3B2E);

    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSt) {
            return AlertDialog(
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
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        child: Text(
                          '$partySize',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Tajawal',
                          ),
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
                  const SizedBox(height: 8),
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
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      color: Colors.red,
                    ),
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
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

  Future<void> _joinQueue({required int partySize}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isJoining = true);

    try {
      final memberRef = FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .collection('members')
          .doc(user.uid);

      final existsSnap = await memberRef.get();
      if (existsSnap.exists) {
        if (!mounted) return;
        setState(() => _alreadyJoined = true);

        final old = existsSnap.data();
        if (old != null && old['expectedReadyAt'] is Timestamp) {
          final ts = (old['expectedReadyAt'] as Timestamp).toDate();
          _startCountdownFrom(ts);
        }
        return;
      }

      final settings = await _getWaitSettings();
      final base = settings['base']!;
      final inc = settings['inc']!;
      final position = _queueGroupCount + 1;
      final expectedMinutes = _calcExpectedWait(position, base, inc);
      final expectedAt = DateTime.now().add(Duration(minutes: expectedMinutes));

      await memberRef.set({
        'userId': user.uid,
        'partySize': partySize,
        'status': 'waiting',
        'joinedAt': FieldValue.serverTimestamp(),
        'expectedReadyAt': Timestamp.fromDate(
          expectedAt,
        ), // 👈 نخزن وقت النهاية
      });

      if (mounted) {
        setState(() {
          _alreadyJoined = true;
          _queueGroupCount += 1;
        });
      }

      _startCountdownFrom(expectedAt);
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  Future<Map<String, int>> _getWaitSettings() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('restaurants')
          .doc(widget.restaurantId)
          .get();

      final data = doc.data() ?? {};
      final base = (data['baseWaitMinutes'] ?? 2) as int;
      final inc = (data['incrementWaitMinutes'] ?? 3) as int;
      return {'base': base, 'inc': inc};
    } catch (_) {
      return {'base': 2, 'inc': 3};
    }
  }

  int _calcExpectedWait(int positionInQueue, int base, int inc) {
    if (positionInQueue <= 0) return 0;
    return base + (positionInQueue - 1) * inc;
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
                    ? "تم الانضمام للطابور بنجاح 🎉"
                    : "Successfully joined the queue 🎉",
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
                  backgroundColor: Color(0xFF0E3B2E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (_) => MainNavigationPage(initialIndex: 0),
                    ),
                    (route) => false,
                  );
                },
                child: Text(lang ? "موافق" : "OK"),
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

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>().isArabic;
    const primary = Color(0xFF0E3B2E);

    String _formatPersonalRemaining() {
      final mins = _remaining.isNegative
          ? 0
          : (_remaining.inSeconds + 59) ~/ 60;
      return mins.toString();
    }

    return Directionality(
      textDirection: lang ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 251, 250, 249),
        appBar: AppBar(
          backgroundColor: const Color.fromARGB(255, 251, 250, 249),
          elevation: 0,
          centerTitle: true,
          title: Text(
            lang ? 'تسجيل في قائمة الانتظار' : 'Join the Queue',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.bold,
              color: primary,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, color: primary),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(
                  builder: (_) => MainNavigationPage(initialIndex: 0),
                ),
                (route) => false,
              );
            },
          ),
        ),
        body: FutureBuilder<Map<String, int>>(
          future: _getWaitSettings(),
          builder: (context, settingsSnap) {
            if (!settingsSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final base = settingsSnap.data!['base']!;
            final inc = settingsSnap.data!['inc']!;
            final expectedWaitGeneral = _calcExpectedWait(
              _queueGroupCount,
              base,
              inc,
            );

            return SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Card(
                      elevation: 0,
                      color: Colors.white.withOpacity(0.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Container(
                        height: 190,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          image: widget.imageUrl.isEmpty
                              ? null
                              : DecorationImage(
                                  image: NetworkImage(widget.imageUrl),
                                  fit: BoxFit.cover,
                                ),
                        ),
                        alignment: Alignment.center,
                        child: widget.imageUrl.isEmpty
                            ? Text(
                                lang ? 'لا توجد صورة' : 'No image available',
                                style: const TextStyle(fontFamily: 'Tajawal'),
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      widget.restaurantName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2F2F2F),
                      ),
                    ),
                    const SizedBox(height: 10),
                    RichText(
                      textAlign: TextAlign.center,
                      text: TextSpan(
                        style: const TextStyle(
                          fontFamily: 'Tajawal',
                          fontSize: 16,
                        ),
                        children: [
                          TextSpan(
                            text: widget.isQueueOpen
                                ? (lang
                                      ? 'الطابور مفتوح الآن'
                                      : 'Queue is open now')
                                : (lang ? 'الطابور مغلق' : 'Queue is closed'),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: widget.isQueueOpen
                                  ? Colors.green
                                  : Colors.red,
                            ),
                          ),
                          TextSpan(
                            text: lang
                                ? '  |  عدد الأشخاص في الطابور '
                                : '  |  Pepole in queue: ',
                            style: const TextStyle(color: Colors.black87),
                          ),
                          TextSpan(
                            text: '$_queueGroupCount',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (_alreadyJoined)
                      Text(
                        lang
                            ? 'لقد انضممت بالفعل إلى هذا المطعم'
                            : 'You have already joined this restaurant',
                        style: const TextStyle(
                          fontSize: 16,
                          fontFamily: 'Tajawal',
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    else
                      SizedBox(
                        width: 250,
                        child: ElevatedButton(
                          onPressed: widget.isQueueOpen && !_isJoining
                              ? () {
                                  final user =
                                      FirebaseAuth.instance.currentUser;
                                  if (user == null) {
                                    // مش عامل login → يظهر Dialog
                                    showDialog(
                                      context: context,
                                      builder: (ctx) {
                                        final lang = context
                                            .read<LanguageProvider>()
                                            .isArabic;
                                        return AlertDialog(
                                          backgroundColor: Colors.white,
                                          title: Text(lang ? "تنبيه" : "Alert"),
                                          content: Text(
                                            lang
                                                ? "من فضلك قم بتسجيل الدخول أولاً للانضمام للطابور."
                                                : "Please log in first to join the queue.",
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(ctx),
                                              child: Text(
                                                lang ? "إلغاء" : "Cancel",
                                                style: TextStyle(
                                                  color: Colors.red,
                                                ),
                                              ),
                                            ),
                                            ElevatedButton(
                                            style: ElevatedButton.styleFrom(
  backgroundColor:Color(0xFF0E3B2E) ,// 👈 لون الخلفية
  foregroundColor: Colors.white, // 👈 لون النص والأيقونات
),

                                              onPressed: () {
                                                Navigator.pop(
                                                  ctx,
                                                ); // يقفل الـDialog
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        const SignInPage(), // ✨ غيرها بصفحة تسجيل الدخول عندك
                                                  ),
                                                );
                                              },

                                              child: Text(
                                                lang
                                                    ? "تسجيل الدخول"
                                                    : "Sign in",
                                                style: TextStyle(
                                                  color: Color.fromARGB(255, 255, 255, 255),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    );
                                  } else {
                                    // عامل login → يكمل عادي
                                    _startJoinFlow();
                                  }
                                }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFF0E3B2E),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: const StadiumBorder(),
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
                                  lang ? 'انضم إلى الطابور' : 'Join the queue',
                                  style: const TextStyle(
                                    fontFamily: 'Tajawal',
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    const SizedBox(height: 18),
                    Column(
                      children: [
                        Text(
                          lang
                              ? 'وقت الانتظار المتوقع'
                              : 'Expected waiting time',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _hasPersonalETA
                              ? _formatPersonalRemaining()
                              : '$expectedWaitGeneral',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 16,
                            color: Colors.green,
                          ),
                        ),
                        const SizedBox(height: 10),
                         Text(
                         lang ? '  دقائق' : ' Minutes',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Tajawal',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    Column(
                      children: [
                        Text(
                          lang ? 'تفاصيل عن المطعم' : 'Restaurant Details',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_instagramUrl != null && _instagramUrl!.isNotEmpty)
                          IconButton(
                            icon: const Icon(
                              FontAwesomeIcons.instagram,
                              color: Colors.purple,
                              size: 40,
                            ),
                            onPressed: _openInstagram,
                            tooltip: 'Instagram',
                          )
                        else
                          Text(
                            lang
                                ? "لا يوجد حساب إنستجرام"
                                : "No Instagram account",
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 14,
                              color: Colors.grey,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
