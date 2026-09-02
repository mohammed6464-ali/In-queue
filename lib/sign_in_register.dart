// ignore_for_file: unused_field, unused_import

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:flutter_application_in_queue_mac/bottom_navigation.dart';
import 'package:flutter_application_in_queue_mac/dashboard_actvation.dart';
import 'package:flutter_application_in_queue_mac/forget_password.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';

// ✅ الباكدج الجديد
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';

/// ===============================================
/// ============== صفحة تسجيل الدخول/التسجيل =======
/// ===============================================
class SignInPage extends StatefulWidget {
  const SignInPage({super.key, this.returnToPrevious = false});

  /// When true, pop back to the previous screen after successful auth
  /// instead of replacing the navigation stack with the home page.
  final bool returnToPrevious;

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  bool isLoginSelected = true;
  bool isPasswordVisible = false;
  bool isEmailValid = false;
  bool _agreeToTerms = false; // ✅ الموافقة على الشروط

  final _formKey = GlobalKey<FormState>();
  final TextEditingController usernameController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  PhoneAuthCredential? _phoneCredential;
  bool _phoneVerified = false;

  PhoneNumber? _phone; // لتخزين الرقم الدولي

  @override
  void dispose() {
    usernameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _goVerifyPhone(bool isArabic) async {
    final phone = phoneController.text.trim();
    if (phone.isEmpty) {
      _toast(
        isArabic ? 'من فضلك أدخل رقم الجوال' : 'Please enter your phone number',
      );
      return;
    }
    if (!RegExp(r'^\+?[0-9]{8,15}$').hasMatch(phone)) {
      _toast(
        isArabic ? 'صيغة رقم الجوال غير صحيحة' : 'Invalid phone number format',
      );
      return;
    }

    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            PhoneVerificationPage(phoneNumber: phone, isArabic: isArabic),
      ),
    );

