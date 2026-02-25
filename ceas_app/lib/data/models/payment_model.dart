/// Modelo de Pago
class PaymentModel {
  final String id;
  final String usuarioId;
  final double monto;
  final String moneda;
  final String metodoPago;
  final String estado;
  final DateTime? fechaPago;
  final DateTime createdAt;
  final String? concepto;
  final String? notas;
  
  // Campos relacionados (opcionales)
  final String? usuarioEmail;
  final String? usuarioNombre;
  final String? usuarioApellido;

  PaymentModel({
    required this.id,
    required this.usuarioId,
    required this.monto,
    required this.moneda,
    required this.metodoPago,
    required this.estado,
    this.fechaPago,
    required this.createdAt,
    this.concepto,
    this.notas,
    this.usuarioEmail,
    this.usuarioNombre,
    this.usuarioApellido,
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    final rawMonto = json['monto'];
    try {
      return PaymentModel(
        id: json['id']?.toString() ?? '',
        usuarioId: json['usuario_id']?.toString() ?? '',
        monto: rawMonto is num
            ? rawMonto.toDouble()
            : double.tryParse(rawMonto?.toString() ?? '') ?? 0.0,
        moneda: json['moneda']?.toString() ?? 'BOB',
        metodoPago: json['metodo_pago']?.toString() ?? '',
        estado: json['estado']?.toString() ?? 'pendiente',
        fechaPago: json['fecha_pago'] != null
            ? DateTime.tryParse(json['fecha_pago'].toString())
            : null,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
            : DateTime.now(),
        concepto: json['concepto']?.toString(),
        notas: json['notas']?.toString(),
        usuarioEmail: json['usuario_email']?.toString(),
        usuarioNombre: json['usuario_nombre']?.toString(),
        usuarioApellido: json['usuario_apellido']?.toString(),
      );
    } catch (e) {
      // Si hay error en el parsing, retornar un modelo con valores por defecto
      return PaymentModel(
        id: json['id']?.toString() ?? '',
        usuarioId: json['usuario_id']?.toString() ?? '',
        monto: 0.0,
        moneda: 'BOB',
        metodoPago: '',
        estado: 'pendiente',
        fechaPago: null,
        createdAt: DateTime.now(),
        concepto: json['concepto']?.toString(),
        notas: json['notas']?.toString(),
      );
    }
  }
  
  String get usuarioNombreCompleto {
    if (usuarioNombre != null && usuarioApellido != null) {
      return '$usuarioNombre $usuarioApellido';
    }
    return usuarioEmail ?? usuarioId;
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'usuario_id': usuarioId,
      'monto': monto,
      'moneda': moneda,
      'metodo_pago': metodoPago,
      'estado': estado,
      'fecha_pago': fechaPago?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'concepto': concepto,
      'notas': notas,
    };
  }
}

/// Modelo de Acciones del Campo Ecuestre
class AccionesCampoModel {
  final String id;
  final String usuarioId;
  final int numeroAcciones;
  final double valorAccion;
  final double valorTotal;
  final DateTime? fechaAdquisicion;
  final DateTime fechaUltimaActualizacion;
  final String? notas;
  
  // Campos relacionados (opcionales, pueden venir del backend)
  final String? usuarioEmail;
  final String? usuarioNombre;
  final String? usuarioApellido;

  AccionesCampoModel({
    required this.id,
    required this.usuarioId,
    required this.numeroAcciones,
    required this.valorAccion,
    required this.valorTotal,
    this.fechaAdquisicion,
    required this.fechaUltimaActualizacion,
    this.notas,
    this.usuarioEmail,
    this.usuarioNombre,
    this.usuarioApellido,
  });

  factory AccionesCampoModel.fromJson(Map<String, dynamic> json) {
    final rawNumeroAcciones = json['numero_acciones'];
    final rawValorAccion = json['valor_accion'];
    final rawValorTotal = json['valor_total'];

    return AccionesCampoModel(
      id: json['id'] as String,
      usuarioId: json['usuario_id'] as String,
      numeroAcciones: rawNumeroAcciones is int
          ? rawNumeroAcciones
          : int.tryParse(rawNumeroAcciones?.toString() ?? '') ?? 0,
      valorAccion: rawValorAccion is num
          ? rawValorAccion.toDouble()
          : double.tryParse(rawValorAccion?.toString() ?? '') ?? 0,
      valorTotal: rawValorTotal is num
          ? rawValorTotal.toDouble()
          : double.tryParse(rawValorTotal?.toString() ?? '') ?? 0,
      fechaAdquisicion: json['fecha_adquisicion'] != null
          ? DateTime.parse(json['fecha_adquisicion'] as String)
          : null,
      fechaUltimaActualizacion:
          DateTime.parse(json['fecha_ultima_actualizacion'] as String),
      notas: json['notas'] as String?,
      usuarioEmail: json['usuario_email'] as String?,
      usuarioNombre: json['usuario_nombre'] as String?,
      usuarioApellido: json['usuario_apellido'] as String?,
    );
  }
  
  String get usuarioNombreCompleto {
    if (usuarioNombre != null && usuarioApellido != null) {
      return '$usuarioNombre $usuarioApellido';
    }
    return usuarioEmail ?? usuarioId;
  }
}

/// Modelo de Valor de Acciones
class ValorAccionesModel {
  final double valorAccion;
  final DateTime? fechaUltimaActualizacion;

  ValorAccionesModel({
    required this.valorAccion,
    this.fechaUltimaActualizacion,
  });

  factory ValorAccionesModel.fromJson(Map<String, dynamic> json) {
    final rawValorAccion = json['valor_accion'];
    return ValorAccionesModel(
      valorAccion: rawValorAccion is num
          ? rawValorAccion.toDouble()
          : double.tryParse(rawValorAccion?.toString() ?? '') ?? 0,
      fechaUltimaActualizacion: json['fecha_ultima_actualizacion'] != null
          ? DateTime.parse(json['fecha_ultima_actualizacion'] as String)
          : null,
    );
  }
}
