// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_in_queue_mac/admin_dash.dart';
import 'package:flutter_application_in_queue_mac/rest_dash.dart';

class DashActivationPage extends StatefulWidget {
  const DashActivationPage({super.key});

  @override
  State<DashActivationPage> createState() => _DashActivationPageState();
}

class _DashActivationPageState extends State<DashActivationPage> {
  bool isAdminSelected = true;
  bool isCodeNotEmpty = false;
  bool isChecking = false;

  final TextEditingController codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> handleActivate() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => isChecking = true);
    final entered = codeController.text.trim();

    try {
      if (isAdminSelected) {
        final snap = await _firestore
            .collection('activation_codes')
            .doc('admin')
            .get();

        if (!snap.exists || snap.data()?['code'] == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ لم يتم العثور على رمز تفعيل الأدمن'),
            ),
          );
          return;
        }

        final String serverCode = snap.data()!['code'] as String;

        if (entered == serverCode) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('✅ تم تفعيل حساب الأدمن بنجاح')),
          );
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const adminNavigationPage()),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ رمز التفعيل غير صحيح')),
          );
        }
      } else {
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
      ).showSnackBar(SnackBar(content: Text('حدث خطأ أثناء التحقق: $e')));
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
        backgroundColor: Color.fromARGB(255, 251, 250, 249),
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

                        // ✅ تبويب الأدمن/المطعم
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
                                    _resetField();
                                  }),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isAdminSelected
                                          ? Color(0xFF0E3B2E)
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
                                    _resetField();
                                  }),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: !isAdminSelected
                                          ? Color(0xFF0E3B2E)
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

                        // ✅ فورم إدخال الكود
                        Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                isAdminSelected
                                    ? 'ادخل رمز تفعيل الأدمن'
                                    : 'ادخل رمز تفعيل المطعم',
                                style: const TextStyle(
                                  fontFamily: 'Tajawal',
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
                                ),
                              ),
                              const SizedBox(height: 10),

                              TextFormField(
                                controller: codeController,
                                onChanged: (v) {
                                  setState(
                                    () => isCodeNotEmpty = v.trim().isNotEmpty,
                                  );
                                },
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'يرجى إدخال رمز التفعيل';
                                  }
                                  return null;
                                },
                                decoration: _inputDecoration(
                                  hint: '',
                                  suffix: Icon(
                                    isCodeNotEmpty
                                        ? Icons.check_circle
                                        : Icons.vpn_key,
                                    color: primary,
                                  ),
                                ),
                                style: _inputTextStyle(),
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => handleActivate(),
                              ),

                              const SizedBox(height: 24),

                              // ✅ زر التفعيل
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
                                              ? 'تفعيل الأدمن'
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

                        // ✅ زر العودة أسفل يسار الصفحة
                        Align(
                          alignment: Alignment.bottomLeft,
                          child: IconButton(
                            icon: const Icon(
                              Icons.login,
                              color: primary,
                              size: 28,
                            ),
                            onPressed: () {
                              Navigator.pop(context); // يرجع لصفحة تسجيل الدخول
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

  void _resetField() {
    codeController.clear();
    isCodeNotEmpty = false;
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

  TextStyle _inputTextStyle() {
    return const TextStyle(
      fontSize: 18,
      fontFamily: 'Tajawal',
      fontWeight: FontWeight.bold,
    );
  }
}
