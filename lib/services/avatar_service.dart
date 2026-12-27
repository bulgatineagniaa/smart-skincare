import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AvatarService {
  static const String _bucketName = 'avatars';
  static const int _maxFileSizeBytes = 5 * 1024 * 1024; // 5 MB

  SupabaseClient get _client => Supabase.instance.client;
  final ImagePicker _picker = ImagePicker();
  bool _isPicking = false;

  String? get _userId => _client.auth.currentUser?.id;

  Future<String?> getAvatarUrl() async {
    final userId = _userId;
    if (userId == null) return null;

    final row = await _client
        .from('profiles')
        .select('avatar_url')
        .eq('id', userId)
        .maybeSingle();

    final url = row?['avatar_url']?.toString().trim();
    return (url != null && url.isNotEmpty) ? url : null;
  }

  /// Memilih foto dari kamera/galeri, unggah ke storage, lalu simpan URL ke profiles.
  /// Mengembalikan null jika user membatalkan pemilihan atau sedang ada picker aktif.
  Future<String?> pickAndUploadAvatar(ImageSource source) async {
    final userId = _userId;
    if (userId == null) {
      throw Exception('Sesi login tidak ditemukan. Silakan login ulang.');
    }

    if (_isPicking) return null;
    _isPicking = true;

    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
        requestFullMetadata: false,
      );

      if (picked == null) return null;
      return await _uploadXFile(userId, picked);
    } on PlatformException catch (e) {
      if (e.code == 'already_active') return null;
      if (e.code == 'camera_access_denied') {
        throw Exception(
          'Izin kamera ditolak. Aktifkan izin kamera di Pengaturan HP lalu coba lagi.',
        );
      }
      if (e.code == 'photo_access_denied') {
        throw Exception(
          'Izin akses galeri ditolak. Aktifkan izin foto di Pengaturan HP lalu coba lagi.',
        );
      }
      if (e.code == 'no_available_camera') {
        throw Exception('Kamera tidak tersedia di perangkat ini.');
      }
      final label = source == ImageSource.camera ? 'kamera' : 'galeri';
      throw Exception('Gagal membuka $label: ${e.message ?? e.code}');
    } finally {
      _isPicking = false;
    }
  }

  /// Memulihkan foto kamera jika Android menutup sementara aplikasi saat RAM penuh.
  Future<String?> recoverLostAvatarUpload() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final userId = _userId;
    if (userId == null) return null;

    final response = await _picker.retrieveLostData();
    if (response.isEmpty || response.file == null) return null;

    return _uploadXFile(userId, response.file!);
  }

  Future<String> _uploadXFile(String userId, XFile picked) async {
    final bytes = await picked.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('File gambar tidak terbaca.');
    }
    if (bytes.length > _maxFileSizeBytes) {
      throw Exception('Ukuran foto maksimal 5 MB.');
    }

    final fileFormat = _detectImageFormat(picked, bytes);
    final fileName = 'avatar.${fileFormat.extension}';
    final storagePath = '$userId/$fileName';

    await _client.storage.from(_bucketName).uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: fileFormat.mimeType,
            upsert: true,
          ),
        );

    final baseUrl = _client.storage.from(_bucketName).getPublicUrl(storagePath);
    final versionedUrl =
        '$baseUrl?v=${DateTime.now().millisecondsSinceEpoch}';

    await _client
        .from('profiles')
        .update({'avatar_url': versionedUrl})
        .eq('id', userId);

    // Bersihkan file avatar lama bila format ekstensinya berubah
    try {
      final files = await _client.storage.from(_bucketName).list(path: userId);
      final stalePaths = files
          .where((file) => file.name != fileName)
          .map((file) => '$userId/${file.name}')
          .toList();
      if (stalePaths.isNotEmpty) {
        await _client.storage.from(_bucketName).remove(stalePaths);
      }
    } catch (_) {
      // Abaikan jika gagal menghapus file lama
    }

    return versionedUrl;
  }

  Future<void> removeAvatar() async {
    final userId = _userId;
    if (userId == null) return;

    await _client
        .from('profiles')
        .update({'avatar_url': null})
        .eq('id', userId);

    try {
      final files = await _client.storage.from(_bucketName).list(path: userId);
      if (files.isNotEmpty) {
        final paths = files.map((file) => '$userId/${file.name}').toList();
        await _client.storage.from(_bucketName).remove(paths);
      }
    } catch (_) {
      // Abaikan jika file sudah tidak ada di bucket storage
    }
  }

  ({String extension, String mimeType}) _detectImageFormat(
    XFile file,
    Uint8List bytes,
  ) {
    // 1. Cek signature bytes asli gambar
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return (extension: 'jpg', mimeType: 'image/jpeg');
    }
    if (bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return (extension: 'png', mimeType: 'image/png');
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return (extension: 'webp', mimeType: 'image/webp');
    }

    // 2. Fallback ke MIME / nama file
    final mime = (file.mimeType ?? '').toLowerCase();
    final name = file.name.toLowerCase();
    if (mime.contains('png') || name.endsWith('.png')) {
      return (extension: 'png', mimeType: 'image/png');
    }
    if (mime.contains('webp') || name.endsWith('.webp')) {
      return (extension: 'webp', mimeType: 'image/webp');
    }
    if (mime.contains('heic') || name.endsWith('.heic')) {
      return (extension: 'heic', mimeType: 'image/heic');
    }
    if (mime.contains('heif') || name.endsWith('.heif')) {
      return (extension: 'heif', mimeType: 'image/heif');
    }
    return (extension: 'jpg', mimeType: 'image/jpeg');
  }
}