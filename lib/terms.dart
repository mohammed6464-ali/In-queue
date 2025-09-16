// ignore_for_file: unused_element_parameter

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';

class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageProvider>().isArabic;

    // المحتوى العربي
    const arContent = [
      _Section(
        title: 'مرحبًا بك',
        body:
            'مرحبًا بك في تطبيق In Queue. يُرجى قراءة هذه الشروط والأحكام بعناية قبل استخدام التطبيق. باستخدامك للتطبيق، فإنك توافق على الالتزام بهذه الشروط والأحكام بالكامل. إذا لم توافق، يُرجى عدم استخدام التطبيق.',
      ),
      _Section(
        title: 'خدمات التطبيق',
        body:
            'تطبيق إن كيو هو منصة إلكترونية تُستخدم لتنظيم الطوابير بين الزبائن والمطاعم أو المقاهي، ويُتيح للمستخدمين الانضمام بشكل سريع إلى الطابور.',
      ),
      _Section(
        title: 'إنشاء الحساب',
        body:
            'للاستفادة من خدمات التطبيق، يجب على المستخدم إنشاء حساب باستخدام اسمه، وبريده الإلكتروني، ورقم هاتفه. تقع على عاتق المستخدم مسؤولية الحفاظ على سرية معلومات الحساب، وعدم مشاركة بيانات الدخول مع الغير.',
      ),
      _Section(
        title: 'البيانات الشخصية',
        body:
            'يتم جمع بعض المعلومات الشخصية (مثل الاسم، البريد الإلكتروني، ورقم الهاتف) وتخزينها بأمان. نحن لا نستخدم بيانات المستخدمين لأي أغراض تسويقية دون إذن مسبق، ويتم مشاركة الاسم ورقم الهاتف فقط مع واجهة المطعم أو المقهى الذي انضم إليه المستخدم، وذلك لتنظيم الطابور بشكل دقيق وعادل.',
      ),
      _Section(
        title: 'المسؤولية',
        body:
            'إن كيو يعمل كوسيط تقني فقط لتنظيم الطوابير. لا يتحمل التطبيق أي مسؤولية عن جودة الخدمة، أو أي نزاع قد ينشأ بين المستخدم والمطعم/المقهى، أو عن أي نتائج مترتبة على الانضمام للطابور.',
      ),
      _Section(
        title: 'الاستخدام والرسوم',
        body:
            'التطبيق مجاني ولا يتطلب أي رسوم من المستخدم. يُسمح للمستخدم بإلغاء انضمامه للطابور في أي وقت. يُمنع استخدام التطبيق لأغراض وهمية، أو محاولة تعطيل النظام، أو انتحال شخصية مستخدمين آخرين.',
      ),
      _Section(
        title: 'حقوق الملكية الفكرية',
        body:
            'جميع حقوق الملكية الفكرية المتعلقة بتصميم وتطوير تطبيق In Queue محفوظة. يُمنع نسخ أو إعادة استخدام أي جزء من التطبيق بدون إذن كتابي صريح.',
      ),
      _Section(
        title: 'القانون والاختصاص',
        body:
            'تخضع هذه الشروط والأحكام وتُفسّر وفقًا لقوانين دولة قطر. وأي نزاع ينشأ نتيجة لاستخدام التطبيق سيتم حله في المحاكم القطرية المختصة.',
      ),
      _Section(
        title: 'التواصل',
        body:
            'للاستفسارات أو الدعم الفني أو لحذف الحساب، يتم التواصل معنا من خلال صفحة "تواصل معنا" داخل التطبيق.',
      ),
      _Section(
        title: 'التعديلات',
        body:
            'نحتفظ بالحق في تعديل هذه الشروط والأحكام في أي وقت. سيتم إشعار المستخدمين بأي تغييرات جوهرية من خلال التطبيق أو البريد الإلكتروني المرتبط بالحساب.',
      ),
    ];

    // English content
    const enContent = [
      _Section(
        title: 'Welcome',
        body:
            'Welcome to the In Queue app. Please read these terms and conditions carefully before using the app. By using the app, you agree to be bound by these terms and conditions in full. If you do not agree, please do not use the app.',
      ),
      _Section(
        title: 'App Services',
        body:
            'The In Queue app is an online platform used to organize queues between customers and restaurants or cafes, allowing users to quickly join a queue.',
      ),
      _Section(
        title: 'Account Creation',
        body:
            'To use the app\'s services, the user must create an account using their name, email address, and phone number. The user is responsible for maintaining the confidentiality of their account information and not sharing their login details with third parties.',
      ),
      _Section(
        title: 'Personal Data',
        body:
            'Some personal information (such as name, email address, and phone number) is collected and stored securely. We do not use user data for marketing purposes without prior permission. The name and phone number are only shared with the restaurant or cafe the user has joined to accurately and fairly organize the queue.',
      ),
      _Section(
        title: 'Liability',
        body:
            'In Queue acts solely as a technical intermediary for queue management. The app is not responsible for the quality of service, any dispute that may arise between the user and the restaurant/café, or for any consequences of joining a queue.',
      ),
      _Section(
        title: 'Usage and Fees',
        body:
            'The application is free and does not require any user fees. Users may cancel their membership in the queue at any time. It is prohibited to use the application for fraudulent purposes, attempt to disrupt the system, or impersonate other users.',
      ),
      _Section(
        title: 'Intellectual Property',
        body:
            'All intellectual property rights related to the design and development of the In Queue application are reserved. Copying or reusing any part of the application without express written permission is prohibited.',
      ),
      _Section(
        title: 'Governing Law',
        body:
            'These terms and conditions are governed by and construed in accordance with the laws of the State of Qatar. Any dispute arising from the use of the application will be resolved in the competent Qatari courts.',
      ),
      _Section(
        title: 'Contact',
        body:
            'For inquiries, technical support, or to delete your account, please contact us through the "Contact Us" page within the application.',
      ),
      _Section(
        title: 'Changes',
        body:
            'We reserve the right to modify these terms and conditions at any time. Users will be notified of any material changes through the application or the email associated with the account.',
      ),
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Color.fromARGB(255, 251, 250, 249),
        appBar: AppBar(
          backgroundColor: Color.fromARGB(255, 251, 250, 249),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
          centerTitle: true,
          title: Text(
            isArabic ? 'الشروط والأحكام' : 'Terms & Conditions',
            style: const TextStyle(color: Colors.black87, fontFamily: 'Tajawal'),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          children: (isArabic ? arContent : enContent)
              .map((s) => _SectionWidget(section: s))
              .toList(),
        ),
      ),
    );
  }
}

class _Section {
  final String title;
  final String body;
  const _Section({required this.title, required this.body});
}

class _SectionWidget extends StatelessWidget {
  final _Section section;
  const _SectionWidget({super.key, required this.section});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color.fromARGB(255, 251, 250, 249),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(
            blurRadius: 2,
            spreadRadius: 0,
            offset: Offset(0, 1),
            color: Color(0x14000000),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.title,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            section.body,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 15,
              color: Color.fromARGB(200, 48, 47, 47),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
