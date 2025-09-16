// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_in_queue_mac/admin_dash.dart';
import 'package:flutter_application_in_queue_mac/rest_dash.dart';

class DashActivationPage extends StatefulWidget {
  const DashActivationPage({super.key});

  @override
  State<DashActivationPage> createState() => _DashActivationPageState();
}

class _DashActivationPageState extends State<DashActivationPage> {
  bool isAdminSelected = true;
  bool isChecking = false;

  final TextEditingController codeController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    codeController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> handleActivate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isChecking = true);

    try {
      if (isAdminSelected) {
        // ✅ تسجيل دخول الأدمن عبر Firebase Auth
        try {
          final credential = await FirebaseAuth.instance
              .signInWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

          // تحقق أن الحساب هو الأدمن
          if (credential.user?.email == "admin@app.com") {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ تم تسجيل دخول الأدمن بنجاح')),
            );
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const adminNavigationPage()),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('❌ هذا الحساب ليس أدمن')),
            );
          }
        } on FirebaseAuthException catch (e) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('❌ خطأ في تسجيل الدخول: ${e.message}')),
          );
        }
      } else {
        // ✅ المطعم يدخل بالكود زي ما هو
        final entered = codeController.text.trim();
        final query = await _firestore
            .collection('restaurants')
            .where('password', isEqualTo: entered)
            .limit(1)
            .get();

        if (query.docs.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ لا يوجد مطعم بهذا الكود')),
          );
          return;
        }

        final restaurantDoc = query.docs.first;
        final restaurantId = restaurantDoc.id;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ تم تفعيل حساب المطعم بنجاح')),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => RestDash(restaurantId: restaurantId),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('حدث خطأ: $e')));
    } finally {
      if (mounted) setState(() => isChecking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF0E3B2E);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 251, 250, 249),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      children: [
                        const SizedBox(height: 40),
                        Center(
                          child: Image.asset(
                            'assets/img/in_queue_logo.png',
                            width: 100,
                            height: 100,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 50),

                        // ✅ تبويب الأدمن/المطعم (نفس الشكل)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    isAdminSelected = true;
                                  }),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isAdminSelected
                                          ? primary
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'الأدمن',
                                      style: TextStyle(
                                        color: isAdminSelected
                                            ? Colors.white
                                            : Colors.black54,
                                        fontFamily: 'Tajawal',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    isAdminSelected = false;
                                  }),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: !isAdminSelected
                                          ? primary
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      'المطعم',
                                      style: TextStyle(
                                        color: !isAdminSelected
                                            ? Colors.white
                                            : Colors.black54,
                                        fontFamily: 'Tajawal',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ✅ الفورم (نفس الـ UI، بس المحتوى يتغير حسب التبويب)
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                isAdminSelected
                                    ? 'ادخل بيانات الأدمن'
                                    : 'ادخل رمز تفعيل المطعم',
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 10),

                              if (isAdminSelected) ...[
                                TextFormField(
                                  controller: emailController,
                                  validator: (v) => v == null || v.isEmpty
                                      ? 'يرجى إدخال البريد'
                                      : null,
                                  decoration: _inputDecoration(
                                    hint: 'البريد الإلكتروني',
                                    suffix: const Icon(Icons.email,
                                        color: primary),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: passwordController,
                                  obscureText: true,
                                  validator: (v) => v == null || v.isEmpty
                                      ? 'يرجى إدخال كلمة المرور'
                                      : null,
                                  decoration: _inputDecoration(
                                    hint: 'كلمة المرور',
                                    suffix: const Icon(Icons.lock,
                                        color: primary),
                                  ),
                                ),
                              ] else ...[
                                TextFormField(
                                  controller: codeController,
                                  validator: (v) => v == null || v.isEmpty
                                      ? 'يرجى إدخال رمز التفعيل'
                                      : null,
                                  decoration: _inputDecoration(
                                    hint: 'رمز التفعيل',
                                    suffix: const Icon(Icons.vpn_key,
                                        color: primary),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 24),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                  onPressed: isChecking ? null : handleActivate,
                                  child: Text(
                                    isChecking
                                        ? 'جاري التحقق...'
                                        : (isAdminSelected
                                            ? 'تسجيل دخول الأدمن'
                                            : 'تفعيل المطعم'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Tajawal',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // ✅ زر العودة زي ما هو
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: IconButton(
                            icon: const Icon(
                              Icons.login,
                              color: primary,
                              size: 28,
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                            },
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({required String hint, Widget? suffix}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Tajawal',
        fontWeight: FontWeight.bold,
        fontSize: 16,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ),
    );
  }
}
