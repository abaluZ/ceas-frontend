/// Roles del sistema y permisos
/// 
/// ⚠️ SEGURIDAD: Los permisos se validan tanto en frontend como backend.
/// El frontend solo controla la UI, el backend es la fuente de verdad.
/// 
/// Principio de mínimo privilegio: Solo mostrar opciones permitidas.
enum AppRole {
  superAdministrador('SUPER_ADMINISTRADOR', 100),
  administradorFinanciero('ADMINISTRADOR_FINANCIERO', 80),
  administradorDeportivo('ADMINISTRADOR_DEPORTIVO', 70),
  administradorHotelSalones('ADMINISTRADOR_HOTEL_SALONES', 70),
  administradorComedores('ADMINISTRADOR_COMEDORES', 70),
  usuarioGeneral('USUARIO_GENERAL', 10);

  final String value;
  final int priority;
  
  const AppRole(this.value, this.priority);

  static AppRole? fromString(String role) {
    try {
      return AppRole.values.firstWhere(
        (r) => r.value == role,
      );
    } catch (e) {
      return null;
    }
  }

  /// Verifica si el rol tiene un nivel de prioridad mayor o igual
  bool hasPriorityOver(AppRole other) {
    return priority >= other.priority;
  }
}

/// Matriz de permisos por rol
/// 
/// ⚠️ SEGURIDAD: Esta matriz solo controla la UI.
/// El backend debe validar todos los permisos en cada request.
class RolePermissions {
  /// Permisos por recurso y acción
  /// Formato: 'recurso:accion'
  static const Map<AppRole, Set<String>> permissions = {
    AppRole.superAdministrador: {
      // Todos los permisos
      'usuarios:crear',
      'usuarios:leer',
      'usuarios:actualizar',
      'usuarios:eliminar',
      'usuarios:asignar_roles',
      'pagos:crear',
      'pagos:leer',
      'pagos:actualizar',
      'pagos:procesar',
      'servicios:crear',
      'servicios:leer',
      'servicios:actualizar',
      'servicios:eliminar',
      'reservas:crear',
      'reservas:leer',
      'reservas:actualizar',
      'reservas:cancelar',
      'publicaciones:crear',
      'publicaciones:leer',
      'publicaciones:actualizar',
      'publicaciones:eliminar',
      'publicaciones:publicar',
      'auditoria:leer',
      'auditoria:exportar',
      'administracion:roles',
      'administracion:configuracion',
    },
    AppRole.administradorFinanciero: {
      'pagos:crear',
      'pagos:leer',
      'pagos:actualizar',
      'pagos:procesar',
      'auditoria:leer',
    },
    AppRole.administradorDeportivo: {
      'servicios:crear',
      'servicios:leer',
      'servicios:actualizar',
      'servicios:eliminar',
      'reservas:crear',
      'reservas:leer',
      'reservas:actualizar',
      'reservas:cancelar',
      'publicaciones:crear',
      'publicaciones:leer',
      'publicaciones:actualizar',
      'publicaciones:publicar',
    },
    AppRole.administradorHotelSalones: {
      'servicios:crear',
      'servicios:leer',
      'servicios:actualizar',
      'servicios:eliminar',
      'reservas:crear',
      'reservas:leer',
      'reservas:actualizar',
      'reservas:cancelar',
      'publicaciones:crear',
      'publicaciones:leer',
      'publicaciones:actualizar',
      'publicaciones:publicar',
    },
    AppRole.administradorComedores: {
      'servicios:crear',
      'servicios:leer',
      'servicios:actualizar',
      'servicios:eliminar',
      'reservas:crear',
      'reservas:leer',
      'reservas:actualizar',
      'reservas:cancelar',
      'publicaciones:crear',
      'publicaciones:leer',
      'publicaciones:actualizar',
      'publicaciones:publicar',
    },
    AppRole.usuarioGeneral: {
      'servicios:leer',
      'reservas:crear',
      'reservas:leer_propias',
      'publicaciones:leer',
      'pagos:leer_propios',
      'datos_medicos:leer_propios',
      'datos_medicos:actualizar_propios',
      'certificados:crear',
      'certificados:leer_propios',
    },
  };

  /// Verifica si un rol tiene un permiso específico
  static bool hasPermission(AppRole role, String permission) {
    final rolePerms = permissions[role] ?? {};
    return rolePerms.contains(permission);
  }

  /// Verifica si alguno de los roles tiene el permiso
  static bool hasAnyPermission(List<AppRole> roles, String permission) {
    return roles.any((role) => hasPermission(role, permission));
  }
}
