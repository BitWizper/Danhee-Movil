import 'package:danhee_movil/backend/models/supabase_user.dart';
import 'package:danhee_movil/backend/services/commerce_service.dart';
import 'package:danhee_movil/config/routes.dart';
import 'package:danhee_movil/main.dart';
import 'package:danhee_movil/providers/supabase_auth_provider.dart';
import 'package:danhee_movil/screens/explore/explore_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provider/provider.dart';

import '../test/fake_commerce_service.dart';

/// Autenticación simulada: no requiere red ni credenciales reales de Supabase.
class _FakeAuthProvider extends SupabaseAuthProvider {
  SupabaseUser? _fakeUser;

  @override
  SupabaseUser? get user => _fakeUser;

  @override
  bool get isAuthenticated => _fakeUser != null;

  @override
  bool get isBaker => _fakeUser?.isBaker ?? false;

  @override
  bool get isClient => _fakeUser?.isClient ?? false;

  @override
  Future<bool> login(String email, String password) async {
    _fakeUser = SupabaseUser(
      id: 'client-integration',
      name: 'Cliente Demo',
      email: email,
      role: 'client',
      createdAt: DateTime(2026, 1, 1),
      updatedAt: DateTime(2026, 1, 1),
    );
    notifyListeners();
    return true;
  }

  @override
  Future<void> logout() async {
    _fakeUser = null;
    notifyListeners();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('client logs in, browses the catalog and opens the cart', (
    tester,
  ) async {
    final authProvider = _FakeAuthProvider();
    final router = createGoRouter(authProvider);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SupabaseAuthProvider>.value(
            value: authProvider,
          ),
          Provider<CommerceService>.value(
            value: FakeCommerceService(
              cakes: [sampleCake(name: 'Chocolate Intenso')],
            ),
          ),
        ],
        child: DanheeApp(router: router),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    // 1) Inicio de sesión
    router.go('/login');
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'cliente@danhee.test',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Demo#2026Dan');
    await tester.tap(find.text('Iniciar Sesión'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(authProvider.isClient, isTrue);

    // 2) Catálogo
    router.go('/explore');
    // Dos frames largos para que termine la transición y la pantalla anterior
    // (Home, que también muestra el pastel destacado) salga del árbol.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ExploreScreen), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ExploreScreen),
        matching: find.text('Chocolate Intenso'),
      ),
      findsOneWidget,
    );

    // 3) Carrito (vacío en este escenario)
    router.go('/carrito');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Tu carrito está vacío'), findsOneWidget);

    await authProvider.logout();
  });
}
