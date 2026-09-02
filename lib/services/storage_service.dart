import 'package:firebase_storage/firebase_storage.dart';

/// Resolves image URLs from Firestore data (direct URL, gs://, or storage path).
/// Uses an in-memory cache to avoid duplicate storage API calls.
class StorageService {
  StorageService._();
  static final StorageService _instance = StorageService._();
  static StorageService get instance => _instance;

  final Map<String, String?> _urlCache = {};
  static const int _maxCacheSize = 100;

  Future<String?> resolveImageUrl(Map<String, dynamic> data) async {
    final direct = (data['imageUrl'] ?? data['image_url'])?.toString().trim();
    final path = (data['storagePath'] as String?)?.trim();

    final cacheKey = direct ?? path ?? '';
    if (cacheKey.isNotEmpty && _urlCache.containsKey(cacheKey)) {
      return _urlCache[cacheKey];
    }

    try {
      String? url;
      if (direct != null && direct.isNotEmpty) {
        if (direct.startsWith('gs://')) {
          url = await FirebaseStorage.instance
              .refFromURL(direct)
              .getDownloadURL();
        } else if (direct.startsWith('http')) {
          url = direct;
        } else {
          url = await FirebaseStorage.instance.ref(direct).getDownloadURL();
        }
      } else if (path != null && path.isNotEmpty) {
        url = await FirebaseStorage.instance.ref(path).getDownloadURL();
      }

      if (cacheKey.isNotEmpty && url != null) {
        if (_urlCache.length >= _maxCacheSize) {
          final keyToRemove = _urlCache.keys.first;
          _urlCache.remove(keyToRemove);
        }
        _urlCache[cacheKey] = url;
      }
      return url;
    } catch (e) {
      return null;
    }
  }
}
