import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_roles.dart';
import '../providers/auth_provider.dart';

/// Barra de navegación dinámica según rol - CEAS
///
/// ⚠️ SEGURIDAD: Solo muestra opciones permitidas según RBAC
class DynamicNavBar extends StatelessWidget {
  final String currentRoute;

  const DynamicNavBar({
    super.key,
    required this.currentRoute,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    if (user == null) return const SizedBox.shrink();

    final items = <BottomNavigationBarItem>[];
    final routes = <String>[];

    // Dashboard (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home_rounded),
        label: 'Inicio',
      ),
    );
    routes.add('/dashboard');

    // Pagos (si tiene permiso)
    if (user.hasAnyRole([
      AppRole.superAdministrador,
      AppRole.administradorFinanciero,
      AppRole.usuarioGeneral,
    ])) {
      items.add(
        const BottomNavigationBarItem(
          icon: Icon(Icons.account_balance_wallet_outlined),
          activeIcon: Icon(Icons.account_balance_wallet_rounded),
          label: 'Pagos',
        ),
      );
      routes.add('/payments');
    }

    // Servicios (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.holiday_village_outlined),
        activeIcon: Icon(Icons.holiday_village_rounded),
        label: 'Servicios',
      ),
    );
    routes.add('/services');

    // Publicaciones (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.feed_outlined),
        activeIcon: Icon(Icons.feed_rounded),
        label: 'Noticias',
      ),
    );
    routes.add('/publications');

    // Perfil (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline_rounded),
        activeIcon: Icon(Icons.person_rounded),
        label: 'Perfil',
      ),
    );
    routes.add('/profile');

    final currentIndex = routes.indexOf(currentRoute).clamp(0, items.length - 1);

    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: currentIndex,
        items: items,
        onTap: (index) {
          if (index < routes.length) {
            context.go(routes[index]);
          }
        },
      ),
    );
  }
}
