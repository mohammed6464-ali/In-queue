// ignore_for_file: unused_element_parameter

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageProvider>().isArabic;

    // Arabic Content
    const arSections = [
      _Section(
        title: 'مقدمة',
        body:
            'نحن في تطبيق In Queue نولي أهمية كبيرة لخصوصيتك وأمان بياناتك الشخصية. نلتزم بحماية خصوصية المستخدمين عند استخدام التطبيق. توفر هذه السياسة معلومات حول كيفية جمع، استخدام، وحماية البيانات الشخصية الخاصة بك.',
      ),
      _Section(
        title: 'البيانات التي نجمعها',
        body: 'عند استخدامك لتطبيق In Queue، قد نطلب منك تقديم بعض البيانات الشخصية مثل:\n\n- الاسم\n- البريد الإلكتروني\n- رقم الهاتف',
      ),
      _Section(
        title: 'كيفية استخدام البيانات',
        body:
            'نستخدم هذه المعلومات فقط لتنظيم الطابور بشكل دقيق، والتواصل معك إذا لزم الأمر. نحن لا نشارك هذه البيانات مع أطراف ثالثة لأغراض تسويقية دون إذن مسبق منك.',
      ),
      _Section(
        title: 'أغراض جمع البيانات',
        body:
            'يتم استخدام البيانات الشخصية التي يتم جمعها لأغراض:\n- تنظيم الطوابير بين المستخدمين والمطاعم أو المقاهي.\n- التواصل معك بخصوص حالة الطابور أو التحديثات الهامة.\n- ضمان الأمان وسلامة عملية استخدام التطبيق.',
      ),
      _Section(
        title: 'مشاركة البيانات',
        body:
            'نشارك بياناتك الشخصية فقط مع المطاعم أو المقاهي التي تنضم إليها من خلال التطبيق، وذلك لتنظيم الطابور بشكل دقيق وعادل. لن نقوم بمشاركة معلوماتك مع أي جهة خارجية لأغراض تجارية أو تسويقية.',
      ),
      _Section(
        title: 'حقوق المستخدم',
        body:
            'إذا رغبت في حذف حسابك أو إذا كان لديك أي استفسارات بشأن بياناتك الشخصية، يمكنك التواصل معنا عبر صفحة "تواصل معنا" داخل التطبيق، وسنقوم بمعالجة طلبك في أقرب وقت ممكن.',
      ),
    ];

    // English Content
    const enSections = [
      _Section(
        title: 'Introduction',
        body:
            'We at In Queue app place great importance on your privacy and the security of your personal data. We are committed to protecting users\' privacy when using the app. This policy provides information on how we collect, use, and protect your personal data.',
      ),
      _Section(
        title: 'Data We Collect',
        body:
            'When you use the In Queue app, we may ask you to provide certain personal data, such as:\n\n- Name\n- Email\n- Phone number',
      ),
      _Section(
        title: 'How We Use Data',
        body:
            'We use this information only to accurately manage queues and contact you if necessary. We do not share this data with third parties for marketing purposes without your prior permission.',
      ),
      _Section(
        title: 'Purpose of Collection',
        body:
            'The personal data collected is used for the following purposes:\n- To manage queues between users and restaurants or cafes.\n- To contact you regarding queue status or important updates.\n- To ensure the safety and security of your app use.',
      ),
      _Section(
        title: 'Data Sharing',
        body:
            'We share your personal data only with the restaurants or cafes you join through the app to accurately and fairly manage queues. We will not share your information with any third party for commercial or marketing purposes.',
      ),
      _Section(
        title: 'User Rights',
        body:
            'If you wish to delete your account or if you have any questions regarding your personal data, you can contact us via the "Contact Us" page within the application, and we will process your request as soon as possible.',
      ),
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Color.fromARGB(255, 251, 250, 249),
        appBar: AppBar(
          backgroundColor:Color.fromARGB(255, 251, 250, 249),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.black87),
          centerTitle: true,
          title: Text(
            isArabic ? 'سياسة الخصوصية' : 'Privacy Policy',
            style: const TextStyle(color: Colors.black87, fontFamily: 'Tajawal'),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          children: (isArabic ? arSections : enSections)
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
        color: Colors.white,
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
