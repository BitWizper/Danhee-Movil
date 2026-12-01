import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/supabase_user.dart';

/// Servicio de autenticación con Supabase
/// Maneja registro, login, logout y gestión de sesiones
class AuthService {
  SupabaseClient get _client => SupabaseConfig.client;

  /// Registrar nuevo usuario
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? phone,
    String? address,
    String? businessName,
    String? location,
    String? specialty,
  }) async {
    // La migración 004 crea los perfiles desde un trigger de auth.users.
    // Esto también funciona cuando Supabase exige confirmar el correo.
    return _client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {
        'name': name.trim(),
        'role': role,
        if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        if (address != null && address.trim().isNotEmpty)
          'address': address.trim(),
        if (role == 'baker') ...{
          'business_name': businessName?.trim() ?? '',
          'location': location?.trim() ?? '',
          'specialty': specialty?.trim() ?? '',
        },
      },
    );
  }

  /// Iniciar sesión
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );
    if (response.user == null) {
      throw const AuthException('Credenciales incorrectas.');
    }
    return response;
  }

  /// Cerrar sesión
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Obtener usuario actual
  User? get currentUser => _client.auth.currentUser;

  /// Obtener perfil completo del usuario desde la tabla users.
  ///
  /// Si la fila de `public.users` no existe (por ejemplo, el trigger 004 no se
  /// aplicó antes de crear la cuenta) o no se puede leer, se construye un
  /// perfil mínimo con los metadatos de Auth para no dejar la sesión "a medias".
  Future<SupabaseUser?> getUserProfile() async {
    final authUser = currentUser;
    if (authUser == null) return null;

    try {
      final response = await _client
          .from(SupabaseConfig.tableUsers)
          .select()
          .eq('id', authUser.id)
          .maybeSingle();
      if (response != null) return SupabaseUser.fromJson(response);
    } catch (e) {
      debugPrint('[DanHee] No se pudo leer public.users: $e');
    }
    return _profileFromAuth(authUser);
  }

  SupabaseUser _profileFromAuth(User authUser) {
    final meta = authUser.userMetadata ?? const <String, dynamic>{};
    final role = meta['role'] == 'baker' ? 'baker' : 'client';
    final now = DateTime.now();
    return SupabaseUser(
      id: authUser.id,
      name: (meta['name'] as String?)?.trim().isNotEmpty == true
          ? (meta['name'] as String).trim()
          : 'Usuario DAN HEE',
      email: authUser.email ?? '',
      role: role,
      phone: meta['phone'] as String?,
      address: meta['address'] as String?,
      createdAt: DateTime.tryParse(authUser.createdAt) ?? now,
      updatedAt: now,
    );
  }

  /// Actualizar perfil de usuario
  Future<SupabaseUser> updateProfile({
    required String userId,
    String? name,
    String? phone,
    String? address,
    String? avatarUrl,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (phone != null) data['phone'] = phone;
    if (address != null) data['address'] = address;
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    data['updated_at'] = DateTime.now().toIso8601String();

    final response = await _client
        .from(SupabaseConfig.tableUsers)
        .update(data)
        .eq('id', userId)
        .select()
        .single();

    return SupabaseUser.fromJson(response);
  }

  /// Escuchar cambios de autenticación
  Stream<AuthState> get authState => _client.auth.onAuthStateChange;

  /// Verificar si el usuario está autenticado
  bool get isAuthenticated => _client.auth.currentUser != null;
}
