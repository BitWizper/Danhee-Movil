import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_theme.dart';
import '../../config/routes.dart';
import '../../providers/supabase_auth_provider.dart';
import '../../widgets/common/cake_image.dart';
import '../cart/cart_screen.dart';
import '../explore/explore_screen.dart';
import '../../widgets/common/animated_background.dart';
import '../../backend/services/commerce_service.dart';
import '../../utils/formatters.dart';

/// Pantalla principal (Home)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  // Las pestañas se construyen al visitarlas por primera vez (evita cargar
  // catálogo y carrito antes de que el usuario los necesite).
  final Set<int> _visited = {0};
  // Cambiar esta versión reconstruye el carrito para mostrar datos frescos.
  int _cartVersion = 0;

  Widget _tab(int index) {
    switch (index) {
      case 0:
        return const _HomeContent();
      case 1:
        return const ExploreScreen();
      case 2:
        final isClient = context.read<SupabaseAuthProvider>().isClient;
        return isClient
            ? CartScreen(key: ValueKey(_cartVersion))
            : const _ClientOnlyNotice();
      default:
        return const _ProfileContent();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnimatedBackground(
        child: IndexedStack(
          index: _currentIndex,
          children: [
            for (var i = 0; i < 4; i++)
              _visited.contains(i) ? _tab(i) : const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
            _visited.add(index);
            if (index == 2) _cartVersion++;
          });
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Inicio',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.explore_outlined),
            activeIcon: Icon(Icons.explore),
            label: 'Explorar',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'Carrito',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        // AppBar
        SliverAppBar(
          expandedHeight: 200,
          floating: false,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            title: Text(
              'Danhee Cake',
              style: TextStyle(
                fontFamily: 'Cormorant Garamond',
                color: AppColors.gold,
              ),
            ),
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.surface, AppColors.bg],
                ),
              ),
              child: Center(child: Text('🎂', style: TextStyle(fontSize: 80))),
            ),
          ),
        ),

        // Contenido
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Acceso principal al personalizador 3D
                InkWell(
                  onTap: () => GoRouter.of(context).push(AppRoutes.cakeDesigner),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF2B2118), Color(0xFF17120E)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(color: AppColors.goldDim),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'TU IDEA, EN 3D',
                                style: TextStyle(
                                  color: AppColors.gold,
                                  letterSpacing: 1.5,
                                  fontSize: 11,
                                ),
                              ),
                              SizedBox(height: 7),
                              Text(
                                'Diseña el pastel perfecto',
                                style: TextStyle(
                                  color: AppColors.cream,
                                  fontSize: 21,
                                  fontFamily: 'Cormorant Garamond',
                                ),
                              ),
                              SizedBox(height: 5),
                              Text(
                                'Personaliza niveles, cobertura y detalles.',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.view_in_ar_rounded,
                          color: AppColors.gold,
                          size: 42,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // Sección de categorías
                Text(
                  'Categorías',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),

                // Categorías horizontal
                SizedBox(
                  height: 100,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _CategoryCard(
                        icon: Icons.favorite,
                        label: 'Boda',
                        onTap: () => GoRouter.of(context).push(AppRoutes.wedding),
                      ),
                      _CategoryCard(
                        icon: Icons.cake,
                        label: 'Cumpleaños',
                        onTap: () =>
                            GoRouter.of(context).push(AppRoutes.birthday),
                      ),
                      _CategoryCard(
                        icon: Icons.child_care,
                        label: 'Baby Shower',
                        onTap: () =>
                            GoRouter.of(context).push(AppRoutes.babyshower),
                      ),
                      _CategoryCard(
                        icon: Icons.business,
                        label: 'Corporativo',
                        onTap: () =>
                            GoRouter.of(context).push(AppRoutes.corporate),
                      ),
                      _CategoryCard(
                        icon: Icons.school,
                        label: 'Graduación',
                        onTap: () =>
                            GoRouter.of(context).push(AppRoutes.graduation),
                      ),
                      _CategoryCard(
                        icon: Icons.celebration,
                        label: 'XV Años',
                        onTap: () => GoRouter.of(context).push(AppRoutes.xv),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Pasteles destacados
                Text(
                  'Pasteles Destacados',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),

                // Lista de pasteles (placeholder)
                _FeaturedCakesList(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _CategoryCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 80,
        margin: const EdgeInsets.only(right: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.gold, size: 32),
            const SizedBox(height: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedCakesList extends StatefulWidget {
  const _FeaturedCakesList();

  @override
  State<_FeaturedCakesList> createState() => _FeaturedCakesListState();
}

class _FeaturedCakesListState extends State<_FeaturedCakesList> {
  late final Future<List<Map<String, dynamic>>> _future = _load();

  /// Primero los marcados como destacados; si no hay, los más recientes.
  Future<List<Map<String, dynamic>>> _load() async {
    final service = context.read<CommerceService>();
    final featured = await service.catalog(featuredOnly: true, limit: 8);
    if (featured.isNotEmpty) return featured;
    return service.catalog(limit: 8);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 220,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            ),
          );
        }
        if (snapshot.hasError) {
          return Text(
            'No se pudo cargar el catálogo: ${describeError(snapshot.error!)}',
          );
        }
        final cakes = snapshot.data ?? [];
        if (cakes.isEmpty) {
          return const _DemoInspirationGallery();
        }
        return SizedBox(
          height: 250,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cakes.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _FeaturedCakeCard(cake: cakes[i]),
          ),
        );
      },
    );
  }
}

