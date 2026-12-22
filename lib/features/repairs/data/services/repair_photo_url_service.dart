import 'package:supabase_flutter/supabase_flutter.dart';

class _CachedSignedUrl {
  final String url;
  final DateTime expiresAt;

  const _CachedSignedUrl({required this.url, required this.expiresAt});

  bool get isValid => DateTime.now().isBefore(expiresAt);
}

class RepairPhotoUrlService {
  static const String bucketId = 'repair-photos';
  static const int signedUrlExpirySeconds = 3600;
  static const Duration _cacheTtl = Duration(minutes: 50);

  static const List<String> _bucketPathMarkers = [
    '/storage/v1/object/public/$bucketId/',
    '/storage/v1/object/sign/$bucketId/',
    '/storage/v1/object/authenticated/$bucketId/',
  ];

  static final RegExp _windowsDriveRegex = RegExp(r'^[A-Za-z]:[\\/]');

  static final RepairPhotoUrlService instance = RepairPhotoUrlService();

  final SupabaseClient? _client;
  final Map<String, _CachedSignedUrl> _cache = {};

  RepairPhotoUrlService({SupabaseClient? client}) : _client = client;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Extracts a Supabase Storage object path for the `repair-photos` bucket.
  ///
  /// Accepts:
  /// - Private object paths such as `tenant-id/ticket-id/file.jpg`
  /// - Legacy Supabase public/signed/authenticated URLs for `repair-photos`
  ///
  /// Returns `null` for local filesystem paths, transient web keys, or URLs
  /// that do not point to the `repair-photos` bucket.
  static String? extractStorageObjectPath(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty || trimmed.startsWith('web-photo:')) {
      return null;
    }

    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return null;

      final path = uri.path;
      for (final marker in _bucketPathMarkers) {
        final markerIndex = path.indexOf(marker);
        if (markerIndex == -1) continue;

        final rawObjectPath = path.substring(markerIndex + marker.length);
        final decoded = Uri.decodeComponent(
          rawObjectPath,
        ).replaceFirst(RegExp(r'^/+'), '');
        return decoded.isEmpty ? null : decoded;
      }
      return null;
    }

    if (trimmed.startsWith('/') ||
        trimmed.startsWith(r'\') ||
        trimmed.startsWith('file://') ||
        _windowsDriveRegex.hasMatch(trimmed) ||
        trimmed.contains(r'\')) {
      return null;
    }

    if (!trimmed.contains('/')) {
      return null;
    }

    return trimmed;
  }

  /// Returns `true` when [rawPath] represents an already-uploaded remote
  /// reference (storage object path or HTTP/HTTPS URL), and `false` for local
  /// device files or transient `web-photo:` keys.
  static bool isUploadedReference(String rawPath) {
    final trimmed = rawPath.trim();
    if (trimmed.isEmpty || trimmed.startsWith('web-photo:')) {
      return false;
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return true;
    }
    return extractStorageObjectPath(trimmed) != null;
  }

  String? peekCachedUrl(String rawPath) {
    final objectPath = extractStorageObjectPath(rawPath);
    if (objectPath == null) {
      final trimmed = rawPath.trim();
      return (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
          ? trimmed
          : null;
    }
    final cached = _cache[objectPath];
    if (cached != null && cached.isValid) {
      return cached.url;
    }
    return null;
  }

  Future<String?> resolveUrl(String rawPath) async {
    final objectPath = extractStorageObjectPath(rawPath);
    if (objectPath == null) {
      final trimmed = rawPath.trim();
      return (trimmed.startsWith('http://') || trimmed.startsWith('https://'))
          ? trimmed
          : null;
    }

    final cached = _cache[objectPath];
    if (cached != null && cached.isValid) {
      return cached.url;
    }

    try {
      final signedUrl = await _supabase.storage
          .from(bucketId)
          .createSignedUrl(objectPath, signedUrlExpirySeconds);
      _cache[objectPath] = _CachedSignedUrl(
        url: signedUrl,
        expiresAt: DateTime.now().add(_cacheTtl),
      );
      return signedUrl;
    } catch (_) {
      return null;
    }
  }
}

