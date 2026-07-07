import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/payment_service.dart';
import '../../../data/services/publication_service.dart';
import '../../../data/services/service_service.dart';
import '../../../data/services/user_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/dynamic_nav_bar.dart';

/// Pantalla de dashboard - CEAS
///
/// ⚠️ SEGURIDAD:
/// - Verifica token válido al cargar
/// - Muestra widgets según rol
/// - Datos sensibles ofuscados
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final UserService _userService;
  late final PaymentService _paymentService;
  late final ServiceService _serviceService;
  late final PublicationService _publicationService;

  bool _kpisLoaded = false;

  // KPI 1
  String _kpi1Value = '--';
  String _kpi1Title = 'Miembros';
  IconData _kpi1Icon = Icons.people_alt_outlined;
  Color _kpi1Color = CeasColors.primaryGreen;

  // KPI 2
  String _kpi2Value = '--';
  String _kpi2Title = 'Pagos Pendientes';
  IconData _kpi2Icon = Icons.hourglass_top_outlined;
  Color _kpi2Color = CeasColors.gold;

  @override
  void initState() {
    super.initState();
    final api = getIt<ApiService>();
    _userService = UserService(apiService: api);
    _paymentService = PaymentService(apiService: api);
    _serviceService = ServiceService(apiService: api);
    _publicationService = PublicationService(apiService: api);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_kpisLoaded) {
      final user = Provider.of<AuthProvider>(context, listen: false).user;
      if (user != null) {
        _kpisLoaded = true;
        _loadKpis(user);
      }
    }
  }

  Future<void> _loadKpis(UserModel user) async {
    final canReadUsers = user.hasRole(AppRole.superAdministrador);
    final canReadPayments = user.hasAnyRole([
      AppRole.superAdministrador,
      AppRole.administradorFinanciero,
    ]);
    final canReadServices = user.hasAnyRole([
      AppRole.administradorDeportivo,
      AppRole.administradorHotelSalones,
      AppRole.administradorComedores,
    ]);

    if (canReadUsers || canReadPayments) {
      // Super Admin y Admin Financiero: Miembros + Pagos Pendientes
      await Future.wait([
        if (canReadUsers)
          _userService.getUsers(page: 1, limit: 1).then((r) {
            final total = (r['pagination'] as Map?)? ['total'] ?? 0;
            if (mounted) setState(() {
              _kpi1Value = total.toString();
              _kpi1Title = 'Miembros';
              _kpi1Icon = Icons.people_alt_outlined;
              _kpi1Color = CeasColors.primaryGreen;
            });
          }).catchError((_) {}),
        if (canReadPayments)
          _paymentService.getAllPayments(page: 1, limit: 1, estado: 'pendiente').then((r) {
            final total = (r['pagination'] as Map?)?['total'] ?? 0;
            if (mounted) setState(() {
              _kpi2Value = total.toString();
              _kpi2Title = 'Pagos Pendientes';
              _kpi2Icon = Icons.hourglass_top_outlined;
              _kpi2Color = CeasColors.gold;
            });
          }).catchError((_) {}),
      ]);
    } else if (canReadServices) {
      // Admin Deportivo, Hotel, Comedores: Servicios Activos + Publicaciones
      await Future.wait([
        _serviceService.getServices().then((services) {
          final active = services.where((s) => s.activo).length;
          if (mounted) setState(() {
            _kpi1Value = active.toString();
            _kpi1Title = 'Servicios Activos';
            _kpi1Icon = Icons.holiday_village_outlined;
            _kpi1Color = CeasColors.primaryGreen;
          });
        }).catchError((_) {}),
        _publicationService.getPublications(limit: 1).then((r) {
          final total = (r['pagination'] as Map?)?['total'] ?? 0;
          if (mounted) setState(() {
            _kpi2Value = total.toString();
            _kpi2Title = 'Publicaciones';
            _kpi2Icon = Icons.feed_outlined;
            _kpi2Color = CeasColors.gold;
          });
        }).catchError((_) {}),
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await authProvider.checkAuthStatus();
          await _loadKpis(user);
        },
        color: CeasColors.primaryGreen,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header con gradiente verde
            SliverAppBar(
              expandedHeight: 200,
              floating: false,
              pinned: true,
              backgroundColor: CeasColors.primaryGreen,
              actions: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Notificaciones próximamente')),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Cerrar Sesión'),
                        content: const Text(
                            '¿Estás seguro de que deseas cerrar sesión?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancelar'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            child: const Text('Salir',
                                style: TextStyle(color: CeasColors.error)),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true && context.mounted) {
                      await authProvider.logout();
                      if (context.mounted) context.go('/login');
                    }
                  },
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [CeasColors.darkGreen, CeasColors.primaryGreen],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              // Avatar
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.2),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.4),
                                    width: 2,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    user.nombre.isNotEmpty
                                        ? user.nombre[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              // Info
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '¡Hola, ${user.nombre}!',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: CeasColors.gold.withOpacity(0.3),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        user.roles.isNotEmpty
                                            ? _getRoleDisplayName(
                                                user.roles.first)
                                            : 'Miembro',
                                        style: const TextStyle(
                                          color: CeasColors.lightGold,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Contenido
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // KPIs para admin
                    if (user.isAdmin) ...[
                      _buildSectionTitle(context, 'Resumen'),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _KpiCard(
                              title: _kpi1Title,
                              value: _kpi1Value,
                              icon: _kpi1Icon,
                              color: _kpi1Color,
                              gradient: [
                                _kpi1Color.withOpacity(0.1),
                                _kpi1Color.withOpacity(0.05),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _KpiCard(
                              title: _kpi2Title,
                              value: _kpi2Value,
                              icon: _kpi2Icon,
                              color: _kpi2Color,
                              gradient: [
                                _kpi2Color.withOpacity(0.12),
                                _kpi2Color.withOpacity(0.05),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                    ],

                    // Accesos Rápidos
                    _buildSectionTitle(context, 'Acceso Rápido'),
                    const SizedBox(height: 14),
                  ],
                ),
              ),
            ),

            // Grid de accesos rápidos
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 1.15,
                ),
                delegate: SliverChildListDelegate([
                  _QuickAccessCard(
                    title: 'Pagos',
                    subtitle: 'Cuotas y acciones',
                    icon: Icons.account_balance_wallet_outlined,
                    color: CeasColors.primaryGreen,
                    onTap: () => context.go('/payments'),
                    enabled: user.hasAnyRole([
                      AppRole.superAdministrador,
                      AppRole.administradorFinanciero,
                      AppRole.usuarioGeneral,
                    ]),
                  ),
                  _QuickAccessCard(
                    title: 'Servicios',
                    subtitle: 'Club y reservas',
                    icon: Icons.holiday_village_outlined,
                    color: CeasColors.gold,
                    onTap: () => context.go('/services'),
                  ),
                  _QuickAccessCard(
                    title: 'Publicaciones',
                    subtitle: 'Noticias y eventos',
                    icon: Icons.feed_outlined,
                    color: CeasColors.info,
                    onTap: () => context.go('/publications'),
                  ),
                  _QuickAccessCard(
                    title: 'Mi Perfil',
                    subtitle: 'Datos y accesos',
                    icon: Icons.person_outline_rounded,
                    color: Colors.deepPurple,
                    onTap: () => context.go('/profile'),
                  ),
                  if (user.isAdmin)
                    _QuickAccessCard(
                      title: 'Administración',
                      subtitle: 'Panel de control',
                      icon: Icons.admin_panel_settings_outlined,
                      color: CeasColors.darkGreen,
                      onTap: () => context.go('/admin'),
                    ),
                ]),
              ),
            ),

            // Espacio inferior
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
      bottomNavigationBar: const DynamicNavBar(currentRoute: '/dashboard'),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: CeasColors.darkText,
      ),
    );
  }

  String _getRoleDisplayName(String role) {
    switch (role) {
      case 'SUPER_ADMINISTRADOR':
        return 'Super Administrador';
      case 'ADMINISTRADOR_FINANCIERO':
        return 'Admin. Financiero';
      case 'ADMINISTRADOR_DEPORTIVO':
        return 'Admin. Deportivo';
      case 'ADMINISTRADOR_HOTEL_SALONES':
        return 'Admin. Hotel y Salones';
      case 'ADMINISTRADOR_COMEDORES':
        return 'Admin. Comedores';
      case 'USUARIO_GENERAL':
        return 'Miembro';
      default:
        return role;
    }
  }
}

// ==========================================
// KPI Card
// ==========================================
class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final List<Color> gradient;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradient,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              color: CeasColors.subtleText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================
// Quick Access Card
// ==========================================
class _QuickAccessCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  const _QuickAccessCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: enabled ? 1 : 0,
      shadowColor: Colors.black.withOpacity(0.06),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: enabled
                  ? color.withOpacity(0.12)
                  : Colors.grey.withOpacity(0.1),
              width: 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (enabled ? color : Colors.grey).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  color: enabled ? color : Colors.grey,
                  size: 24,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: enabled ? CeasColors.darkText : Colors.grey,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: enabled ? CeasColors.subtleText : Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
