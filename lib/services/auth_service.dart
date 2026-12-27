import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_model.dart';

class AuthResult {
  final bool success;
  final String message;
  final UserModel? user;

  const AuthResult({
    required this.success,
    required this.message,
    this.user,
  });
}

class AuthService {
  SupabaseClient get _client => Supabase.instance.client;

  // --- VALIDASI INPUT ---
  static String? validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama lengkap wajib diisi.';
    if (text.length < 2) return 'Nama minimal 2 karakter.';
    return null;
  }

  static String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Email wajib diisi.';
    final pattern = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!pattern.hasMatch(text)) return 'Format email tidak valid.';
    return null;
  }

  static String? validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Password wajib diisi.';
    if (text.length < 6) return 'Password minimal 6 karakter.';
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Konfirmasi password wajib diisi.';
    if (value != password) return 'Password tidak sama.';
    return null;
  }

  String _fallbackName(User user) {
    final metaName = user.userMetadata?['name']?.toString().trim() ?? '';
    if (metaName.isNotEmpty) return metaName;
    final email = user.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return 'User';
  }

  String _translateAuthError(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials')) {
      return 'Email atau password salah.';
    }
    if (lower.contains('user already registered')) {
      return 'Email sudah terdaftar. Silakan login.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum diverifikasi. Matikan "Confirm email" di Supabase.';
    }
    if (lower.contains('password should be at least')) {
      return 'Password minimal 6 karakter.';
    }
    return rawMessage;
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    try {
      final response = await _client.auth.signUp(
        email: cleanEmail,
        password: password,
        data: {'name': cleanName},
      );

      final authUser = response.user;
      if (authUser == null) {
        return const AuthResult(
          success: false,
          message: 'Registrasi gagal. Silakan coba lagi.',
        );
      }

      if (response.session == null) {
        return const AuthResult(
          success: false,
          message:
              'Akun dibuat, tapi butuh verifikasi email. Matikan "Confirm email" di Supabase dulu.',
        );
      }

      final newUser = UserModel(
        id: authUser.id,
        name: cleanName,
        email: authUser.email ?? cleanEmail,
      );

      return AuthResult(
        success: true,
        message: 'Registrasi berhasil! Selamat datang, $cleanName.',
        user: newUser,
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _translateAuthError(e.message),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Gagal terhubung ke server: $e',
      );
    }
  }

  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();

    try {
      final response = await _client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );

      final authUser = response.user;
      if (authUser == null) {
        return const AuthResult(
          success: false,
          message: 'Login gagal. Periksa email dan passwordmu.',
        );
      }

      final profile = await getCurrentUser();
      return AuthResult(
        success: true,
        message: 'Login berhasil!',
        user: profile ??
            UserModel(
              id: authUser.id,
              name: _fallbackName(authUser),
              email: authUser.email ?? cleanEmail,
            ),
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _translateAuthError(e.message),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Gagal terhubung ke server: $e',
      );
    }
  }

  Future<UserModel?> getCurrentUser() async {
    final authUser = _client.auth.currentUser;
    if (authUser == null) return null;

    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', authUser.id)
          .maybeSingle();

      if (data != null) {
        return UserModel.fromMap(data, email: authUser.email ?? '');
      }
    } catch (_) {
      // Fallback ke metadata Auth jika baris profil belum terbaca
    }

    return UserModel(
      id: authUser.id,
      name: _fallbackName(authUser),
      email: authUser.email ?? '',
    );
  }

  Future<UserModel?> updateProfile({
    String? name,
    String? skinType,
    int? confidence,
  }) async {
    final authUser = _client.auth.currentUser;
    if (authUser == null) return null;

    final current = await getCurrentUser();
    final updatedName = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : (current != null && current.name.isNotEmpty
            ? current.name
            : _fallbackName(authUser));
    final updatedSkinType = skinType ?? current?.skinType ?? '';
    final updatedConfidence = confidence ?? current?.confidence ?? 0;

    final data = await _client
        .from('profiles')
        .upsert({
          'id': authUser.id,
          'name': updatedName,
          'skin_type': updatedSkinType,
          'confidence': updatedConfidence,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .select()
        .single();

    return UserModel.fromMap(data, email: authUser.email ?? '');
  }

  Future<void> logout() async {
    await _client.auth.signOut();
  }
}