    if (result != null && result['credential'] is PhoneAuthCredential) {
      setState(() {
        _phoneCredential = result['credential'] as PhoneAuthCredential;
        _phoneVerified = true;
      });
      _toast(
        isArabic
            ? 'تم التحقق من رقم الجوال بنجاح'
            : 'Phone verified successfully',
      );
    }
  }

  Future<void> handleAuthAction(bool isArabic) async {
    if (_formKey.currentState!.validate()) {
      try {
        if (isLoginSelected) {
          await _auth.signInWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );
          _toast(
            isArabic ? '✅ تم تسجيل الدخول بنجاح' : '✅ Logged in successfully',
          );
          if (widget.returnToPrevious) {
            Navigator.pop(context, true);
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const MainNavigationPage(initialIndex: 0),
              ),
            );
          }
        } else {
          // ✅ تحقق من الموافقة على الشروط
          if (!_agreeToTerms) {
            _toast(isArabic
                ? 'يجب الموافقة على الشروط والأحكام أولاً'
                : 'You must agree to the Terms & Conditions first');
            return;
          }

          if (!_phoneVerified || _phoneCredential == null) {
            _toast(
              isArabic
                  ? 'يرجى التحقق من رقم الجوال أولًا'
                  : 'Please verify your phone number first',
            );
            return;
          }

          final userCredential = await _auth.createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

          try {
            await userCredential.user!.linkWithCredential(_phoneCredential!);
          } on FirebaseAuthException catch (e) {
            _toast(
              e.message ??
                  (isArabic
                      ? 'تعذّر ربط رقم الجوال'
                      : 'Failed to link phone number'),
            );
          }

          await _firestore
              .collection('users')
              .doc(userCredential.user!.uid)
              .set({
                'name': usernameController.text.trim(),
                'email': emailController.text.trim(),
                'phone': phoneController.text.trim(),
                'phoneVerified': _phoneVerified,
                'createdAt': FieldValue.serverTimestamp(),
              });

          _toast(
            isArabic
                ? '✅ تم إنشاء الحساب بنجاح'
                : '✅ Account created successfully',
          );

          if (widget.returnToPrevious) {
            Navigator.pop(context, true);
          } else {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => const MainNavigationPage(initialIndex: 0),
              ),
            );
          }
        }
      } on FirebaseAuthException catch (e) {
        String message = isArabic ? 'حدث خطأ ما' : 'An error occurred';
        if (e.code == 'email-already-in-use') {
          message = isArabic ? 'البريد مستخدم بالفعل' : 'Email already in use';
        } else if (e.code == 'user-not-found') {
          message = isArabic
              ? 'لا يوجد حساب بهذا البريد'
              : 'No account found for this email';
        } else if (e.code == 'wrong-password') {
          message = isArabic ? 'كلمة المرور غير صحيحة' : 'Incorrect password';
        } else {
          message = e.message ?? message;
        }
        _toast(message);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isArabic = langProvider.isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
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
                        const SizedBox(height: 7),
                        // التبويبات
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => isLoginSelected = true),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: isLoginSelected
                                          ? const Color(0xFF0E3B2E)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      isArabic ? 'تسجيل الدخول' : 'Sign In',
                                      style: TextStyle(
                                        color: isLoginSelected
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
                                  onTap: () =>
                                      setState(() => isLoginSelected = false),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: !isLoginSelected
                                          ?  const Color(0xFF0E3B2E)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 15,
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      isArabic ? 'التسجيل' : 'Sign Up',
                                      style: TextStyle(
                                        color: !isLoginSelected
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

                        // الفورم
                        Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              if (!isLoginSelected) ...[
                                TextFormField(
                                  controller: usernameController,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return isArabic
                                          ? 'يرجى إدخال الاسم الكامل'
                                          : 'Please enter your full name';
                                    }
                                    return null;
                                  },
                                  decoration: _inputDecoration(
                                    isArabic ? 'الاسم الكامل' : 'Full Name',
                                  ),
                                  style: _inputTextStyle(),
                                ),
                                const SizedBox(height: 16),
                                IntlPhoneField(
                                  decoration: _inputDecoration(
                                    isArabic ? 'رقم الجوال' : 'Phone Number',
                                    suffix: _phoneVerified
                                        ? const Icon(Icons.verified,
                                            color: Colors.green)
                                        : null,
                                  ),
                                  initialCountryCode: 'SA',
                                  autovalidateMode:
                                      AutovalidateMode.onUserInteraction,
                                  validator: (value) {
                                    if (value == null ||
                                        value.number.trim().isEmpty) {
                                      return isArabic
                                          ? 'يرجى إدخال رقم الجوال'
                                          : 'Please enter your phone number';
                                    }
                                    return null;
                                  },
                                  onChanged: (phone) {
                                    _phone = phone;
                                    phoneController.text = phone.completeNumber;
                                  },
                                  style: _inputTextStyle(),
                                ),
                                const SizedBox(height: 10),

                                Align(
                                  alignment: Alignment.centerRight,
                                  child: ElevatedButton.icon(
                                    onPressed: () => _goVerifyPhone(isArabic),
                                    icon: const Icon(Icons.sms,
                                        size: 18, color: Colors.white),
                                    label: Text(
                                      isArabic
                                          ? 'تحقّق من رقم الجوال'
                                          : 'Verify phone number',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontFamily: 'Tajawal',
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Color(0xFF0E3B2E),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),

                                // ✅ الشروط والأحكام
                                Row(
                                  children: [
                                    Checkbox(
                                      value: _agreeToTerms,
                                      activeColor: Color(0xFF0E3B2E),
                                      onChanged: (val) {
                                        setState(() =>
                                            _agreeToTerms = val ?? false);
                                      },
                                    ),
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          showDialog(
                                            context: context,
                                            builder: (ctx) => AlertDialog(
                                              title: Text(
                                                isArabic
                                                    ? 'الشروط والأحكام'
                                                    : 'Terms & Conditions',
                                                style: const TextStyle(
                                                    fontFamily: 'Tajawal'),
                                              ),
                                              content: SingleChildScrollView(
                                                child: Text(
                                                  isArabic
                                                      ? 'ضع هنا نص الشروط والأحكام الخاصة بتطبيقك...'
                                                      : 'Put here your app Terms & Conditions...',
                                                  style: const TextStyle(
                                                      fontFamily: 'Tajawal'),
                                                ),
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx),
                                                  child: Text(isArabic
                                                      ? 'إغلاق'
                                                      : 'Close'),
                                                ),
                                              ],
                                            ),
                                          );
                                        },
                                        child: Text(
                                          isArabic
                                              ? 'أوافق على الشروط والأحكام'
                                              : 'I agree to the Terms & Conditions',
                                          style: const TextStyle(
                                              fontFamily: 'Tajawal',
                                              fontSize: 14),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                              ],

                              // البريد
                              TextFormField(
                                controller: emailController,
                                keyboardType: TextInputType.emailAddress,
                                onChanged: (value) {
                                  setState(() {
                                    isEmailValid = RegExp(
                                      r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                                    ).hasMatch(value);
                                  });
                                },
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return isArabic
                                        ? 'يرجى إدخال البريد الإلكتروني'
                                        : 'Please enter your email';
                                  } else if (!isEmailValid) {
                                    return isArabic
                                        ? 'صيغة البريد غير صحيحة'
                                        : 'Invalid email format';
                                  }
                                  return null;
                                },
                                decoration: _inputDecoration(
                                  isArabic ? 'البريد الإلكتروني' : 'Email',
                                  suffix: Icon(
                                    isEmailValid
                                        ? Icons.check_circle
                                        : Icons.cancel,
                                    color: isEmailValid
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                style: _inputTextStyle(),
                              ),
                              const SizedBox(height: 16),

                              // كلمة المرور
                              TextFormField(
                                controller: passwordController,
                                obscureText: !isPasswordVisible,
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return isArabic
                                        ? 'يرجى إدخال كلمة المرور'
                                        : 'Please enter your password';
                                  } else if (value.length < 6) {
                                    return isArabic
                                        ? 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'
                                        : 'Password must be at least 6 characters';
                                  }
                                  return null;
                                },
                                decoration: _inputDecoration(
                                  isArabic ? 'كلمة المرور' : 'Password',
                                  suffix: IconButton(
                                    icon: Icon(isPasswordVisible
                                        ? Icons.visibility
                                        : Icons.visibility_off),
                                    onPressed: () => setState(
                                      () => isPasswordVisible =
                                          !isPasswordVisible,
                                    ),
                                  ),
                                ),
                                style: _inputTextStyle(),
                              ),
                              if (isLoginSelected)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) =>
                                                const ForgotPasswordPage()),
                                      );
                                    },
                                    child: Text(
                                      isArabic
                                          ? 'نسيت كلمة المرور؟'
                                          : 'Forgot Password?',
                                      style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color:  Color(0xFF0E3B2E)
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:  Color(0xFF0E3B2E),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 14),
                                  ),
                                  onPressed: () => handleAuthAction(isArabic),
                                  child: Text(
                                    isLoginSelected
                                        ? (isArabic
                                            ? 'تسجيل الدخول'
                                            : 'Sign In')
                                        : (isArabic
                                            ? 'إنشاء حساب'
                                            : 'Sign Up'),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Tajawal',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          ),
                        ),
                        const Spacer(),
                       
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

  InputDecoration _inputDecoration(String hint, {Widget? suffix}) {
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

/// ===============================================
/// ============== صفحة التحقق من الهاتف ===========
/// ===============================================
class PhoneVerificationPage extends StatefulWidget {
  final String phoneNumber;
  final bool isArabic;

  const PhoneVerificationPage({
    super.key,
    required this.phoneNumber,
    required this.isArabic,
  });

  @override
  State<PhoneVerificationPage> createState() => _PhoneVerificationPageState();
}

class _PhoneVerificationPageState extends State<PhoneVerificationPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  String? _verificationId;
  int? _resendToken;
  final TextEditingController _otpController = TextEditingController();
  bool _codeSent = false;
  bool _isSending = false;
  bool _isVerifying = false;

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sendCode() async {
    setState(() {
      _isSending = true;
      _codeSent = false;
      _verificationId = null;
    });

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: widget.phoneNumber,
        timeout: const Duration(seconds: 60),
        forceResendingToken: _resendToken,
        verificationCompleted: (PhoneAuthCredential credential) async {
          if (mounted) {
            Navigator.pop(context, {
              'credential': credential,
              'phone': widget.phoneNumber,
            });
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          _toast(
            e.message ??
                (widget.isArabic ? 'تعذّر إرسال الرمز' : 'Failed to send code'),
          );
        },
        codeSent: (String verificationId, int? resendToken) async {
          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _codeSent = true;
          });
          _toast(widget.isArabic ? 'تم إرسال الرمز' : 'Code sent');
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _verifyCode() async {
    if (!_codeSent || _verificationId == null) {
      _toast(widget.isArabic ? 'أرسل الرمز أولًا' : 'Send the code first');
      return;
    }
    final code = _otpController.text.trim();
    if (code.length != 6) {
      _toast(widget.isArabic ? 'الرمز غير صحيح' : 'Invalid code');
      return;
    }

    setState(() => _isVerifying = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );
      if (mounted) {
        Navigator.pop(context, {
          'credential': credential,
          'phone': widget.phoneNumber,
        });
      }
    } on FirebaseAuthException catch (e) {
      _toast(
        e.message ?? (widget.isArabic ? 'فشل التحقق' : 'Verification failed'),
      );
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _sendCode());
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = widget.isArabic;
    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8EFE7),
        appBar: AppBar(
          backgroundColor: Color(0xFF0E3B2E),
          foregroundColor: Colors.white,
          title: Text(
            isArabic ? 'التحقق من رقم الجوال' : 'Phone Verification',
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                const SizedBox(height: 8),
                Text(
                  isArabic ? 'أرسلنا رمزًا إلى:' : 'We sent a code to:',
                  style: const TextStyle(fontFamily: 'Tajawal'),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.phoneNumber,
                  style: const TextStyle(
                    fontFamily: 'Tajawal',
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isSending ? null : _sendCode,
                    icon: const Icon(Icons.sms, color: Colors.white),
                    label: _isSending
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isArabic ? 'إعادة إرسال الرمز' : 'Resend Code',
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF0E3B2E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: isArabic
                        ? 'أدخل الرمز (6 أرقام)'
                        : 'Enter 6-digit code',
                    hintStyle: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (!_codeSent || _isVerifying) ? null : _verifyCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xFF0E3B2E),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: _isVerifying
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isArabic ? 'تحقّق' : 'Verify',
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Tajawal',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
