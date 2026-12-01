import 'package:danhee_movil/backend/services/commerce_service.dart';
import 'package:danhee_movil/providers/supabase_auth_provider.dart';
import 'package:danhee_movil/screens/auth/login_screen.dart';
import 'package:danhee_movil/screens/cart/cart_screen.dart';
import 'package:danhee_movil/screens/explore/explore_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fake_commerce_service.dart';

Widget _wrap(Widget child, CommerceService service) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<SupabaseAuthProvider>(
        create: (_) => SupabaseAuthProvider(),
      ),
      Provider<CommerceService>.value(value: service),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  testWidgets('login form validates email and required password', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), FakeCommerceService()));
    await tester.pump();

    await tester.tap(find.text('Iniciar Sesión'));
    await tester.pump();

    expect(find.text('Ingresa tu correo electrónico'), findsOneWidget);
    expect(find.text('Ingresa tu contraseña'), findsOneWidget);
  });

  testWidgets('explore screen lists cakes from the catalog', (tester) async {
    final service = FakeCommerceService(
      cakes: [
        sampleCake(id: 1, name: 'Chocolate Intenso'),
        sampleCake(id: 2, name: 'Pastel Arcoíris'),
      ],
    );
    await tester.pumpWidget(_wrap(const ExploreScreen(), service));
    await tester.pumpAndSettle();

    expect(find.text('Chocolate Intenso'), findsOneWidget);
    expect(find.text('Pastel Arcoíris'), findsOneWidget);
    expect(find.text('\$650.00 MXN'), findsNWidgets(2));
  });

  testWidgets('explore screen filters by search text', (tester) async {
    final service = FakeCommerceService(
      cakes: [
        sampleCake(id: 1, name: 'Chocolate Intenso'),
        sampleCake(id: 2, name: 'Pastel Arcoíris'),
      ],
    );
    await tester.pumpWidget(_wrap(const ExploreScreen(), service));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'choco');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Chocolate Intenso'), findsOneWidget);
    expect(find.text('Pastel Arcoíris'), findsNothing);
  });

  testWidgets('explore screen shows a friendly message when loading fails', (
    tester,
  ) async {
    final service = FakeCommerceService(failCatalog: true);
    await tester.pumpWidget(_wrap(const ExploreScreen(), service));
    await tester.pumpAndSettle();

    expect(find.textContaining('Catálogo no disponible'), findsOneWidget);
  });

  testWidgets('cart screen shows items and the total', (tester) async {
    final service = FakeCommerceService(
      cartRows: [
        {
          'id': 1,
          'item_name': 'Chocolate Intenso',
          'unit_price': 650,
          'quantity': 2,
        },
      ],
    );
    await tester.pumpWidget(_wrap(const CartScreen(), service));
    await tester.pumpAndSettle();

    expect(find.text('Chocolate Intenso'), findsOneWidget);
    expect(find.text('\$1,300.00 MXN'), findsWidgets);
  });

  testWidgets('cart screen shows the empty state', (tester) async {
    await tester.pumpWidget(_wrap(const CartScreen(), FakeCommerceService()));
    await tester.pumpAndSettle();

    expect(find.textContaining('Tu carrito está vacío'), findsOneWidget);
  });
}
