import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/contect_us.dart';
import 'package:flutter_application_in_queue_mac/services/auth_service.dart';
import 'package:flutter_application_in_queue_mac/services/notification_service.dart';
import 'package:flutter_application_in_queue_mac/repositories/user_repository.dart';
import 'package:flutter_application_in_queue_mac/edit_profile.dart';
import 'package:flutter_application_in_queue_mac/faq.dart';
import 'package:flutter_application_in_queue_mac/forget_password.dart';
import 'package:flutter_application_in_queue_mac/privacy.dart';
import 'package:flutter_application_in_queue_mac/terms.dart';
import 'package:provider/provider.dart';
import 'sign_in_register.dart';
import 'language_provider.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFF4F4F2);
const _textSecondary = Color(0xFF8A8A8A);

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.currentUser;
    final langProvider = Provider.of<LanguageProvider>(context);
    final isArabic = langProvider.isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              _ProfileHeader(
                isArabic: isArabic,
                user: user,
              ),
              const SizedBox(height: 8),
              _SectionHeader(
                title: isArabic ? 'الحساب' : 'Account',
              ),
              _SettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.person_outline,
                    title: isArabic ? 'الملف الشخصي' : 'Profile',
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfilePage(),
                        ),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.shield_outlined,
                    title: isArabic ? 'كلمة المرور والأمان' : 'Password & Security',
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ForgotPasswordPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SectionHeader(
                title: isArabic ? 'التفضيلات' : 'Preferences',
              ),
              _SettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.language,
                    title: isArabic ? 'اللغة' : 'Language',
                    isArabic: isArabic,
                    trailingText: isArabic ? 'العربية' : 'English',
                    onTap: () {
                      context.read<LanguageProvider>().toggleLanguage();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _SectionHeader(
                title: isArabic ? 'الدعم والقانونية' : 'Support & Legal',
              ),
              _SettingsCard(
                children: [
                  _SettingsTile(
                    icon: Icons.help_outline,
                    title: isArabic ? 'المساعدة والدعم' : 'Help & Support',
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ContactUsPage(),
                        ),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.chat_bubble_outline,
                    title: isArabic ? 'الأسئلة الشائعة' : 'FAQ',
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const FAQPage()),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.description_outlined,
                    title: isArabic ? 'الشروط والأحكام' : 'Terms & Conditions',
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TermsPage(),
                        ),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.privacy_tip_outlined,
                    title: isArabic ? 'سياسة الخصوصية' : 'Privacy Policy',
                    isArabic: isArabic,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PrivacyPolicyPage(),
                        ),
                      );
                    },
                    showDivider: false,
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Center(
                child: TextButton(
                  onPressed: () async {
                    if (user == null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SignInPage()),
                      );
                    } else {
                      try {
                        await NotificationService.instance.clearTokenForSignOut();
                        await AuthService.instance.signOut();
                      } catch (_) {}
                      if (!context.mounted) return;
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (_) => const SignInPage()),
                        (route) => false,
                      );
                    }
                  },
                  child: Text(
                    user == null
                        ? (isArabic ? 'تسجيل الدخول' : 'Sign In')
                        : (isArabic ? 'تسجيل الخروج' : 'Sign Out'),
                    style: TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: user == null ? _primary : Colors.red,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final bool isArabic;
  final User? user;

  const _ProfileHeader({required this.isArabic, required this.user});

  String _displayName(String? firestoreName) {
    final name = (firestoreName ?? '').trim();
    if (name.isNotEmpty) return name;
    final authName = (user?.displayName ?? '').trim();
    if (authName.isNotEmpty) return authName;
    return isArabic ? 'ضيف' : 'Guest';
  }

  @override
  Widget build(BuildContext context) {
    final userStream = UserRepository.instance.watchUser(user?.uid);

    if (userStream == null) {
      return _ProfileContent(
        isArabic: isArabic,
        displayName: isArabic ? 'ضيف' : 'Guest',
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: userStream,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        final name = data?['name']?.toString();

        return _ProfileContent(
          isArabic: isArabic,
          displayName: snapshot.connectionState == ConnectionState.waiting
              ? '...'
              : _displayName(name),
        );
      },
    );
  }
}

class _ProfileContent extends StatelessWidget {
  final bool isArabic;
  final String displayName;

  const _ProfileContent({
    required this.isArabic,
    required this.displayName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Image.asset(
          'assets/img/in_queue_logo.png',
          width: 100,
          height: 100,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 16),
        Text(
          isArabic ? 'حياك' : 'Welcome',
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 22,
            color: _primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          displayName,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A2B3C),
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, right: 4, left: 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Tajawal',
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final bool showDivider;
  final bool isArabic;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    required this.isArabic,
    this.trailingText,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 22, color: _primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 14,
                      color: _textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Icon(
                  isArabic ? Icons.chevron_left : Icons.chevron_right,
                  size: 22,
                  color: Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.shade200,
            indent: 16,
            endIndent: 16,
          ),
      ],
    );
  }
}
