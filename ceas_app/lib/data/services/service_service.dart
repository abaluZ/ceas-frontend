import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/service_model.dart';
import 'api_service.dart';

/// Servicio de servicios del club
class ServiceService {
  final ApiService apiService;

  ServiceService({required this.apiService});

  /// Obtiene todos los servicios, opcionalmente filtrados por categoría
  Future<List<ServiceModel>> getServices({String? categoria}) async {
    try {
      final url = categoria != null
          ? '/services?categoria=$categoria'
          : '/services';
      final response = await apiService.get(url);
      final List<dynamic> data = response.data['services'] as List<dynamic>;
      return data.map((json) => ServiceModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo servicios', e);
      rethrow;
    }
  }

  /// Obtiene servicios por categoría específica
  Future<List<ServiceModel>> getServicesByCategory(String categoria) async {
    return getServices(categoria: categoria);
  }

  /// Obtiene un servicio por ID
  Future<ServiceModel> getServiceById(String id) async {
    try {
      final response = await apiService.get('/services/$id');
      return ServiceModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo servicio por ID', e);
      rethrow;
    }
  }

  /// Crea un nuevo servicio
  Future<ServiceModel> createService({
    required String nombre,
    String? descripcion,
    required String categoria,
    required double precio,
    String moneda = 'BOB',
    int? duracionMinutos,
    int? capacidadMaxima,
    bool activo = true,
  }) async {
    try {
      final response = await apiService.post(
        '/services',
        data: {
          'nombre': nombre,
          'descripcion': descripcion,
          'categoria': categoria,
          'precio': precio,
          'moneda': moneda,
          'duracion_minutos': duracionMinutos,
          'capacidad_maxima': capacidadMaxima,
          'activo': activo,
        },
      );
      return ServiceModel.fromJson(response.data['service'] as Map<String, dynamic>);
    } catch (e) {
      AppLogger.e('Error creando servicio', e);
      rethrow;
    }
  }

  /// Actualiza un servicio
  Future<ServiceModel> updateService({
    required String id,
    String? nombre,
    String? descripcion,
    String? categoria,
    double? precio,
    String? moneda,
    int? duracionMinutos,
    int? capacidadMaxima,
    bool? activo,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (nombre != null) data['nombre'] = nombre;
      if (descripcion != null) data['descripcion'] = descripcion;
      if (categoria != null) data['categoria'] = categoria;
      if (precio != null) data['precio'] = precio;
      if (moneda != null) data['moneda'] = moneda;
      if (duracionMinutos != null) data['duracion_minutos'] = duracionMinutos;
      if (capacidadMaxima != null) data['capacidad_maxima'] = capacidadMaxima;
      if (activo != null) data['activo'] = activo;

      final response = await apiService.patch('/services/$id', data: data);
      return ServiceModel.fromJson(response.data['service'] as Map<String, dynamic>);
    } catch (e) {
      AppLogger.e('Error actualizando servicio', e);
      rethrow;
    }
  }

  /// Elimina un servicio (soft delete)
  Future<void> deleteService(String id) async {
    try {
      await apiService.delete('/services/$id');
    } catch (e) {
      AppLogger.e('Error eliminando servicio', e);
      rethrow;
    }
  }
}
