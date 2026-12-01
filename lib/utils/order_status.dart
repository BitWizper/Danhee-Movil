/// Estados de un pedido y transiciones permitidas.
///
/// Debe coincidir con el trigger `guard_order_update` de la migración 006.
class OrderStatus {
  const OrderStatus._();

  static const Map<String, String> labels = {
    'requested': 'Solicitud enviada',
    'quoted': 'Cotizado',
    'accepted': 'Aceptado',
    'in_preparation': 'En preparación',
    'ready': 'Listo para entrega',
    'delivered': 'Entregado',
    'cancelled': 'Cancelado',
  };

  static const Map<String, List<String>> _next = {
    'requested': ['accepted', 'cancelled'],
    'quoted': ['accepted', 'cancelled'],
    'accepted': ['in_preparation', 'cancelled'],
    'in_preparation': ['ready', 'cancelled'],
    'ready': ['delivered', 'cancelled'],
    'delivered': [],
    'cancelled': [],
  };

  static String label(String status) => labels[status] ?? status;

  /// Estados a los que se puede pasar desde [status].
  static List<String> nextFor(String status) => _next[status] ?? const [];

  static bool isFinal(String status) => nextFor(status).isEmpty;

  static bool canTransition(String from, String to) =>
      from == to || nextFor(from).contains(to);

  /// El cliente solo puede cancelar mientras el repostero no acepta.
  static bool clientCanCancel(String status) =>
      status == 'requested' || status == 'quoted';
}
