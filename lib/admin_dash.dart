import 'package:flutter/material.dart';
import 'package:flutter_application_in_queue_mac/admin_add_resturant.dart';
import 'package:flutter_application_in_queue_mac/home_page.dart';
import 'package:flutter_application_in_queue_mac/list_of_rest.dart';


class adminNavigationPage extends StatefulWidget {
  const adminNavigationPage({super.key});

  @override
  State<adminNavigationPage> createState() => _adminNavigationPageState();
}

class _adminNavigationPageState extends State<adminNavigationPage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomePage(),
    const AddRestaurantPage(),
    const ListOfRest(),
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Color.fromARGB(255, 251, 250, 249),
        body: _pages[_currentIndex],
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) => setState(() => _currentIndex = index),
          selectedItemColor: Color(0xFF0E3B2E),
          unselectedItemColor: Colors.grey,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.restaurant),
              label: 'الرئيسية',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.add),
              label: 'إضافة مطعم',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.edit), label: 'تعديل المطاعم'),
          ],
        ),
      ),
    );
  }
}
