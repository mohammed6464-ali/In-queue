// ignore_for_file: unused_element

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_in_queue_mac/contect_us.dart';
import 'package:flutter_application_in_queue_mac/edit_profile.dart';
import 'package:flutter_application_in_queue_mac/faq.dart';
import 'package:flutter_application_in_queue_mac/forget_password.dart';
import 'package:flutter_application_in_queue_mac/privacy.dart';
import 'package:flutter_application_in_queue_mac/terms.dart';
import 'package:provider/provider.dart';
import 'sign_in_register.dart';
import 'language_provider.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _firstNameCapitalized(String fullName) {
    final name = (fullName).trim();
    if (name.isEmpty) return '';
    final first = name.split(RegExp(r'\s+')).first;
    if (first.isEmpty) return '';
    final lower = first.toLowerCase();
    return '${lower[0].toUpperCase()}${lower.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final langProvider = Provider.of<LanguageProvider>(context);

    final userStream = user == null
        ? null
        : FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots();

    return Directionality(
      textDirection: langProvider.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 251, 250, 249),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ======= الهيدر =======
                Padding(
                  padding: const EdgeInsets.only(
                    top: 10,
                    right: 7,
                    left: 10,
                    bottom: 7,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      userStream == null
                          ? const _HeaderTitle(displayName: '', isGuest: true)
                          : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                              stream: userStream,
                              builder: (context, snapshot) {
                                if (snapshot.connectionState == ConnectionState.waiting) {
                                  return const _HeaderTitle(displayName: '...');
                                }
                                if (snapshot.hasError) {
                                  return const _HeaderTitle(displayName: 'Error');
                                }
                                final data = snapshot.data?.data();
                                final fullName = (data?['name'] ?? '').toString();
                                final firstName = _firstNameCapitalized(fullName);
                                return _HeaderTitle(
                                  displayName: firstName,
                                  isGuest: firstName.isEmpty,
                                );
                              },
                            ),
                      Image.asset(
                        'assets/img/in_queue_logo.png',
                        width: 100,
                        height: 100,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                const Divider(),

                Expanded(
                  child: ListView(
                    children: [
                      _buildSettingsItem(
                        icon: Icons.person,
                        title: langProvider.isArabic ? 'الملف الشخصي' : 'Profile',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const EditProfilePage(),
                            ),
                          );
                        },
                        isArabic: langProvider.isArabic,
                      ),
                      _buildSettingsItem(
                        icon: Icons.lock,
                        title: langProvider.isArabic ? 'تغيير كلمة المرور' : 'Change Password',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ForgotPasswordPage(),
                            ),
                          );
                        },
                        isArabic: langProvider.isArabic,
                      ),
                      _buildSettingsItem(
                        icon: Icons.flag,
                        title: langProvider.isArabic ? 'للتواصل والملاحظات' : 'Contact & Feedback',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ContactUsPage(),
                            ),
                          );
                        },
                        isArabic: langProvider.isArabic,
                      ),
                      _buildSettingsItem(
                        icon: Icons.help_outline,
                        title: langProvider.isArabic ? 'الأسئلة الشائعة' : 'FAQ',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => const FAQPage()),
                          );
                        },
                        isArabic: langProvider.isArabic,
                      ),
                      _buildSettingsItem(
                        icon: Icons.article,
                        title: langProvider.isArabic ? 'الشروط والأحكام' : 'Terms & Conditions',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TermsPage(),
                            ),
                          );
                        },
                        isArabic: langProvider.isArabic,
                      ),
                      _buildSettingsItem(
                        icon: Icons.privacy_tip,
                        title: langProvider.isArabic ? 'سياسة الخصوصية' : 'Privacy Policy',
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PrivacyPolicyPage(),
                            ),
                          );
                        },
                        isArabic: langProvider.isArabic,
                      ),

                      // ======= زر تغيير اللغة =======
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const SizedBox(width: 20),
                              const Icon(
                                Icons.language,
                                size: 20,
                                color: Colors.black87,
                              ),
                              const SizedBox(width: 20),
                              Text(
                                langProvider.isArabic ? 'اللغة' : 'Language',
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: () {
                              context.read<LanguageProvider>().toggleLanguage();
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: 80,
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                              decoration: BoxDecoration(
                                color: langProvider.isArabic ? const Color(0xFF0E3B2E) : Colors.grey.shade400,
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: Stack(
                                children: [
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 5, left: 6),
                                      child: Text(
                                        'EN',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: langProvider.isArabic ? Colors.white.withOpacity(0.6) : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.only(top: 5, left: 42),
                                      child: Text(
                                        'AR',
                                        style: TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          color: langProvider.isArabic ? Colors.white.withOpacity(0.6) : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                  AnimatedAlign(
                                    duration: const Duration(milliseconds: 250),
                                    alignment: langProvider.isArabic ? Alignment.centerRight : Alignment.centerLeft,
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const Divider(),
                      const SizedBox(height: 20),

                      // ======= زر تسجيل الدخول / الخروج =======
                      Center(
                        child: ElevatedButton(
                          onPressed: () async {
                            if (user == null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const SignInPage()),
                              );
                            } else {
                              try {
                                await FirebaseAuth.instance.signOut();
                              } catch (_) {}
                              if (!mounted) return;
                              Navigator.pushAndRemoveUntil(
                                context,
                                MaterialPageRoute(builder: (_) => const SignInPage()),
                                (route) => false,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(255, 255, 255, 255),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                          ),
                          child: Text(
                            user == null
                                ? (langProvider.isArabic ? 'تسجيل الدخول' : 'Sign In')
                                : (langProvider.isArabic ? 'تسجيل الخروج' : 'Sign Out'),
                            style: TextStyle(
                              fontFamily: 'Tajawal',
                              fontSize: 16,
                              color: user == null ? Colors.green : Colors.red,
                            ),
                          ),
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
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required bool isArabic,
  }) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: Colors.black87),
          title: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          trailing: Icon(
            isArabic ? Icons.arrow_back_ios_new : Icons.arrow_forward_ios,
            size: 16,
          ),
          onTap: onTap,
        ),
        const Divider(),
      ],
    );
  }
}
class _HeaderTitle extends StatelessWidget {
  final String displayName;
  final bool isGuest;
  const _HeaderTitle({required this.displayName, this.isGuest = false});

  @override
  Widget build(BuildContext context) {
    // 👇 دلوقتي بيسمع للتغييرات في اللغة
    final langProvider = Provider.of<LanguageProvider>(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          langProvider.isArabic ? 'حياك' : 'Welcome',
          style: const TextStyle(
            fontSize: 30,
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(207, 48, 47, 47),
          ),
        ),
        Text(
          isGuest
              ? (langProvider.isArabic ? 'ضيف' : 'Guest')
              : displayName,
          style: const TextStyle(
            fontSize: 27,
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(137, 47, 44, 44),
          ),
        ),
      ],
    );
  }
}
