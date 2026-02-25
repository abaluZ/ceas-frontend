/// Modelo de Rol
class RoleModel {
  final String id;
  final String nombre;
  final String? descripcion;
  final int nivelPrioridad;
  final bool activo;
  final DateTime createdAt;

  RoleModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.nivelPrioridad,
    required this.activo,
    required this.createdAt,
  });

  factory RoleModel.fromJson(Map<String, dynamic> json) {
    return RoleModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      nivelPrioridad: json['nivel_prioridad'] as int? ?? 0,
      activo: json['activo'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

/// Modelo de Permiso
class PermissionModel {
  final String id;
  final String nombre;
  final String? descripcion;
  final String recurso; // usuarios, pagos, publicaciones, etc.
  final String accion; // crear, leer, actualizar, eliminar

  PermissionModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.recurso,
    required this.accion,
  });

  factory PermissionModel.fromJson(Map<String, dynamic> json) {
    return PermissionModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      recurso: json['recurso'] as String,
      accion: json['accion'] as String,
    );
  }
}
