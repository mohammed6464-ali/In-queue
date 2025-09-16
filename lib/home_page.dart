// ignore_for_file: unused_local_variable

import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:flutter_application_in_queue_mac/set_order.dart';
import 'package:url_launcher/url_launcher.dart'; // 👈 مهم لفتح Google Maps

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController searchController = TextEditingController();
  String _query = '';

  Future<String?> _resolveImageUrl(Map<String, dynamic> data) async {
    String? direct = (data['imageUrl'] ?? data['image_url'])?.toString().trim();
    final String? path = (data['storagePath'] as String?)?.trim();

    try {
      if (direct != null && direct.isNotEmpty) {
        if (direct.startsWith('gs://')) {
          return await FirebaseStorage.instance
              .refFromURL(direct)
              .getDownloadURL();
        }
        if (direct.startsWith('http')) return direct;
        return await FirebaseStorage.instance.ref(direct).getDownloadURL();
      }
      if (path != null && path.isNotEmpty) {
        return await FirebaseStorage.instance.ref(path).getDownloadURL();
      }
    } catch (e) {
      print('resolveImageUrl error: $e | direct=$direct | path=$path');
    }
    return null;
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _peopleWord(int n, bool isArabic) {
    if (isArabic) {
      if (n == 0) return 'لا أحد';
      if (n == 1) return '1 شخص';
      if (n == 2) return '2 شخصان';
      if (n >= 3 && n <= 10) return '$n أشخاص';
      return '$n شخصًا';
    } else {
      if (n == 0) return 'No one';
      if (n == 1) return '1 person';
      return '$n people';
    }
  }

  Future<void> _openMaps(String url) async {
  final Uri uri = Uri.parse(url);
  if (await canLaunchUrl(uri)) {
    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication, // 👈 يفتح في Maps لو متاح، أو متصفح
    );
  } else {
    // fallback يفتح جوا WebView لو Maps مش متاح
    await launchUrl(
      uri,
      mode: LaunchMode.inAppWebView,
    );
  }
}


  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);

    final restaurantsStream =
        FirebaseFirestore.instance.collection('restaurants').snapshots();

    final user = FirebaseAuth.instance.currentUser;

    final Stream<DocumentSnapshot<Map<String, dynamic>>>? userStream = user == null
        ? null
        : FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots();

    return Directionality(
      textDirection:
          langProvider.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: const Color.fromARGB(255, 251, 250, 249),
        body: SafeArea(
          child: Column(
            children: [
              // ======================== الهيدر ========================
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    userStream == null
                        ? _HeaderTitle(
                            staticName:
                                langProvider.isArabic ? 'ضيف' : 'Guest',
                            isArabic: langProvider.isArabic,
                          )
                        : StreamBuilder<
                                DocumentSnapshot<Map<String, dynamic>>>(
                            stream: userStream,
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return _HeaderTitle(
                                  staticName: '...',
                                  isArabic: langProvider.isArabic,
                                );
                              }
                              if (snapshot.hasError) {
                                return _HeaderTitle(
                                  staticName: langProvider.isArabic
                                      ? 'خطأ'
                                      : 'Error',
                                  isArabic: langProvider.isArabic,
                                );
                              }
                              final data = snapshot.data?.data();
                              final fullName =
                                  (data?['name'] ?? (langProvider.isArabic ? 'ضيف' : 'Guest')).toString();
                              final firstName = fullName.split(' ').first;
                              final formattedFirstName = firstName.isNotEmpty
                                  ? '${firstName[0].toUpperCase()}${firstName.substring(1)}'
                                  : '';
                              return _HeaderTitle(
                                staticName: formattedFirstName,
                                isArabic: langProvider.isArabic,
                              );
                            },
                          ),
                    Image.asset(
                      'assets/img/in_queue_logo.png',
                      width: 150,
                      height: 150,
                    ),
                  ],
                ),
              ),

              // ======================== البحث ========================
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16.0, vertical: 12),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        onChanged: (v) =>
                            setState(() => _query = v.trim().toLowerCase()),
                        decoration: InputDecoration(
                          hintText: langProvider.isArabic
                              ? 'مقهى، مطعم...'
                              : 'Cafe, Restaurant...',
                          hintStyle: const TextStyle(fontFamily: 'Tajawal'),
                          fillColor: Colors.white,
                          filled: true,
                          contentPadding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () => setState(() =>
                            _query = searchController.text.trim().toLowerCase()),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Color(0xFF0E3B2E),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0),
                          child: Text(
                            langProvider.isArabic ? 'بحث' : 'Search',
                            style: const TextStyle(
                              fontSize: 18,
                              fontFamily: 'Tajawal',
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ======================== قائمة المطاعم ========================
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: restaurantsStream,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snap.hasError) {
                      return Center(
                        child: Text(
                          '${langProvider.isArabic ? 'حدث خطأ في جلب البيانات' : 'Error fetching data'}:\n${snap.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'Tajawal'),
                        ),
                      );
                    }

                    final docs = snap.data?.docs ?? [];

                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          langProvider.isArabic
                              ? 'لا توجد بيانات في مجموعة المطاعم'
                              : 'No data in restaurants collection',
                          style: const TextStyle(
                              fontFamily: 'Tajawal', fontSize: 16),
                        ),
                      );
                    }

                    final filtered = docs.where((d) {
                      final name = (d.data()['name'] ?? '')
                          .toString()
                          .toLowerCase();
                      return _query.isEmpty || name.contains(_query);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          langProvider.isArabic
                              ? 'لا توجد نتائج مطابقة'
                              : 'No matching results',
                          style: const TextStyle(
                              fontFamily: 'Tajawal', fontSize: 16),
                        ),
                      );
                    }

                    filtered.sort((a, b) {
                      final aOpen = (a.data()['isQueueOpen'] ?? true) as bool;
                      final bOpen = (b.data()['isQueueOpen'] ?? true) as bool;
                      if (aOpen == bOpen) return 0;
                      return aOpen ? -1 : 1;
                    });

                    return ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final doc = filtered[i];
                        final data = doc.data();
                        final name = (data['name'] ?? '').toString();
                        final address = (data['address'] ?? '').toString();
                        final mapsUrl = (data['mapsUrl'] ?? '').toString(); // 👈 رابط Google Maps
                        final isQueueOpen =
                            (data['isQueueOpen'] ?? true) as bool? ?? true;

                        final bool isCrowded =
                            (data['isCrowded'] as bool?) ?? false;

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              FutureBuilder<String?>(
                                future: _resolveImageUrl(data),
                                builder: (context, snapUrl) {
                                  final url = snapUrl.data;
                                  final isClosed = !isQueueOpen;

                                  Widget photo = Container(
                                    height: 180,
                                    decoration: BoxDecoration(
                                      color: Colors.black12,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  );

                                  if (snapUrl.connectionState ==
                                      ConnectionState.waiting) {
                                  } else if (url == null || url.isEmpty) {
                                    photo = Container(
                                      height: 180,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.black12,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        langProvider.isArabic
                                            ? 'لا توجد صورة'
                                            : 'No image available',
                                        style: const TextStyle(
                                            fontFamily: 'Tajawal'),
                                      ),
                                    );
                                  } else {
                                    photo = ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Stack(
                                        children: [
                                          Image.network(
                                            url,
                                            height: 180,
                                            width: double.infinity,
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                Container(
                                              height: 180,
                                              alignment: Alignment.center,
                                              color: Colors.black12,
                                              child: Text(
                                                langProvider.isArabic
                                                    ? 'تعذر تحميل الصورة'
                                                    : 'Failed to load image',
                                                style: const TextStyle(
                                                    fontFamily: 'Tajawal'),
                                              ),
                                            ),
                                          ),

                                          if (isClosed)
                                            Container(
                                              height: 180,
                                              width: double.infinity,
                                              color: Colors.black
                                                  .withOpacity(0.45),
                                            ),

                                          if (isClosed)
                                            Positioned(
                                              top: 10,
                                              right: 10,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: Colors.red
                                                      .withOpacity(0.9),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  langProvider.isArabic
                                                      ? 'مغلق الآن'
                                                      : 'Closed Now',
                                                  style: const TextStyle(
                                                    fontFamily: 'Tajawal',
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),

                                          if (isCrowded)
                                            Positioned(
                                              top: 10,
                                              left: 10,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 6),
                                                decoration: BoxDecoration(
                                                  color: Colors.orange
                                                      .withOpacity(0.95),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: Text(
                                                  langProvider.isArabic
                                                      ? 'مزدحم'
                                                      : 'Crowded',
                                                  style: const TextStyle(
                                                    fontFamily: 'Tajawal',
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  }

                                  return GestureDetector(
                                    onTap: () async {
  // ✅ لو في يوزر عامل تسجيل دخول، نقدر نجيب دوره (role)
  String role = 'user';
  final currentUser = FirebaseAuth.instance.currentUser;
  if (currentUser != null) {
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser.uid)
        .get();
    role = userDoc.data()?['role'] ?? 'user';
  }

  // لو هو Admin → ما يخشش
  if (role == 'admin') {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          langProvider.isArabic
              ? 'لا يمكنك الدخول إلى المطعم كمسؤول'
              : 'Admins cannot enter the restaurant',
          style: const TextStyle(fontFamily: 'Tajawal'),
        ),
      ),
    );
    return;
  }

  // لو المطعم مقفول
  if (isClosed) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          langProvider.isArabic
              ? 'المطعم مغلق الآن'
              : 'The restaurant is closed now',
          style: const TextStyle(fontFamily: 'Tajawal'),
        ),
      ),
    );
    return;
  }

  // ✅ يفتح صفحة SetOrder عادي (Guest أو Logged In)
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => SetOrder(
        restaurantId: doc.id,
        restaurantName: name,
        queueLength: 0,
        isQueueOpen: isQueueOpen,
        imageUrl: url ?? "",
      ),
    ),
  );
},

                                    child: photo,
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                              Text(
                                name,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontFamily: 'Tajawal',
                                  fontWeight: FontWeight.bold,
                                  color: isQueueOpen
                                      ? Colors.black
                                      : Colors.black45,
                                ),
                              ),
                              // 👇 العنوان + زر الخرائط
                              if (address.isNotEmpty || mapsUrl.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(Icons.location_on,
                                          size: 16, color: Colors.redAccent),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          address,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontFamily: 'Tajawal',
                                            color: Colors.grey[700],
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (mapsUrl.isNotEmpty)
                                        IconButton(
                                          icon: const Icon(Icons.map,
                                              color: Colors.blue),
                                          tooltip: 'افتح في خرائط جوجل',
                                          onPressed: () => _openMaps(mapsUrl),
                                        ),
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 4),
                              StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('restaurants')
                                    .doc(doc.id)
                                    .collection('members')
                                    .snapshots(),
                                builder: (context, membersSnap) {
                                  if (!membersSnap.hasData) {
                                    return Text(
                                      langProvider.isArabic
                                          ? 'عدد الأشخاص في الطابور: ...'
                                          : 'People in queue: ...',
                                      style: const TextStyle(
                                        fontFamily: 'Tajawal',
                                        fontSize: 14,
                                      ),
                                    );
                                  }
                                  final realQueueLength =
                                      membersSnap.data!.docs.length;
                                  return Text(
                                    '${langProvider.isArabic ? 'عدد الأشخاص في الطابور' : 'People in queue'}: ${_peopleWord(realQueueLength, langProvider.isArabic)}',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontFamily: 'Tajawal',
                                      fontWeight: FontWeight.w500,
                                      color: isQueueOpen
                                          ? Colors.black87
                                          : Colors.black45,
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderTitle extends StatelessWidget {
  final String staticName;
  final bool isArabic;
  const _HeaderTitle({required this.staticName, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isArabic ? 'حياك' : 'Welcome',
          style: const TextStyle(
            fontSize: 30,
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(207, 48, 47, 47),
          ),
        ),
        Text(
          staticName,
          style: const TextStyle(
            fontSize: 27,
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.bold,
            color: Color.fromARGB(137, 47, 44, 44),
          ),
        ),
      ],
    );
  }
}
