import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/publication_model.dart';
import 'api_service.dart';

/// Servicio de publicaciones
class PublicationService {
  final ApiService apiService;

  PublicationService({required this.apiService});

  /// Obtiene publicaciones con filtros opcionales
  Future<Map<String, dynamic>> getPublications({
    int page = 1,
    int limit = 10,
    String? tipo,
    String? categoria,
  }) async {
    try {
      String url = '/publications?page=$page&limit=$limit';
      if (tipo != null) url += '&tipo=$tipo';
      if (categoria != null) url += '&categoria=$categoria';

      final response = await apiService.get(url);
      final List<dynamic> publicationsData =
          response.data['publications'] as List<dynamic>;
      final publications = publicationsData
          .map((json) => PublicationModel.fromJson(json))
          .toList();

      return {
        'publications': publications,
        'pagination': response.data['pagination'],
      };
    } catch (e) {
      AppLogger.e('Error obteniendo publicaciones', e);
      rethrow;
    }
  }

  /// Obtiene una publicación por ID
  Future<PublicationModel> getPublicationById(String id) async {
    try {
      final response = await apiService.get('/publications/$id');
      return PublicationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo publicación', e);
      rethrow;
    }
  }

  /// Crea una nueva publicación
  Future<PublicationModel> createPublication({
    required String titulo,
    required String contenido,
    required String tipo,
    String? categoria,
    String? imagenUrl,
    DateTime? fechaPublicacion,
    DateTime? fechaExpiracion,
    String estado = 'borrador',
    String visibilidad = 'publica',
  }) async {
    try {
      final response = await apiService.post(
        '/publications',
        data: {
          'titulo': titulo,
          'contenido': contenido,
          'tipo': tipo,
          'categoria': categoria,
          'imagen_url': imagenUrl,
          'fecha_publicacion': fechaPublicacion?.toIso8601String(),
          'fecha_expiracion': fechaExpiracion?.toIso8601String(),
          'estado': estado,
          'visibilidad': visibilidad,
        },
      );
      return PublicationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error creando publicación', e);
      rethrow;
    }
  }

  /// Actualiza una publicación
  Future<PublicationModel> updatePublication({
    required String id,
    String? titulo,
    String? contenido,
    String? tipo,
    String? categoria,
    String? imagenUrl,
    DateTime? fechaPublicacion,
    DateTime? fechaExpiracion,
    String? estado,
    String? visibilidad,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (titulo != null) data['titulo'] = titulo;
      if (contenido != null) data['contenido'] = contenido;
      if (tipo != null) data['tipo'] = tipo;
      if (categoria != null) data['categoria'] = categoria;
      if (imagenUrl != null) data['imagen_url'] = imagenUrl;
      if (fechaPublicacion != null) data['fecha_publicacion'] = fechaPublicacion.toIso8601String();
      if (fechaExpiracion != null) data['fecha_expiracion'] = fechaExpiracion.toIso8601String();
      if (estado != null) data['estado'] = estado;
      if (visibilidad != null) data['visibilidad'] = visibilidad;

      final response = await apiService.patch('/publications/$id', data: data);
      return PublicationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error actualizando publicación', e);
      rethrow;
    }
  }

  /// Elimina una publicación (soft delete)
  Future<void> deletePublication(String id) async {
    try {
      await apiService.delete('/publications/$id');
    } catch (e) {
      AppLogger.e('Error eliminando publicación', e);
      rethrow;
    }
  }
}
