import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/audit_model.dart';
import 'api_service.dart';

/// Servicio de auditoría
class AuditService {
  final ApiService apiService;

  AuditService({required this.apiService});

  /// Obtiene logs de auditoría con filtros opcionales
  Future<Map<String, dynamic>> getAuditLogs({
    int page = 1,
    int limit = 50,
    String? entidad,
    String? usuarioId,
    String? accion,
    String? resultado,
    String? fechaDesde,
    String? fechaHasta,
  }) async {
    try {
      String url = '/audit/logs?page=$page&limit=$limit';
      if (entidad != null) url += '&entidad=$entidad';
      if (usuarioId != null) url += '&usuario_id=$usuarioId';
      if (accion != null) url += '&accion=$accion';
      if (resultado != null) url += '&resultado=$resultado';
      if (fechaDesde != null) url += '&fecha_desde=$fechaDesde';
      if (fechaHasta != null) url += '&fecha_hasta=$fechaHasta';

      final response = await apiService.get(url);
      final List<dynamic> logsData = response.data['logs'] as List<dynamic>;
      final logs = logsData.map((json) => AuditLogModel.fromJson(json)).toList();

      return {
        'logs': logs,
        'pagination': response.data['pagination'],
      };
    } catch (e) {
      AppLogger.e('Error obteniendo logs de auditoría', e);
      rethrow;
    }
  }

  /// Obtiene sesiones con filtros opcionales
  Future<Map<String, dynamic>> getSessions({
    int page = 1,
    int limit = 50,
    String? usuarioId,
    bool? activa,
  }) async {
    try {
      String url = '/audit/sessions?page=$page&limit=$limit';
      if (usuarioId != null) url += '&usuario_id=$usuarioId';
      if (activa != null) url += '&activa=$activa';

      final response = await apiService.get(url);
      final List<dynamic> sessionsData =
          response.data['sessions'] as List<dynamic>;
      final sessions =
          sessionsData.map((json) => SessionModel.fromJson(json)).toList();

      return {
        'sessions': sessions,
        'pagination': response.data['pagination'],
      };
    } catch (e) {
      AppLogger.e('Error obteniendo sesiones', e);
      rethrow;
    }
  }
}
