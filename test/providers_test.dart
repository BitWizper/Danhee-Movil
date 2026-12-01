import 'package:danhee_movil/backend/services/auth_service.dart';
import 'package:danhee_movil/models/cake.dart';
import 'package:danhee_movil/providers/cart_provider.dart';
import 'package:danhee_movil/providers/supabase_auth_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthResponse;

/// AuthService falso: el inicio de sesión siempre falla, sin tocar Supabase.
class _FailingAuthService implements AuthService {
  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    throw Exception('Credenciales inválidas');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('auth provider surfaces failed credentials and resets loading', () async {
    final provider = SupabaseAuthProvider(authService: _FailingAuthService());

    final authenticated = await provider.login(
      'cliente@danhee.test',
      'wrong-password',
    );

    expect(authenticated, isFalse);
    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNotNull);
    expect(provider.isAuthenticated, isFalse);
  });

  test('cart provider adds a cake and updates total state', () async {
    final provider = CartProvider();
    final cake = Cake(
      id: 'provider-cake',
      name: 'Prueba',
      description: '',
      price: 180,
      categoryId: 'birthday',
      bakerId: 'baker-test',
    );

    expect(await provider.addToCart(cake, quantity: 2), isTrue);
    expect(provider.itemCount, 2);
    expect(provider.total, 360);
    expect(provider.errorMessage, isNull);
  });
}
