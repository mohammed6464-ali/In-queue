import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/home_page.dart';
import 'package:flutter_application_in_queue_mac/order_page.dart';
import 'package:flutter_application_in_queue_mac/sittengs_page.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';

class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key, required this.initialIndex});
  final int initialIndex;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    final List<Widget> pages = [
      const HomePage(),
      const OrdersPage(),
      const SettingsPage(),
    ];

    return Directionality(
      textDirection: langProvider.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: Color.fromARGB(255, 251, 250, 249),
        body: pages[_currentIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          selectedItemColor:  Color(0xFF0E3B2E),
          unselectedItemColor: Colors.grey,
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.restaurant),
              label: langProvider.isArabic ? 'الرئيسية' : 'Home',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.receipt),
              label: langProvider.isArabic ? 'الطوابير' : 'Queues',
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.more),
              label: langProvider.isArabic ? 'المزيد' : 'More',
            ),
          ],
        ),
      ),
    );
  }
}