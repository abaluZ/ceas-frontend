import '../../../core/constants/app_roles.dart';

/// Modelo de usuario
/// 
/// ⚠️ SEGURIDAD: No contiene información sensible como contraseñas
class UserModel {
  final String id;
  final String email;
  final String nombre;
  final String apellido;
  final String? telefono;
  final bool activo;
  final bool emailVerificado;
  final List<String> roles;
  final DateTime? createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.nombre,
    required this.apellido,
    this.telefono,
    required this.activo,
    required this.emailVerificado,
    required this.roles,
    this.createdAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      email: json['email'] as String,
      nombre: json['nombre'] as String,
      apellido: json['apellido'] as String,
      telefono: json['telefono'] as String?,
      activo: json['activo'] as bool? ?? true,
      emailVerificado: json['email_verificado'] as bool? ?? false,
      roles: (json['roles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'nombre': nombre,
      'apellido': apellido,
      'telefono': telefono,
      'activo': activo,
      'email_verificado': emailVerificado,
      'roles': roles,
      'created_at': createdAt?.toIso8601String(),
    };
  }

  /// Obtiene el nombre completo
  String get nombreCompleto => '$nombre $apellido';

  /// Verifica si el usuario tiene un rol específico
  bool hasRole(AppRole role) {
    return roles.contains(role.value);
  }

  /// Verifica si el usuario tiene alguno de los roles
  bool hasAnyRole(List<AppRole> rolesToCheck) {
    return rolesToCheck.any((role) => hasRole(role));
  }

  /// Verifica si el usuario es administrador
  bool get isAdmin {
    return hasAnyRole([
      AppRole.superAdministrador,
      AppRole.administradorFinanciero,
      AppRole.administradorDeportivo,
      AppRole.administradorHotelSalones,
      AppRole.administradorComedores,
    ]);
  }

  /// Verifica si el usuario es super administrador
  bool get isSuperAdmin {
    return hasRole(AppRole.superAdministrador);
  }
}
