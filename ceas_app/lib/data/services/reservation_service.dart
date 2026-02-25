import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/reservation_model.dart';
import 'api_service.dart';

/// Servicio de reservas
class ReservationService {
  final ApiService apiService;

  ReservationService({required this.apiService});

  /// Obtiene las reservas del usuario autenticado
  Future<Map<String, dynamic>> getMyReservations({
    int page = 1,
    int limit = 10,
  }) async {
    try {
      final response = await apiService.get(
        '/reservations/my?page=$page&limit=$limit',
      );
      final List<dynamic> reservationsData =
          response.data['reservations'] as List<dynamic>;
      final reservations = reservationsData
          .map((json) => ReservationModel.fromJson(json))
          .toList();

      return {
        'reservations': reservations,
        'pagination': response.data['pagination'],
      };
    } catch (e) {
      AppLogger.e('Error obteniendo mis reservas', e);
      rethrow;
    }
  }

  /// Obtiene todas las reservas (solo para administradores)
  Future<Map<String, dynamic>> getAllReservations({
    int page = 1,
    int limit = 10,
    String? estado,
    String? servicioId,
  }) async {
    try {
      String url = '/reservations?page=$page&limit=$limit';
      if (estado != null) url += '&estado=$estado';
      if (servicioId != null) url += '&servicio_id=$servicioId';

      final response = await apiService.get(url);
      final List<dynamic> reservationsData =
          response.data['reservations'] as List<dynamic>;
      final reservations = reservationsData
          .map((json) => ReservationModel.fromJson(json))
          .toList();

      return {
        'reservations': reservations,
        'pagination': response.data['pagination'],
      };
    } catch (e) {
      AppLogger.e('Error obteniendo todas las reservas', e);
      rethrow;
    }
  }

  /// Obtiene una reserva por ID
  Future<ReservationModel> getReservationById(String id) async {
    try {
      final response = await apiService.get('/reservations/$id');
      return ReservationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo reserva por ID', e);
      rethrow;
    }
  }

  /// Crea una nueva reserva
  Future<ReservationModel> createReservation({
    required String servicioId,
    required DateTime fechaReserva,
    DateTime? fechaFin,
    required int numeroPersonas,
    String? notas,
  }) async {
    try {
      final response = await apiService.post(
        '/reservations',
        data: {
          'servicio_id': servicioId,
          'fecha_reserva': fechaReserva.toIso8601String(),
          'fecha_fin': fechaFin?.toIso8601String(),
          'numero_personas': numeroPersonas,
          'notas': notas,
        },
      );
      return ReservationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error creando reserva', e);
      rethrow;
    }
  }

  /// Actualiza una reserva
  Future<ReservationModel> updateReservation({
    required String id,
    DateTime? fechaReserva,
    DateTime? fechaFin,
    int? numeroPersonas,
    String? notas,
    String? estado,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (fechaReserva != null) data['fecha_reserva'] = fechaReserva.toIso8601String();
      if (fechaFin != null) data['fecha_fin'] = fechaFin.toIso8601String();
      if (numeroPersonas != null) data['numero_personas'] = numeroPersonas;
      if (notas != null) data['notas'] = notas;
      if (estado != null) data['estado'] = estado;

      final response = await apiService.patch('/reservations/$id', data: data);
      return ReservationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error actualizando reserva', e);
      rethrow;
    }
  }

  /// Cancela una reserva
  Future<ReservationModel> cancelReservation(String id) async {
    try {
      final response = await apiService.patch('/reservations/$id/cancel');
      return ReservationModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error cancelando reserva', e);
      rethrow;
    }
  }

  /// Elimina una reserva (soft delete, solo para administradores)
  Future<void> deleteReservation(String id) async {
    try {
      await apiService.delete('/reservations/$id');
    } catch (e) {
      AppLogger.e('Error eliminando reserva', e);
      rethrow;
    }
  }
}
