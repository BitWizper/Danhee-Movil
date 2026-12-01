import 'package:danhee_movil/backend/services/commerce_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

/// Estas pruebas verifican las validaciones locales, que se ejecutan antes de
/// tocar la red, por lo que no requieren inicializar Supabase.
void main() {
  final service = CommerceService();
  final throwsServiceException = throwsA(isA<ServiceException>());

  group('saveCake validation', () {
    test('rejects short names', () {
      expect(
        () => service.saveCake(
          name: 'ab',
          description: '',
          price: 100,
          categoryId: 1,
        ),
        throwsServiceException,
      );
    });

    test('rejects non-positive and excessive prices', () {
      for (final price in [0.0, -5.0, 100001.0, double.nan]) {
        expect(
          () => service.saveCake(
            name: 'Pastel válido',
            description: '',
            price: price,
            categoryId: 1,
          ),
          throwsServiceException,
        );
      }
    });

    test('rejects images that are not https', () {
      for (final url in [
        'http://example.com/a.jpg',
        'javascript:alert(1)',
        'ftp://example.com/a.jpg',
        'no-es-url',
      ]) {
        expect(
          () => service.saveCake(
            name: 'Pastel válido',
            description: '',
            price: 100,
            categoryId: 1,
            imageUrl: url,
          ),
          throwsServiceException,
          reason: url,
        );
      }
    });
  });

  group('cart validation', () {
    test('requires exactly one of cake or design', () {
      expect(
        () => service.addCartItem(bakerId: 1, name: 'X', price: 10),
        throwsServiceException,
      );
      expect(
        () => service.addCartItem(
          cakeId: 1,
          designId: 2,
          bakerId: 1,
          name: 'X',
          price: 10,
        ),
        throwsServiceException,
      );
    });

    test('limits quantity between 1 and 50', () {
      expect(
        () => service.addCartItem(
          cakeId: 1,
          bakerId: 1,
          name: 'X',
          price: 10,
          quantity: 0,
        ),
        throwsServiceException,
      );
      expect(
        () => service.addCartItem(
          cakeId: 1,
          bakerId: 1,
          name: 'X',
          price: 10,
          quantity: 51,
        ),
        throwsServiceException,
      );
      expect(() => service.updateCartQuantity(1, 51), throwsServiceException);
    });
  });

  group('state and date validation', () {
    test('rejects unknown order and appointment states', () {
      expect(
        () => service.updateOrderStatus(1, 'hacked'),
        throwsServiceException,
      );
      expect(
        () => service.updateOrderStatus(1, 'requested'),
        throwsServiceException,
      );
      expect(
        () => service.updateAppointment(1, 'hacked'),
        throwsServiceException,
      );
    });

    test('rejects tastings in the past or with invalid times', () {
      expect(
        () => service.requestTasting(
          bakerId: 1,
          date: DateTime.now().subtract(const Duration(days: 1)),
          time: '10:00',
        ),
        throwsServiceException,
      );
      expect(
        () => service.requestTasting(
          bakerId: 1,
          date: DateTime.now().add(const Duration(days: 3)),
          time: '10am',
        ),
        throwsServiceException,
      );
    });

    test('rejects invalid availability and quotes', () {
      expect(
        () => service.addAvailability(weekday: 9, time: '10:00'),
        throwsServiceException,
      );
      expect(
        () => service.addAvailability(weekday: 1, time: '25'),
        throwsServiceException,
      );
      expect(
        () => service.sendQuote(designId: 1, price: 0),
        throwsServiceException,
      );
    });

    test('rejects designs with an invalid number of tiers', () {
      expect(
        () => service.saveDesignAndRequestQuote(
          tiers: 9,
          shape: 'round',
          icing: 'ivory',
          texture: 'smooth',
          sponge: 'vainilla',
          filling: 'ganache',
          toppings: const [],
          estimate: 1000,
          configuration: const {},
        ),
        throwsServiceException,
      );
    });

    test('rejects oversized order notes', () {
      expect(
        () => service.placeOrder(notes: 'x' * 1001),
        throwsServiceException,
      );
    });
  });

  group('describeError', () {
    test('returns the message of service exceptions', () {
      expect(describeError(const ServiceException('Hola')), 'Hola');
    });

    test('maps database permission errors without leaking details', () {
      final message = describeError(
        PostgrestException(
          message: 'new row violates row-level security policy for table "x"',
          code: '42501',
        ),
      );
      expect(message, 'No tienes permiso para realizar esta acción.');
      expect(message, isNot(contains('row-level')));
    });

    test('hides unexpected internal errors', () {
      expect(
        describeError(StateError('detalle interno')),
        'Ocurrió un error inesperado. Intenta de nuevo.',
      );
    });
  });
}
