import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/home_page.dart';
import 'package:flutter_application_in_queue_mac/order_page.dart';
import 'package:flutter_application_in_queue_mac/sittengs_page.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFFCFBF5);
const _inactive = Color(0xFF9E9E9E);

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
    final isArabic = langProvider.isArabic;

    final List<Widget> pages = [
      const HomePage(),
      const OrdersPage(),
      const SettingsPage(),
    ];

    final labels = isArabic
        ? ['الرئيسية', 'الطوابير', 'المزيد']
        : ['Home', 'Queues', 'More'];
    final icons = [
      Icons.home_rounded,
      Icons.format_list_numbered_rounded,
      Icons.more_horiz_rounded,
    ];

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: pages[_currentIndex],
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: List.generate(3, (index) {
                  final isActive = _currentIndex == index;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _currentIndex = index),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: EdgeInsets.symmetric(
                          vertical: isActive ? 5 : 4,
                          horizontal: isActive ? 8 : 2,
                        ),
                        decoration: BoxDecoration(
                          color: isActive ? _primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icons[index],
                              color: isActive ? Colors.white : _inactive,
                              size: 18,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              labels[index],
                              style: TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 10,
                                fontWeight:
                                    isActive ? FontWeight.bold : FontWeight.w500,
                                color: isActive ? Colors.white : _inactive,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
