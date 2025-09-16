// ignore_for_file: use_build_context_synchronously, unused_local_variable, unused_import

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_application_in_queue_mac/sign_in_register.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';

// نفس الباكدج المستخدم في التسجيل
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:intl_phone_field/phone_number.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController(); // للعرض فقط
  final _phoneTextCtrl =
      TextEditingController(); // الرقم المحلي بدون كود الدولة

  // نخزن الرقم الدولي الكامل (E.164) بشكل منفصل، مثال: +9665xxxxxxxx
  String? _e164Phone;

  // لتحديد الدولة الابتدائية في IntlPhoneField
  String _initialCountry = 'SA';

  bool _loading = true;
  bool _saving = false;

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  // ماب مبسط لفك كود الدولة إلى ISO الأكثر شيوعًا في المنطقة (اختياري)
  static const Map<String, String> _dialToIso = {
    '+966': 'SA',
    '+974': 'QA',
    '+971': 'AE',
    '+965': 'KW',
    '+973': 'BH',
    '+968': 'OM',
    '+20': 'EG',
    '+962': 'JO',
    '+961': 'LB',
    '+249': 'SD',
    '+212': 'MA',
    '+213': 'DZ',
    '+216': 'TN',
    '+964': 'IQ',
    '+963': 'SY',
    '+967': 'YE',
  };

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _loading = false);
      _toast('لم يتم العثور على مستخدم مسجل');
      Navigator.pop(context);
      return;
    }

    final doc = await _firestore.collection('users').doc(user.uid).get();
    final data = doc.data() ?? {};

    final name = (data['name'] ?? '').toString();
    final email = (data['email'] ?? user.email ?? '').toString();
    final phone = (data['phone'] ?? '')
        .toString(); // نتوقعه دولي (E.164) مثل +9665xxxxxxx

    _nameCtrl.text = name;
    _emailCtrl.text = email;
    _e164Phone = phone;

    // استنتاج كود الدولة وعرض الرقم المحلي بدون الكود
    if (phone.startsWith('+')) {
      final match = _dialToIso.keys.firstWhere(
        (cc) => phone.startsWith(cc),
        orElse: () => '+966', // افتراضي: السعودية
      );
      _initialCountry = _dialToIso[match] ?? 'SA';
      _phoneTextCtrl.text = phone.replaceFirst(match, '');
    } else {
      // لو مخزن محليًا مسبقًا
      _initialCountry = 'SA';
      _phoneTextCtrl.text = phone;
    }

    setState(() => _loading = false);
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneTextCtrl.dispose();
    super.dispose();
  }

  Future<void> _save(bool isArabic) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final user = _auth.currentUser;
    if (user == null) {
      setState(() => _saving = false);
      _toast(isArabic ? 'لا يوجد مستخدم' : 'No user found');
      return;
    }

    final newName = _nameCtrl.text.trim();

    // لو المستخدم كتب/غيّر الرقم، onChanged خزّنته في _e164Phone.
    // لو ما لمسش الحقل، نبني الرقم الدولي من البلد الابتدائي + الرقم المحلي المعروض.
    final localNumber = _phoneTextCtrl.text.trim();
    String fallbackDial = 'SA';
    // اعكس الماب للحصول على كود الدولة من ISO
    final dialFromIso = {for (final e in _dialToIso.entries) e.value: e.key};
    final dialCode = dialFromIso[_initialCountry] ?? '+966';
    final newPhone = _e164Phone ?? ('$dialCode$localNumber');

    // نحدّث الاسم والرقم فقط في Firestore
    await _firestore.collection('users').doc(user.uid).update({
      'name': newName,
      'phone': newPhone,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    setState(() => _saving = false);
    _toast(isArabic ? 'تم حفظ التعديلات بنجاح' : 'Changes saved successfully');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageProvider>().isArabic;

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Color.fromARGB(255, 251, 250, 249), // نفس الخلفية
        appBar: AppBar(
          backgroundColor: Color.fromARGB(255, 251, 250, 249),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
          centerTitle: true,
          title: Text(
            isArabic ? 'تعديل الملف الشخصي' : 'Edit Profile',
            style: const TextStyle(
              color: Colors.black87,
              fontFamily: 'Tajawal',
            ),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        // الاسم (قابل للتعديل)
                        TextFormField(
                          controller: _nameCtrl,
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return isArabic
                                  ? 'يرجى إدخال الاسم'
                                  : 'Please enter your name';
                            }
                            return null;
                          },
                          decoration: _inputDecoration(
                            isArabic ? 'الاسم الكامل' : 'Full Name',
                          ),
                          style: _inputTextStyle(),
                        ),
                        const SizedBox(height: 16),

                        // البريد الإلكتروني (للعرض فقط - غير قابل للتعديل)
                        TextFormField(
                          controller: _emailCtrl,
                          enabled: false, // غير قابل للتعديل
                          decoration: _inputDecoration(
                            isArabic ? 'البريد الإلكتروني' : 'Email',
                            suffix: const Icon(Icons.lock, color: Colors.grey),
                          ),
                          style: _inputTextStyle().copyWith(
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // رقم الجوال بنفس Widget المستخدم بالتسجيل
                        IntlPhoneField(
                          controller: _phoneTextCtrl,
                          initialCountryCode: _initialCountry,
                          decoration: _inputDecoration(
                            isArabic ? 'رقم الجوال' : 'Phone Number',
                          ),
                          autovalidateMode: AutovalidateMode.onUserInteraction,
                          validator: (value) {
                            if (value == null || value.number.trim().isEmpty) {
                              return isArabic
                                  ? 'يرجى إدخال رقم الجوال'
                                  : 'Please enter your phone number';
                            }
                            return null;
                          },
                          onChanged: (phone) {
                            // ❌ لا نعدّل controller هنا
                            // ✅ نخزن الرقم الدولي الكامل فقط
                            _e164Phone =
                                phone.completeNumber; // مثل +9665xxxxxxx
                            // كما يمكن تحديث الدولة الابتدائية تلقائيًا
                            _initialCountry = phone.countryISOCode;
                          },
                          style: _inputTextStyle(),
                        ),
                        const SizedBox(height: 24),

                        // زر الحفظ بنفس الألوان والمقاسات
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _saving ? null : () => _save(isArabic),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFF0E3B2E),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    isArabic ? 'تعديل' : 'Save',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontFamily: 'Tajawal',
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        SizedBox(height: 12,),
                        SizedBox(
  width: double.infinity,
  child: ElevatedButton(
    onPressed: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const SignInPage(), // ✨ غيّرها لصفحة التسجيل عندك
        ),
      );
    },
    style: ElevatedButton.styleFrom(
      backgroundColor:Color(0xFF0E3B2E),// ممكن تخليه بلون مختلف
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14),
    ),
    child: Text(
      isArabic ? 'إنشاء حساب جديد' : 'Create New Account',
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
                ),
              ),
      ),
    );
  }

  // --------- نفس ستايل حقول الإدخال المستخدم في شاشة الدخول ----------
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
