/// Modelo de Servicio del Club
class ServiceModel {
  final String id;
  final String nombre;
  final String? descripcion;
  final String categoria;
  final double precio;
  final String moneda;
  final int? duracionMinutos;
  final int? capacidadMaxima;
  final bool activo;
  final DateTime createdAt;

  ServiceModel({
    required this.id,
    required this.nombre,
    this.descripcion,
    required this.categoria,
    required this.precio,
    required this.moneda,
    this.duracionMinutos,
    this.capacidadMaxima,
    required this.activo,
    required this.createdAt,
  });

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    final rawPrecio = json['precio'];
    final rawDuracion = json['duracion_minutos'];
    final rawCapacidad = json['capacidad_maxima'];

    return ServiceModel(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      descripcion: json['descripcion'] as String?,
      categoria: json['categoria'] as String,
      precio: rawPrecio is num
          ? rawPrecio.toDouble()
          : double.tryParse(rawPrecio?.toString() ?? '') ?? 0,
      moneda: json['moneda'] as String? ?? 'BOB',
      duracionMinutos: rawDuracion is int
          ? rawDuracion
          : int.tryParse(rawDuracion?.toString() ?? ''),
      capacidadMaxima: rawCapacidad is int
          ? rawCapacidad
          : int.tryParse(rawCapacidad?.toString() ?? ''),
      activo: json['activo'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'categoria': categoria,
      'precio': precio,
      'moneda': moneda,
      'duracion_minutos': duracionMinutos,
      'capacidad_maxima': capacidadMaxima,
      'activo': activo,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
