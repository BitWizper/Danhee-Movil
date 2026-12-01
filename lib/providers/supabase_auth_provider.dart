import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../backend/config/supabase_config.dart';
import '../backend/services/auth_service.dart';
import '../backend/models/supabase_user.dart';

/// Provider para manejo de autenticación con Supabase
class SupabaseAuthProvider with ChangeNotifier {
  /// Permite inyectar un [AuthService] (por ejemplo en pruebas).
  /// Si no se inyecta, se crea de forma perezosa, de modo que construir el
  /// provider no requiere que Supabase esté inicializado.
  SupabaseAuthProvider({AuthService? authService})
      : _injectedAuthService = authService;

  final AuthService? _injectedAuthService;
  late final AuthService _authService = _injectedAuthService ?? AuthService();

  SupabaseUser? _user;
  bool _isLoading = false;
  String? _errorMessage;

  SupabaseUser? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _user != null;
  bool get isBaker => _user?.isBaker ?? false;
  bool get isClient => _user?.isClient ?? false;

  /// Inicializar sesión desde Supabase
  Future<void> initAuth() async {
    _isLoading = true;
    notifyListeners();

    try {
      if (SupabaseConfig.isAuthenticated) {
        _user = await _authService.getUserProfile();
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Login de usuario
  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.signIn(email: email, password: password);
      _user = await _authService.getUserProfile();
      if (_user == null) {
        await _authService.signOut();
        _errorMessage = 'No se pudo cargar tu perfil. Intenta de nuevo.';
        return false;
      }
      return true;
    } catch (e) {
      _user = null;
      _errorMessage = _loginMessage(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Traduce errores de Supabase Auth a mensajes comprensibles en español.
  String _loginMessage(Object error) {
    if (error is AuthException) {
      final text = '${error.message} ${error.code ?? ''}'.toLowerCase();
      if (text.contains('invalid login') ||
          text.contains('invalid_credentials')) {
        return 'Correo o contraseña incorrectos. Si usas una cuenta de '
            'demostración, ejecuta la migración 007/009 en Supabase.';
      }
      if (text.contains('not confirmed') ||
          text.contains('email_not_confirmed')) {
        return 'Confirma tu correo antes de iniciar sesión.';
      }
      if (text.contains('database error querying schema')) {
        return 'Supabase no pudo leer la cuenta (error de esquema). Ejecuta '
            'la migración 009_fix_demo_accounts.sql.';
      }
      return error.message;
    }
    final text = error.toString();
    if (text.contains('SocketException') ||
        text.contains('ClientException') ||
        text.contains('Failed host lookup')) {
      return 'Sin conexión con Supabase. Revisa tu internet y el SUPABASE_URL.';
    }
    return 'No se pudo iniciar sesión: $text';
  }

  /// Registro unificado (cliente o baker)
  Future<bool> register({
    required String name,
    required String email,
    required String password,
    String? address,
    String? phone,
    String? businessName,
    String? location,
    String? specialty,
    required String role, // 'client' or 'baker'
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _authService.signUp(
        email: email,
        password: password,
        name: name,
        role: role,
        phone: phone,
        address: address,
        businessName: businessName,
        location: location,
        specialty: specialty,
      );

      // Si la confirmación de correo está activa, Supabase aún no entrega
      // una sesión. El usuario podrá iniciar sesión al confirmar su correo.
      _user = response.session != null
          ? await _authService.getUserProfile()
          : null;
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Registro de cliente (método compatible con interfaz existente)
  Future<bool> registerClient({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    return register(
      name: name,
      email: email,
      password: password,
      phone: phone,
      role: 'client',
    );
  }

  /// Registro de repostero (método compatible con interfaz existente)
  Future<bool> registerBaker({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String businessName,
    required String specialty,
    required String location,
    required String businessHours,
  }) async {
    return register(
      name: name,
      email: email,
      password: password,
      phone: phone,
      businessName: businessName,
      location: location,
      specialty: specialty,
      role: 'baker',
    );
  }

  /// Logout
  Future<void> logout() async {
    try {
      await _authService.signOut();
    } catch (e) {
      // Ignorar error en logout
    } finally {
      _user = null;
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Recuperar contraseña
  Future<bool> resetPassword(String email) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await SupabaseConfig.auth.resetPasswordForEmail(email);
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Actualizar perfil
  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? address,
    String? avatarUrl,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        _errorMessage = 'Usuario no autenticado';
        return false;
      }

      _user = await _authService.updateProfile(
        userId: userId,
        name: name,
        phone: phone,
        address: address,
        avatarUrl: avatarUrl,
      );
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Limpiar mensaje de error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
