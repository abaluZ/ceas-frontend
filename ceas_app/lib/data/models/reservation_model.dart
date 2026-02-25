/// Modelo de Reserva
class ReservationModel {
  final String id;
  final String usuarioId;
  final String servicioId;
  final DateTime fechaReserva;
  final DateTime? fechaFin;
  final String estado; // pendiente, confirmada, cancelada, completada
  final int numeroPersonas;
  final String? notas;
  final String? pagoId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  
  // Campos relacionados (opcionales, pueden venir del backend)
  final String? servicioNombre;
  final String? servicioCategoria;
  final String? usuarioEmail;
  final String? usuarioNombre;

  ReservationModel({
    required this.id,
    required this.usuarioId,
    required this.servicioId,
    required this.fechaReserva,
    this.fechaFin,
    required this.estado,
    required this.numeroPersonas,
    this.notas,
    this.pagoId,
    required this.createdAt,
    this.updatedAt,
    this.servicioNombre,
    this.servicioCategoria,
    this.usuarioEmail,
    this.usuarioNombre,
  });

  factory ReservationModel.fromJson(Map<String, dynamic> json) {
    return ReservationModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      servicioId: json['servicio_id'] as String,
      fechaReserva: DateTime.parse(json['fecha_reserva'] as String),
      fechaFin: json['fecha_fin'] != null
          ? DateTime.parse(json['fecha_fin'] as String)
          : null,
      estado: json['estado'] as String,
      numeroPersonas: json['numero_personas'] as int? ?? 1,
      notas: json['notas'] as String?,
      pagoId: json['pago_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'] as String)
          : null,
      servicioNombre: json['servicio_nombre'] as String?,
      servicioCategoria: json['servicio_categoria'] as String?,
      usuarioEmail: json['usuario_email'] as String?,
      usuarioNombre: json['usuario_nombre'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'servicio_id': servicioId,
      'fecha_reserva': fechaReserva.toIso8601String(),
      'fecha_fin': fechaFin?.toIso8601String(),
      'estado': estado,
      'numero_personas': numeroPersonas,
      'notas': notas,
      'pago_id': pagoId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
    };
  }
}
