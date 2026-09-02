// ignore_for_file: unused_local_variable

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_in_queue_mac/language_provider.dart';
import 'package:flutter_application_in_queue_mac/set_order.dart';
import 'package:flutter_application_in_queue_mac/services/auth_service.dart';
import 'package:flutter_application_in_queue_mac/services/storage_service.dart';
import 'package:flutter_application_in_queue_mac/repositories/restaurant_repository.dart';
import 'package:flutter_application_in_queue_mac/repositories/user_repository.dart';
import 'package:flutter_application_in_queue_mac/repositories/queue_repository.dart';
import 'package:flutter_application_in_queue_mac/notifications_page.dart';
import 'package:url_launcher/url_launcher.dart';

const _primary = Color(0xFF0E3B2E);
const _background = Color(0xFFFCFBF5);
const _textSecondary = Color(0xFF707070);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController searchController = TextEditingController();
  String _query = '';
  bool _openOnly = false;
  final Set<String> _favoriteIds = {};

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openMaps(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await launchUrl(uri, mode: LaunchMode.inAppWebView);
    }
  }

  void _showFilterSheet(bool isArabic) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isArabic ? 'تصفية النتائج' : 'Filter results',
                    style: const TextStyle(
                      fontFamily: 'Tajawal',
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isArabic ? 'المطاعم المفتوحة فقط' : 'Open restaurants only',
                      style: const TextStyle(fontFamily: 'Tajawal'),
                    ),
                    value: _openOnly,
                    activeTrackColor: _primary,
                    onChanged: (v) {
                      setModalState(() => _openOnly = v);
                      setState(() => _openOnly = v);
                    },
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(
                        isArabic ? 'تم' : 'Done',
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
          },
        );
      },
    );
  }

  Future<void> _onRestaurantTap({
    required BuildContext context,
    required bool isArabic,
    required String docId,
    required String name,
    required bool isQueueOpen,
    required String? imageUrl,
  }) async {
    String role = 'user';
    final currentUser = AuthService.instance.currentUser;
    if (currentUser != null) {
      final userDoc = await UserRepository.instance.getUser(currentUser.uid);
      role = userDoc.data()?['role'] ?? 'user';
    }

    if (role == 'admin') {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'لا يمكنك الدخول إلى المطعم كمسؤول'
                : 'Admins cannot enter the restaurant',
            style: const TextStyle(fontFamily: 'Tajawal'),
          ),
        ),
      );
      return;
    }

    if (!isQueueOpen) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic ? 'المطعم مغلق الآن' : 'The restaurant is closed now',
            style: const TextStyle(fontFamily: 'Tajawal'),
          ),
        ),
      );
      return;
    }

    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SetOrder(
          restaurantId: docId,
          restaurantName: name,
          queueLength: 0,
          isQueueOpen: isQueueOpen,
          imageUrl: imageUrl ?? '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final langProvider = Provider.of<LanguageProvider>(context);
    final isArabic = langProvider.isArabic;
    final user = AuthService.instance.currentUser;
    final restaurantsStream = RestaurantRepository.instance.watchRestaurants();
    final userStream = UserRepository.instance.watchUser(user?.uid);

    return Directionality(
      textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: _background,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const NotificationsPage(),
                          ),
                        );
                      },
                      child: StreamBuilder<int>(
                        stream: watchUnreadNotificationsCount(),
                        builder: (context, badgeSnap) {
                          final unread = badgeSnap.data ?? 0;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(
                                Icons.notifications_none_rounded,
                                size: 30,
                                color: _primary,
                              ),
                              if (unread > 0)
                                Positioned(
                                  top: -2,
                                  right: -2,
                                  child: Container(
                                    width: 18,
                                    height: 18,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: _primary,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      unread > 9 ? '9+' : '$unread',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    const Spacer(),
                    Image.asset(
                      'assets/img/in_queue_logo.png',
                      width: 56,
                      height: 56,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: userStream == null
                    ? _HomeGreeting(
                        name: isArabic ? 'ضيف' : 'Guest',
                        isArabic: isArabic,
                      )
                    : StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: userStream,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                              ConnectionState.waiting) {
                            return _HomeGreeting(
                              name: '...',
                              isArabic: isArabic,
                            );
                          }
                          if (snapshot.hasError) {
                            return _HomeGreeting(
                              name: isArabic ? 'خطأ' : 'Error',
                              isArabic: isArabic,
                            );
                          }
                          final data = snapshot.data?.data();
                          final fullName = (data?['name'] ??
                                  (isArabic ? 'ضيف' : 'Guest'))
                              .toString();
                          final firstName = fullName.split(' ').first;
                          final formattedFirstName = firstName.isNotEmpty
                              ? '${firstName[0].toUpperCase()}${firstName.substring(1)}'
                              : (isArabic ? 'ضيف' : 'Guest');
                          return _HomeGreeting(
                            name: formattedFirstName,
                            isArabic: isArabic,
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    children: [
                      Material(
                        color: _primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => _showFilterSheet(isArabic),
                          child: const SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              Icons.tune_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: searchController,
                          onChanged: (v) =>
                              setState(() => _query = v.trim().toLowerCase()),
                          style: const TextStyle(fontFamily: 'Tajawal'),
                          textDirection:
                              isArabic ? TextDirection.rtl : TextDirection.ltr,
                          decoration: InputDecoration(
                            hintText: isArabic
                                ? 'ابحث عن مطعم أو مطبخ...'
                                : 'Search for a restaurant or cuisine...',
                            hintStyle: const TextStyle(
                              fontFamily: 'Tajawal',
                              color: _textSecondary,
                              fontSize: 14,
                            ),
                            fillColor: Colors.white,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 16,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide:
                                  BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide:
                                  BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(color: _primary),
                            ),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: _textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                child: Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 20,
                      color: _primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isArabic ? 'المطاعم القريبة' : 'Nearby Restaurants',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: restaurantsStream,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(color: _primary),
                      );
                    }

                    if (snap.hasError) {
                      return Center(
                        child: Text(
                          '${isArabic ? 'حدث خطأ في جلب البيانات' : 'Error fetching data'}:\n${snap.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontFamily: 'Tajawal'),
                        ),
                      );
                    }

                    final docs = snap.data?.docs ?? [];

                    if (docs.isEmpty) {
                      return Center(
                        child: Text(
                          isArabic
                              ? 'لا توجد بيانات في مجموعة المطاعم'
                              : 'No data in restaurants collection',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 16,
                          ),
                        ),
                      );
                    }

                    var filtered = docs.where((d) {
                      final name =
                          (d.data()['name'] ?? '').toString().toLowerCase();
                      final matchesSearch =
                          _query.isEmpty || name.contains(_query);
                      if (!matchesSearch) return false;
                      if (_openOnly) {
                        final isOpen =
                            (d.data()['isQueueOpen'] ?? true) as bool;
                        if (!isOpen) return false;
                      }
                      return true;
                    }).toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Text(
                          isArabic
                              ? 'لا توجد نتائج مطابقة'
                              : 'No matching results',
                          style: const TextStyle(
                            fontFamily: 'Tajawal',
                            fontSize: 16,
                          ),
                        ),
                      );
                    }

                    filtered.sort((a, b) {
                      final aOpen = (a.data()['isQueueOpen'] ?? true) as bool;
                      final bOpen = (b.data()['isQueueOpen'] ?? true) as bool;
                      if (aOpen == bOpen) return 0;
                      return aOpen ? -1 : 1;
                    });

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        const gap = 6.0;
                        const visibleCards = 3;
                        final cardHeight =
                            (constraints.maxHeight - gap * (visibleCards - 1)) /
                                visibleCards;

                        return ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: gap),
                          itemBuilder: (context, i) {
                            final doc = filtered[i];
                            final data = doc.data();
                            final name = (data['name'] ?? '').toString();
                            final address = (data['address'] ?? '').toString();
                            final mapsUrl = (data['mapsUrl'] ?? '').toString();
                            final isQueueOpen =
                                (data['isQueueOpen'] ?? true) as bool? ?? true;
                            final isCrowded =
                                (data['isCrowded'] as bool?) ?? false;
                            final isFavorite = _favoriteIds.contains(doc.id);

                            return SizedBox(
                              height: cardHeight,
                              child: _RestaurantCard(
                                data: data,
                                docId: doc.id,
                                name: name,
                                address: address,
                                mapsUrl: mapsUrl,
                                isQueueOpen: isQueueOpen,
                                isCrowded: isCrowded,
                                isFavorite: isFavorite,
                                isArabic: isArabic,
                                onFavoriteToggle: () {
                                  setState(() {
                                    if (isFavorite) {
                                      _favoriteIds.remove(doc.id);
                                    } else {
                                      _favoriteIds.add(doc.id);
                                    }
                                  });
                                },
                                onOpenMaps: mapsUrl.isNotEmpty
                                    ? () => _openMaps(mapsUrl)
                                    : null,
                                onTap: (imageUrl) => _onRestaurantTap(
                                  context: context,
                                  isArabic: isArabic,
                                  docId: doc.id,
                                  name: name,
                                  isQueueOpen: isQueueOpen,
                                  imageUrl: imageUrl,
                                ),
                              ),
                            );
                          },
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

class _HomeGreeting extends StatelessWidget {
  final String name;
  final bool isArabic;

  const _HomeGreeting({required this.name, required this.isArabic});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${isArabic ? 'حياك' : 'Welcome'} $name',
          style: const TextStyle(
            fontSize: 22,
            fontFamily: 'Tajawal',
            fontWeight: FontWeight.bold,
            color: _primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isArabic
              ? 'اكتشف المطاعم و انضم إلى الطابور بسهولة'
              : 'Discover restaurants and join the queue easily',
          style: const TextStyle(
            fontSize: 14,
            fontFamily: 'Tajawal',
            color: _textSecondary,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _RestaurantCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String docId;
  final String name;
  final String address;
  final String mapsUrl;
  final bool isQueueOpen;
  final bool isCrowded;
  final bool isFavorite;
  final bool isArabic;
  final VoidCallback onFavoriteToggle;
  final VoidCallback? onOpenMaps;
  final void Function(String? imageUrl) onTap;

  const _RestaurantCard({
    required this.data,
    required this.docId,
    required this.name,
    required this.address,
    required this.mapsUrl,
    required this.isQueueOpen,
    required this.isCrowded,
    required this.isFavorite,
    required this.isArabic,
    required this.onFavoriteToggle,
    required this.onOpenMaps,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isClosed = !isQueueOpen;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: FutureBuilder<String?>(
              future: StorageService.instance.resolveImageUrl(data),
              builder: (context, snapUrl) {
                final url = snapUrl.data;

                Widget imageContent;
                if (snapUrl.connectionState == ConnectionState.waiting) {
                  imageContent = Container(
                    color: Colors.grey.shade200,
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: _primary,
                        ),
                      ),
                    ),
                  );
                } else if (url == null || url.isEmpty) {
                  imageContent = Container(
                    color: Colors.grey.shade200,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.storefront_outlined,
                      color: Colors.grey.shade500,
                      size: 28,
                    ),
                  );
                } else {
                  imageContent = Image.network(
                    url,
                    width: double.infinity,
                    height: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.grey.shade200,
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.broken_image_outlined,
                        color: Colors.grey.shade500,
                        size: 28,
                      ),
                    ),
                  );
                }

                return GestureDetector(
                  onTap: () => onTap(url),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (isClosed)
                        ColorFiltered(
                          colorFilter: ColorFilter.mode(
                            Colors.black.withValues(alpha: 0.35),
                            BlendMode.darken,
                          ),
                          child: imageContent,
                        )
                      else
                        imageContent,
                      Positioned(
                        top: 8,
                        left: 8,
                        child: GestureDetector(
                          onTap: onFavoriteToggle,
                          child: Icon(
                            isFavorite
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: isFavorite ? Colors.red : Colors.white,
                            size: 22,
                            shadows: const [
                              Shadow(blurRadius: 4, color: Colors.black45),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isClosed ? Colors.red.shade700 : _primary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            isClosed
                                ? (isArabic ? 'مغلق' : 'Closed')
                                : (isArabic ? 'مفتوح' : 'Open'),
                            style: const TextStyle(
                              fontFamily: 'Tajawal',
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      if (isCrowded && !isClosed)
                        Positioned(
                          top: 8,
                          right: 68,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade700,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              isArabic ? 'مزدحم' : 'Crowded',
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: TextStyle(
                          fontSize: 14,
                          fontFamily: 'Tajawal',
                          fontWeight: FontWeight.bold,
                          color: isQueueOpen ? Colors.black87 : Colors.black45,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream:
                          QueueRepository.instance.watchMembersCount(docId),
                      builder: (context, membersSnap) {
                        if (membersSnap.connectionState ==
                            ConnectionState.waiting) {
                          return const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _primary,
                            ),
                          );
                        }

                        if (membersSnap.hasError) {
                          return const Icon(
                            Icons.error_outline,
                            size: 16,
                            color: Colors.red,
                          );
                        }

                        final count = QueueRepository.queuePartyCount(
                          membersSnap.data,
                        );

                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$count',
                              style: const TextStyle(
                                fontFamily: 'Tajawal',
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: _primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.people_outline,
                              size: 16,
                              color: _primary,
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: _textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: GestureDetector(
                              onTap: onOpenMaps,
                              child: Text(
                                address.isNotEmpty
                                    ? address
                                    : (isArabic ? 'لا يوجد عنوان' : 'No address'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'Tajawal',
                                  color: _textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      isArabic ? 'في الطابور' : 'In queue',
                      style: const TextStyle(
                        fontFamily: 'Tajawal',
                        fontSize: 11,
                        color: _textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
