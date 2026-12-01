import 'package:danhee_movil/backend/services/commerce_service.dart';
import 'package:danhee_movil/providers/supabase_auth_provider.dart';
import 'package:danhee_movil/screens/home/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'fake_commerce_service.dart';

void main() {
  testWidgets('shows the home screen with featured cakes', (tester) async {
    // La app arranca en /login (modo demostración), así que se prueba la
    // pantalla principal directamente, como si ya hubiera sesión.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<SupabaseAuthProvider>(
            create: (_) => SupabaseAuthProvider(),
          ),
          Provider<CommerceService>.value(
            value: FakeCommerceService(
              cakes: [sampleCake(name: 'Chocolate Intenso')],
            ),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Categorías'), findsOneWidget);
    expect(find.text('Pasteles Destacados'), findsOneWidget);
    expect(find.text('Chocolate Intenso'), findsOneWidget);
  });
}
