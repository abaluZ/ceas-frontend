/// Modelo de Log de Auditoría
class AuditLogModel {
  final String id;
  final String? usuarioId;
  final String accion; // crear, leer, actualizar, eliminar, login, logout
  final String entidad; // usuarios, pagos, reservas, etc.
  final String? entidadId;
  final String? ipAddress;
  final String resultado; // exito, fallido, denegado
  final String? mensajeError;
  final DateTime timestamp;

  AuditLogModel({
    required this.id,
    this.usuarioId,
    required this.accion,
    required this.entidad,
    this.entidadId,
    this.ipAddress,
    required this.resultado,
    this.mensajeError,
    required this.timestamp,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String?,
      accion: json['accion'] as String,
      entidad: json['entidad'] as String,
      entidadId: json['entidad_id'] as String?,
      ipAddress: json['ip_address'] as String?,
      resultado: json['resultado'] as String,
      mensajeError: json['mensaje_error'] as String?,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

/// Modelo de Sesión
class SessionModel {
  final String id;
  final String usuarioId;
  final String? tokenJwtId;
  final String ipAddress;
  final String? userAgent;
  final String? dispositivo;
  final DateTime inicioSesion;
  final DateTime? finSesion;
  final bool activa;
  final String? cerradaPor;

  SessionModel({
    required this.id,
    required this.usuarioId,
    this.tokenJwtId,
    required this.ipAddress,
    this.userAgent,
    this.dispositivo,
    required this.inicioSesion,
    this.finSesion,
    required this.activa,
    this.cerradaPor,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      tokenJwtId: json['token_jwt_id'] as String?,
      ipAddress: json['ip_address'] as String,
      userAgent: json['user_agent'] as String?,
      dispositivo: json['dispositivo'] as String?,
      inicioSesion: DateTime.parse(json['inicio_sesion'] as String),
      finSesion: json['fin_sesion'] != null
          ? DateTime.parse(json['fin_sesion'] as String)
          : null,
      activa: json['activa'] as bool,
      cerradaPor: json['cerrada_por'] as String?,
    );
  }
}
