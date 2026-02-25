/// Modelo de Publicación
class PublicationModel {
  final String id;
  final String titulo;
  final String contenido;
  final String tipo; // noticia, evento, anuncio
  final String autorId;
  final String? categoria; // deportivo, hotel, comedor, general, mantenimiento
  final String? imagenUrl;
  final DateTime? fechaPublicacion;
  final DateTime? fechaExpiracion;
  final String estado; // borrador, publicada, archivada
  final String visibilidad; // publica, privada, por_rol
  final DateTime createdAt;

  PublicationModel({
    required this.id,
    required this.titulo,
    required this.contenido,
    required this.tipo,
    required this.autorId,
    this.categoria,
    this.imagenUrl,
    this.fechaPublicacion,
    this.fechaExpiracion,
    required this.estado,
    required this.visibilidad,
    required this.createdAt,
  });

  factory PublicationModel.fromJson(Map<String, dynamic> json) {
    return PublicationModel(
      id: json['id'] as String,
      titulo: json['titulo'] as String,
      contenido: json['contenido'] as String,
      tipo: json['tipo'] as String,
      autorId: json['autor_id'] as String,
      categoria: json['categoria'] as String?,
      imagenUrl: json['imagen_url'] as String?,
      fechaPublicacion: json['fecha_publicacion'] != null
          ? DateTime.parse(json['fecha_publicacion'] as String)
          : null,
      fechaExpiracion: json['fecha_expiracion'] != null
          ? DateTime.parse(json['fecha_expiracion'] as String)
          : null,
      estado: json['estado'] as String,
      visibilidad: json['visibilidad'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'titulo': titulo,
      'contenido': contenido,
      'tipo': tipo,
      'autor_id': autorId,
      'categoria': categoria,
      'imagen_url': imagenUrl,
      'fecha_publicacion': fechaPublicacion?.toIso8601String(),
      'fecha_expiracion': fechaExpiracion?.toIso8601String(),
      'estado': estado,
      'visibilidad': visibilidad,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
