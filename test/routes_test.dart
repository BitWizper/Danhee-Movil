import 'package:danhee_movil/backend/models/supabase_user.dart';
import 'package:danhee_movil/config/routes.dart';
import 'package:danhee_movil/main.dart';
import 'package:danhee_movil/backend/services/commerce_service.dart';
import 'package:danhee_movil/providers/supabase_auth_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'fake_commerce_service.dart';

/// Provider de autenticación para pruebas: no usa Supabase.
class _TestAuthProvider extends SupabaseAuthProvider {
  SupabaseUser? currentUser;

  @override
  SupabaseUser? get user => currentUser;

  @override
  bool get isAuthenticated => currentUser != null;

  @override
  bool get isBaker => currentUser?.isBaker ?? false;

  @override
  bool get isClient => currentUser?.isClient ?? false;

  void authenticate(SupabaseUser user) {
    currentUser = user;
    notifyListeners();
  }
}

SupabaseUser _user(String id, String role) => SupabaseUser(
  id: id,
  name: 'Usuario de prueba',
  email: '$id@test.invalid',
  role: role,
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

void main() {
  testWidgets('redirects guests from protected routes to login', (
    tester,
  ) async {
    final auth = _TestAuthProvider();
    final router = createGoRouter(auth);
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();
    router.go('/carrito');
    await tester.pump(const Duration(seconds: 1));

    expect(router.routeInformationProvider.value.uri.path, '/login');
    expect(
      router.routeInformationProvider.value.uri.queryParameters['from'],
      '/carrito',
    );
  });

  testWidgets('redirects clients away from the baker dashboard', (
    tester,
  ) async {
    final auth = _TestAuthProvider()
      ..currentUser = _user('client-test', 'client');
    final router = createGoRouter(auth);
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();
    router.go('/dashboard');
    await tester.pump(const Duration(seconds: 1));

    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  testWidgets('redirects bakers away from client-only routes', (tester) async {
    final auth = _TestAuthProvider()
      ..currentUser = _user('baker-test', 'baker');
    final router = createGoRouter(auth);
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();
    router.go('/carrito');
    await tester.pump(const Duration(seconds: 1));

    expect(router.routeInformationProvider.value.uri.path, '/dashboard');
  });

  testWidgets('allows a client to open the cart', (tester) async {
    final auth = _TestAuthProvider()
      ..authenticate(_user('client-test', 'client'));
    final router = createGoRouter(auth);
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();
    router.go('/carrito');
    await tester.pump(const Duration(seconds: 1));

    expect(router.routeInformationProvider.value.uri.path, '/carrito');
  });

  testWidgets('blocks open redirects after login', (tester) async {
    final auth = _TestAuthProvider()
      ..authenticate(_user('client-test', 'client'));
    final router = createGoRouter(auth);
    addTearDown(router.dispose);

    await tester.pumpWidget(_app(auth, router));
    await tester.pump();
    router.go('/login?from=//evil.example.com');
    await tester.pump(const Duration(seconds: 1));

    expect(router.routeInformationProvider.value.uri.path, '/');
  });
}

Widget _app(_TestAuthProvider auth, GoRouter router) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SupabaseAuthProvider>.value(value: auth),
      Provider<CommerceService>.value(value: FakeCommerceService()),
    ],
    child: DanheeApp(router: router),
  );
}
