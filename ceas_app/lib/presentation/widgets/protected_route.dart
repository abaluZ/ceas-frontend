import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_roles.dart';
import '../providers/auth_provider.dart';

/// Widget que protege rutas con autenticación y autorización
/// 
/// ⚠️ SEGURIDAD:
/// - Verifica autenticación antes de mostrar contenido
/// - Verifica roles si se especifican
/// - Redirige a login si no está autenticado
/// - Muestra error si no tiene permisos
class ProtectedRoute extends StatelessWidget {
  final Widget child;
  final List<AppRole>? requiredRoles;

  const ProtectedRoute({
    super.key,
    required this.child,
    this.requiredRoles,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        // Verificar autenticación
        if (!authProvider.isAuthenticated || authProvider.user == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            context.go('/login');
          });
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authProvider.user!;

        // Verificar roles si se especifican
        if (requiredRoles != null && requiredRoles!.isNotEmpty) {
          final hasRequiredRole = user.hasAnyRole(requiredRoles!);
          
          if (!hasRequiredRole) {
            return Scaffold(
              appBar: AppBar(title: const Text('Acceso Denegado')),
              body: const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline, size: 64, color: Colors.red),
                      SizedBox(height: 16),
                      Text(
                        'No tienes permiso para acceder a esta sección',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }
        }

        return child;
      },
    );
  }
}
