// ignore_for_file: unused_element_parameter

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'language_provider.dart';

class FAQPage extends StatelessWidget {
  const FAQPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.watch<LanguageProvider>().isArabic;

    // المحتوى العربي
    final arItems = const [
      _QA(
        q: 'ما هي فكرة تطبيق إن كيو؟',
        a: 'تطبيق إن كيو هو منصة مبتكرة لتنظيم الطوابير بين الزبائن والمطاعم أو المقاهي بطريقة سهلة وفعّالة. يمكنك الانضمام للطابور عن بُعد لتوفير الوقت وتقليل الحاجة للتواجد في المكان.',
      ),
      _QA(
        q: 'هل يلزمني الحضور أثناء الانتظار؟',
        a: 'لا، ليس من الضروري الحضور أثناء الانتظار. يمكنك متابعة حالة الطابور من أي مكان عبر التطبيق.',
      ),
      _QA(
        q: 'كيف أعرف متى يحين دوري؟',
        a: 'عندما يحين دورك، ستتلقى اتصالًا هاتفيًا من المطعم أو المقهى لإبلاغك بالتفاصيل اللازمة، بما فيها الوقت المتبقي، لمساعدتك على التخطيط بشكل أفضل.',
      ),
      _QA(
        q: 'هل يمكنني إلغاء الطلب بعد الانضمام؟',
        a: 'نعم، يمكنك إلغاء الطلب في أي وقت بكل سهولة عبر التطبيق.',
      ),
      _QA(
        q: 'ماذا يحدث إذا فاتني دوري؟',
        a: 'في حال فاتك دورك، يتم إخراجك من الطابور تلقائيًا.',
      ),
    ];

    // English content
    final enItems = const [
      _QA(
        q: 'What is the idea behind the In Queue app?',
        a: 'In Queue is an innovative platform that organizes queues between customers and restaurants/cafes. You can join the queue remotely to save time and avoid being physically present.',
      ),
      _QA(
        q: 'Do I have to be present while waiting?',
        a: 'No. You can monitor your queue status from anywhere through the app.',
      ),
      _QA(
        q: 'How do I know when it’s my turn?',
        a: 'When it’s your turn, you’ll receive a phone call from the restaurant/cafe with the necessary details, including remaining time, to help you plan better.',
      ),
      _QA(
        q: 'Can I cancel my order after joining?',
        a: 'Yes, you can cancel at any time directly from the app.',
      ),
      _QA(
        q: 'What happens if I miss my turn?',
        a: 'You will be automatically removed from the queue.',
      ),
    ];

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
            isArabic ? 'الأسئلة الشائعة' : 'FAQ',
            style: const TextStyle(color: Colors.black87, fontFamily: 'Tajawal'),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          children: (isArabic ? arItems : enItems)
              .map((item) => _QAWidget(item: item))
              .toList(),
        ),
      ),
    );
  }
}

class _QA {
  final String q;
  final String a;
  const _QA({required this.q, required this.a});
}

class _QAWidget extends StatelessWidget {
  final _QA item;
  const _QAWidget({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white, // بسيط وواضح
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
          // السؤال
          Text(
            item.q,
            style: const TextStyle(
              fontFamily: 'Tajawal',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          // الإجابة
          Text(
            item.a,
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
