import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/explore/explore_screen.dart';
import '../screens/baker/baker_profile_screen.dart';
import '../screens/baker/baker_dashboard_screen.dart';
import '../screens/cake/cake_detail_screen.dart';
import '../screens/cake/cake_designer_screen.dart';
import '../screens/appointment/appointment_screen.dart';
import '../screens/cart/cart_screen.dart';
import '../screens/my_appointments/my_appointments_screen.dart';
import '../screens/orders/orders_screen.dart';
import '../screens/orders/quotes_screen.dart';
import '../screens/baker/baker_catalog_screen.dart';
import '../screens/baker/baker_availability_screen.dart';
import '../config/app_theme.dart';
import '../providers/supabase_auth_provider.dart';

/// Configuración de rutas de la aplicación usando go_router
/// Todas las rutas están centralizadas en este archivo
class AppRoutes {
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String explore = '/explore';
  static const String bakerProfile = '/repostero/:id';
  static const String bakerDashboard = '/dashboard';
  static const String cakeDetail = '/pastel/:id';
  static const String appointment = '/agenda';
  static const String appointmentWithBaker = '/agenda/:id';
  static const String cart = '/carrito';
  static const String checkout = '/checkout';
  static const String myAppointments = '/mis-citas';
  static const String cakeDesigner = '/disenador';
  static const String orders = '/mis-pedidos';
  static const String quotes = '/cotizaciones';
  static const String bakerCatalog = '/mi-catalogo';
  static const String bakerAvailability = '/disponibilidad';

  // Categorías
  static const String wedding = '/wedding';
  static const String anniversary = '/anniversary';
  static const String corporate = '/corporate';
  static const String graduation = '/graduation';
  static const String xv = '/xv';
  static const String birthday = '/birthday';
  static const String babyshower = '/babyshower';
}