class _FeaturedCakeCard extends StatelessWidget {
  const _FeaturedCakeCard({required this.cake});

  final Map<String, dynamic> cake;

  @override
  Widget build(BuildContext context) {
    final baker = (cake['baker_profiles'] as Map?)?['business_name'];
    final slug = (cake['categories'] as Map?)?['slug'] as String?;
    return SizedBox(
      width: 220,
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => GoRouter.of(context).push('/pastel/${cake['id']}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CakeImage(
                url: cake['image_url'] as String?,
                categorySlug: slug,
                height: 140,
                width: double.infinity,
                iconSize: 48,
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${cake['name'] ?? 'Pastel'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.cream,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${baker ?? 'Repostero DAN HEE'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.money(cake['price'] as num),
                      style: const TextStyle(
                        color: AppColors.gold,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ClientOnlyNotice extends StatelessWidget {
  const _ClientOnlyNotice();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'El carrito es solo para cuentas de cliente.',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent();

  @override
  Widget build(BuildContext context) {
    return Consumer<SupabaseAuthProvider>(
      builder: (context, authProvider, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Avatar y nombre
              CircleAvatar(
                radius: 50,
                backgroundColor: AppColors.gold,
                child: Text(
                  authProvider.user?.name.substring(0, 1).toUpperCase() ?? 'U',
                  style: TextStyle(
                    fontSize: 32,
                    color: AppColors.bg,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                authProvider.user?.name ?? 'Usuario',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),

              Text(
                authProvider.user?.email ?? '',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: AppColors.muted),
              ),

              const SizedBox(height: 24),

              // Opciones del menú
              _MenuOption(
                icon: Icons.event_note_outlined,
                title: 'Mis Citas',
                onTap: () => GoRouter.of(context).push(AppRoutes.myAppointments),
              ),
              if (authProvider.isBaker)
                _MenuOption(
                  icon: Icons.dashboard,
                  title: 'Dashboard de Repostero',
                  onTap: () =>
                      GoRouter.of(context).push(AppRoutes.bakerDashboard),
                ),
              _MenuOption(
                icon: Icons.receipt_long_outlined,
                title: 'Mis pedidos',
                onTap: () => GoRouter.of(context).push(AppRoutes.orders),
              ),
              _MenuOption(
                icon: Icons.request_quote_outlined,
                title: 'Mis cotizaciones',
                onTap: () => GoRouter.of(context).push(AppRoutes.quotes),
              ),
              _MenuOption(
                icon: Icons.event_available_outlined,
                title: 'Agendar degustación',
                onTap: () => GoRouter.of(context).push(AppRoutes.appointment),
              ),
              _MenuOption(
                icon: Icons.logout,
                title: 'Cerrar Sesión',
                onTap: () async {
                  await authProvider.logout();
                  if (context.mounted) {
                    GoRouter.of(context).go(AppRoutes.login);
                    if (authProvider.errorMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'La sesión local se cerró, pero falló el cierre remoto: '
                            '${authProvider.errorMessage}',
                          ),
                        ),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MenuOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _MenuOption({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: AppColors.gold),
        title: Text(title),
        trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
        onTap: onTap,
      ),
    );
  }
}


/// Galería local para que la app tenga contenido visual incluso antes de
/// conectar un catálogo real. Estas fotos son ilustrativas, no productos.
class _DemoInspirationGallery extends StatelessWidget {
  const _DemoInspirationGallery();

  static const _images = [
    'assets/demo_cakes/cake_01.jpg',
    'assets/demo_cakes/cake_02.jpg',
    'assets/demo_cakes/cake_03.jpg',
    'assets/demo_cakes/cake_04.jpg',
    'assets/demo_cakes/cake_05.jpg',
    'assets/demo_cakes/cake_06.jpg',
    'assets/demo_cakes/cake_07.jpg',
    'assets/demo_cakes/cake_08.jpg',
    'assets/demo_cakes/cake_09.jpg',
    'assets/demo_cakes/cake_10.jpg',
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Estamos preparando la vitrina de nuestros reposteros. Mientras tanto, explora estas imágenes de inspiración.',
        style: TextStyle(color: AppColors.muted, height: 1.4),
      ),
      const SizedBox(height: 12),
      SizedBox(
        height: 190,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _images.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) => SizedBox(
            width: 155,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(_images[index], fit: BoxFit.cover),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(9),
                      color: Colors.black54,
                      child: const Text(
                        'Inspiración visual',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
