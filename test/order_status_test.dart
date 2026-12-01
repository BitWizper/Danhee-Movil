import 'package:danhee_movil/utils/order_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('follows the normal order lifecycle', () {
    expect(OrderStatus.canTransition('requested', 'accepted'), isTrue);
    expect(OrderStatus.canTransition('accepted', 'in_preparation'), isTrue);
    expect(OrderStatus.canTransition('in_preparation', 'ready'), isTrue);
    expect(OrderStatus.canTransition('ready', 'delivered'), isTrue);
  });

  test('does not allow skipping or reopening states', () {
    expect(OrderStatus.canTransition('requested', 'ready'), isFalse);
    expect(OrderStatus.canTransition('requested', 'delivered'), isFalse);
    expect(OrderStatus.canTransition('delivered', 'requested'), isFalse);
    expect(OrderStatus.canTransition('cancelled', 'accepted'), isFalse);
  });

  test('allows cancelling until the order is delivered', () {
    for (final status in ['requested', 'accepted', 'in_preparation', 'ready']) {
      expect(OrderStatus.canTransition(status, 'cancelled'), isTrue);
    }
    expect(OrderStatus.isFinal('delivered'), isTrue);
    expect(OrderStatus.isFinal('cancelled'), isTrue);
  });

  test('clients can only cancel before the baker accepts', () {
    expect(OrderStatus.clientCanCancel('requested'), isTrue);
    expect(OrderStatus.clientCanCancel('quoted'), isTrue);
    expect(OrderStatus.clientCanCancel('accepted'), isFalse);
    expect(OrderStatus.clientCanCancel('in_preparation'), isFalse);
  });

  test('has a Spanish label for every status', () {
    for (final status in OrderStatus.labels.keys) {
      expect(OrderStatus.label(status), isNotEmpty);
    }
    expect(OrderStatus.label('desconocido'), 'desconocido');
  });
}