/// Crea el router enlazado al estado de autenticación de la sesión.
GoRouter createGoRouter(SupabaseAuthProvider authProvider) => GoRouter(
  initialLocation: AppRoutes.login,
  debugLogDiagnostics: kDebugMode,
  refreshListenable: authProvider,
  redirect: (context, state) {
    final isAuthenticated = authProvider.isAuthenticated;
    final location = state.matchedLocation;
    final isLoginOrRegister =
        location == AppRoutes.login || location == AppRoutes.register;
    final isBakerOnly =
        location == AppRoutes.bakerDashboard ||
        location == AppRoutes.bakerCatalog ||
        location == AppRoutes.bakerAvailability;
    final isClientOnly =
        location == AppRoutes.appointment ||
        location.startsWith('${AppRoutes.appointment}/') ||
        location == AppRoutes.cart ||
        location == AppRoutes.checkout ||
        location == AppRoutes.cakeDesigner;
    final isPrivate =
        isBakerOnly ||
        isClientOnly ||
        location == AppRoutes.myAppointments ||
        location == AppRoutes.orders ||
        location == AppRoutes.quotes;

    // La pantalla principal requiere iniciar sesión. La app comienza en /login.
    if (!isAuthenticated && (isPrivate || location == AppRoutes.home)) {
      return Uri(
        path: AppRoutes.login,
        queryParameters: {'from': state.uri.toString()},
      ).toString();
    }
    if (isAuthenticated && isLoginOrRegister) {
      final requested = state.uri.queryParameters['from'];
      if (requested != null &&
          requested.startsWith('/') &&
          !requested.startsWith('//') &&
          requested != AppRoutes.login &&
          requested != AppRoutes.register)
        return requested;
      return authProvider.isBaker ? AppRoutes.bakerDashboard : AppRoutes.home;
    }
    if (isAuthenticated && isBakerOnly && !authProvider.isBaker)
      return AppRoutes.home;
    if (isAuthenticated && isClientOnly && !authProvider.isClient)
      return AppRoutes.bakerDashboard;
    return null;
  },
  routes: [
    // Rutas públicas
    GoRoute(
      path: AppRoutes.home,
      name: 'home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: AppRoutes.register,
      name: 'register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: AppRoutes.explore,
      name: 'explore',
      builder: (context, state) => const ExploreScreen(),
    ),
    GoRoute(
      path: AppRoutes.bakerProfile,
      name: 'baker-profile',
      builder: (context, state) {
        final bakerId = state.pathParameters['id']!;
        return BakerProfileScreen(bakerId: bakerId);
      },
    ),
    GoRoute(
      path: AppRoutes.cakeDetail,
      name: 'cake-detail',
      builder: (context, state) {
        final cakeId = state.pathParameters['id']!;
        return CakeDetailScreen(cakeId: cakeId);
      },
    ),
    GoRoute(
      path: AppRoutes.cakeDesigner,
      name: 'cake-designer',
      builder: (context, state) => const CakeDesignerScreen(),
    ),

    // Categorías
    GoRoute(
      path: AppRoutes.wedding,
      name: 'wedding',
      builder: (context, state) => const ExploreScreen(category: 'wedding'),
    ),
    GoRoute(
      path: AppRoutes.anniversary,
      name: 'anniversary',
      builder: (context, state) => const ExploreScreen(category: 'anniversary'),
    ),
    GoRoute(
      path: AppRoutes.corporate,
      name: 'corporate',
      builder: (context, state) => const ExploreScreen(category: 'corporate'),
    ),
    GoRoute(
      path: AppRoutes.graduation,
      name: 'graduation',
      builder: (context, state) => const ExploreScreen(category: 'graduation'),
    ),
    GoRoute(
      path: AppRoutes.xv,
      name: 'xv',
      builder: (context, state) => const ExploreScreen(category: 'xv'),
    ),
    GoRoute(
      path: AppRoutes.birthday,
      name: 'birthday',
      builder: (context, state) => const ExploreScreen(category: 'birthday'),
    ),
    GoRoute(
      path: AppRoutes.babyshower,
      name: 'babyshower',
      builder: (context, state) => const ExploreScreen(category: 'babyshower'),
    ),

    // Rutas protegidas (requieren autenticación)
    GoRoute(
      path: AppRoutes.appointment,
      name: 'appointment',
      builder: (context, state) => const AppointmentScreen(),
    ),
    GoRoute(
      path: AppRoutes.appointmentWithBaker,
      name: 'appointment-with-baker',
      builder: (context, state) {
        final bakerId = state.pathParameters['id']!;
        return AppointmentScreen(bakerId: bakerId);
      },
    ),
    GoRoute(
      path: AppRoutes.cart,
      name: 'cart',
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: AppRoutes.checkout,
      name: 'checkout',
      builder: (context, state) => const CartScreen(),
    ),
    GoRoute(
      path: AppRoutes.myAppointments,
      name: 'my-appointments',
      builder: (context, state) => const MyAppointmentsScreen(),
    ),
    GoRoute(
      path: AppRoutes.bakerDashboard,
      name: 'baker-dashboard',
      builder: (context, state) => const BakerDashboardScreen(),
    ),
    GoRoute(
      path: AppRoutes.orders,
      name: 'orders',
      builder: (context, state) => const OrdersScreen(),
    ),
    GoRoute(
      path: AppRoutes.quotes,
      name: 'quotes',
      builder: (context, state) => const QuotesScreen(),
    ),
    GoRoute(
      path: AppRoutes.bakerCatalog,
      name: 'baker-catalog',
      builder: (context, state) => const BakerCatalogScreen(),
    ),
    GoRoute(
      path: AppRoutes.bakerAvailability,
      name: 'baker-availability',
      builder: (context, state) => const BakerAvailabilityScreen(),
    ),
  ],
  errorBuilder: (context, state) => Scaffold(
    backgroundColor: AppColors.bg,
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, color: AppColors.gold, size: 56),
          SizedBox(height: 16),
          Text(
            'Página no encontrada',
            style: TextStyle(
              color: AppColors.cream,
              fontSize: 24,
              fontFamily: 'Cormorant Garamond',
            ),
          ),
          SizedBox(height: 16),
          TextButton(
            onPressed: () => context.go(AppRoutes.home),
            child: Text(
              '← Volver al inicio',
              style: TextStyle(color: AppColors.gold),
            ),
          ),
        ],
      ),
    ),
  ),
);
