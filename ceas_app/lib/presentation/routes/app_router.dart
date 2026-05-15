import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_roles.dart';
import '../providers/auth_provider.dart';
import '../screens/login/login_screen.dart';
import '../screens/auth/two_factor_screen.dart';
import '../screens/dashboard/dashboard_screen.dart';
import '../screens/payments/payments_screen.dart';
import '../screens/services/services_screen.dart';
import '../screens/publications/publications_screen.dart';
import '../screens/profile/profile_screen.dart';
import '../screens/profile/two_factor_setup_screen.dart';
import '../screens/admin/admin_screen.dart';
import '../widgets/protected_route.dart';

/// Configuración de rutas de la aplicación
///
/// ⚠️ SEGURIDAD:
/// - Rutas protegidas con verificación de autenticación
/// - Rutas con verificación de roles (RBAC)
class AppRouter {
  static final GoRouter router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final isAuthenticated = authProvider.isAuthenticated;
      final location = state.matchedLocation;
      final isLoginRoute = location == '/login';
      final is2faRoute = location == '/two-factor';

      // La ruta 2FA es accesible sin estar autenticado (tiene su propio temp_token)
      if (is2faRoute) return null;

      if (!isAuthenticated && !isLoginRoute) {
        return '/login';
      }

      if (isAuthenticated && isLoginRoute) {
        return '/dashboard';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/two-factor',
        name: 'two-factor',
        builder: (context, state) => const TwoFactorScreen(),
      ),
      GoRoute(
        path: '/dashboard',
        name: 'dashboard',
        builder: (context, state) => const ProtectedRoute(
          child: DashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/payments',
        name: 'payments',
        builder: (context, state) => const ProtectedRoute(
          requiredRoles: [
            AppRole.superAdministrador,
            AppRole.administradorFinanciero,
            AppRole.usuarioGeneral,
          ],
          child: PaymentsScreen(),
        ),
      ),
      GoRoute(
        path: '/services',
        name: 'services',
        builder: (context, state) => const ProtectedRoute(
          child: ServicesScreen(),
        ),
      ),
      GoRoute(
        path: '/publications',
        name: 'publications',
        builder: (context, state) => const ProtectedRoute(
          child: PublicationsScreen(),
        ),
      ),
      GoRoute(
        path: '/profile',
        name: 'profile',
        builder: (context, state) => const ProtectedRoute(
          child: ProfileScreen(),
        ),
      ),
      GoRoute(
        path: '/profile/two-factor-setup',
        name: 'two-factor-setup',
        builder: (context, state) => const ProtectedRoute(
          child: TwoFactorSetupScreen(),
        ),
      ),
      GoRoute(
        path: '/admin',
        name: 'admin',
        builder: (context, state) => const ProtectedRoute(
          requiredRoles: [
            AppRole.superAdministrador,
            AppRole.administradorFinanciero,
            AppRole.administradorDeportivo,
            AppRole.administradorHotelSalones,
            AppRole.administradorComedores,
          ],
          child: AdminScreen(),
        ),
      ),
    ],
  );
}
