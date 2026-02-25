import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_roles.dart';
import '../providers/auth_provider.dart';

/// Barra de navegación dinámica según rol - CEAS
///
/// ⚠️ SEGURIDAD: Solo muestra opciones permitidas según RBAC
class DynamicNavBar extends StatelessWidget {
  final int currentIndex;

  const DynamicNavBar({
    super.key,
    required this.currentIndex,
  });

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;

    if (user == null) return const SizedBox.shrink();

    final items = <BottomNavigationBarItem>[];

    // Dashboard (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.home_outlined),
        activeIcon: Icon(Icons.home_rounded),
        label: 'Inicio',
      ),
    );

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
    }

    // Servicios (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.holiday_village_outlined),
        activeIcon: Icon(Icons.holiday_village_rounded),
        label: 'Servicios',
      ),
    );

    // Publicaciones (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.feed_outlined),
        activeIcon: Icon(Icons.feed_rounded),
        label: 'Noticias',
      ),
    );

    // Perfil (siempre visible)
    items.add(
      const BottomNavigationBarItem(
        icon: Icon(Icons.person_outline_rounded),
        activeIcon: Icon(Icons.person_rounded),
        label: 'Perfil',
      ),
    );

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
        currentIndex: currentIndex.clamp(0, items.length - 1),
        items: items,
        onTap: (index) {
          switch (index) {
            case 0:
              context.go('/dashboard');
              break;
            case 1:
              if (user.hasAnyRole([
                AppRole.superAdministrador,
                AppRole.administradorFinanciero,
                AppRole.usuarioGeneral,
              ])) {
                context.go('/payments');
              } else {
                context.go('/services');
              }
              break;
            case 2:
              context.go('/services');
              break;
            case 3:
              context.go('/publications');
              break;
            case 4:
              context.go('/profile');
              break;
          }
        },
      ),
    );
  }
}
