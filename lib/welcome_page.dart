// welcome_page.dart
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';

// لو عندك صفحات جاهزة للتنقل لها فعّل الاستيرادين دول وبدّل الأسماء إن لزم
// import 'package:flutter_application_in_queue_mac/sign_in_register.dart';
import 'package:flutter_application_in_queue_mac/dashboard_actvation.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  //flutter pub run flutter_launcher_icons:main لتغير صوره الايقونه
  // const Color(0xFF044829)
  //Color(0xFF0E3B2E)
  // ألوان وهوية بسيطة قابلة للتعديل
  static const Color kBg = Color(0xFF0E3B2E); // أخضر داكن
  static const Color kText = Colors.white;
  static const double kMaxTextWidth = 340;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Stack(
          children: [
            // المحتوى الأوسط
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: kMaxTextWidth),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // اللوجو — استبدل المسار بصورتك
                    // ضع صورتك مثلاً assets/in_queue_logo.png
                    Image.asset(
                      'assets/img/in_queue_logo_white.png',
                      height: 72,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(height: 4),

                    // اسم التطبيق (إنجليزي + عربي)
                    //
                    //const SizedBox(height: 4),
                    Text(
                      'في قائمة الانتظار',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: kText.withOpacity(.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // عنوان ترحيبي
                    Text(
                      'Welcome to\nIn Queue',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displaySmall?.copyWith(
                        color: kText,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // نص الوصف
                    Text(
                      "Say goodbye to long waits and uncertainty\nWith In Queue, you’re always next in line — virtually "
                      "Track, manage, and join queues with just a tap",
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: kText.withOpacity(.9),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // زر "ابدأ"
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: kBg,
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 20,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: 0,
                        ),
                        onPressed: () {
                          // TODO: بدّل الوجهة حسب رغبتك (صفحة تسجيل/الواجهة الرئيسية)
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const MainNavigationPage(initialIndex: 0),
                            ),
                          );
                          Navigator.maybePop(context);
                        },
                        child: const Text(
                          'Start',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // أيقونة الأدمن/المطعم أسفل-يسار
            Positioned(
              left: 12,
              bottom: 12,
              child: IconButton(
                tooltip: 'لوحة الأدمن / المطعم',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(.12),
                ),
                onPressed: () {
                  // افتح صفحة تفعيل/لوحة الأدمن
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const DashActivationPage(),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.admin_panel_settings,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
