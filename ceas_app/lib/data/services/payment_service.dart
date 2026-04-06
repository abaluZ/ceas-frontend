//import '../../../core/constants/api_constants.dart';
//import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/payment_model.dart';
import 'api_service.dart';

/// Servicio de pagos
class PaymentService {
  final ApiService apiService;

  PaymentService({required this.apiService});

  /// Obtiene pagos pendientes
  Future<List<PaymentModel>> getPendingPayments() async {
    try {
      final response = await apiService.get('/payments/my/pending');
      final data = response.data['payments'] as List<dynamic>?;
      if (data == null) return [];
      return data.map((json) => PaymentModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo pagos pendientes', e);
      return [];
    }
  }

  /// Obtiene pagos al día
  Future<List<PaymentModel>> getTodayPayments() async {
    try {
      final response = await apiService.get('/payments/my/today');
      final data = response.data['payments'] as List<dynamic>?;
      if (data == null) return [];
      return data.map((json) => PaymentModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo pagos al día', e);
      return [];
    }
  }

  /// Obtiene pagos recientes
  Future<List<PaymentModel>> getRecentPayments({int limit = 10}) async {
    try {
      final response = await apiService.get('/payments/my/recent?limit=$limit');
      final data = response.data['payments'] as List<dynamic>?;
      if (data == null) return [];
      return data.map((json) => PaymentModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo pagos recientes', e);
      return [];
    }
  }

  /// Obtiene el valor actual de las acciones del campo ecuestre
  Future<ValorAccionesModel> getAccionesCampoEcuestreValue() async {
    try {
      final response = await apiService.get('/payments/acciones/valor');
      if (response.data == null) {
        return ValorAccionesModel(
          valorAccion: 0,
          fechaUltimaActualizacion: null,
        );
      }
      return ValorAccionesModel.fromJson(response.data);
    } catch (e) {
      return ValorAccionesModel(valorAccion: 0, fechaUltimaActualizacion: null);
    }
  }

  /// Obtiene las acciones del usuario
  Future<AccionesCampoModel?> getUserAcciones() async {
    try {
      final response = await apiService.get('/payments/acciones/my');
      // Si la respuesta es null o no tiene acciones, retornar null (usuario sin acciones)
      if (response.data == null) {
        return null;
      }
      final accionesData = response.data['acciones'];
      if (accionesData == null) {
        return null;
      }
      return AccionesCampoModel.fromJson(accionesData);
    } catch (e) {
      // Retornar null silenciosamente para cualquier error para evitar logs ruidosos
      // Esto asume que si falla es porque no tiene acciones o hay un problema que
      // no debe impedir el funcionamiento del resto de la app
      return null;
    }
  }

  /// Obtiene el historial completo de pagos
  Future<Map<String, dynamic>> getPaymentHistory({
    int page = 1,
    int limit = 20,
  }) async {
    try {
      final response = await apiService.get(
        '/payments/my/history?page=$page&limit=$limit',
      );

      // Manejar respuesta null o vacía
      if (response.data == null) {
        AppLogger.d('Respuesta del backend es null');
        return {
          'payments': <PaymentModel>[],
          'pagination': {
            'page': page,
            'limit': limit,
            'total': 0,
            'totalPages': 0,
          },
        };
      }

      final paymentsData = response.data['payments'] as List<dynamic>?;
      final payments = <PaymentModel>[];

      if (paymentsData != null && paymentsData.isNotEmpty) {
        for (var item in paymentsData) {
          try {
            if (item is Map<String, dynamic>) {
              payments.add(PaymentModel.fromJson(item));
            }
          } catch (e, stackTrace) {
            AppLogger.e('Error parseando pago individual', e, stackTrace);
            // Continuar con el siguiente pago
          }
        }
      }

      final pagination = response.data['pagination'] as Map<String, dynamic>?;

      return {
        'payments': payments,
        'pagination':
            pagination ??
            {
              'page': page,
              'limit': limit,
              'total': payments.length,
              'totalPages': payments.isEmpty ? 0 : 1,
            },
      };
    } catch (e, stackTrace) {
      // Manejar cualquier otro error
      final errorMessage = e.toString();
      AppLogger.e(
        'Error obteniendo historial de pagos: $errorMessage',
        e,
        stackTrace,
      );
      // Retornar estructura vacía en lugar de rethrow para evitar crash
      return {
        'payments': <PaymentModel>[],
        'pagination': {
          'page': page,
          'limit': limit,
          'total': 0,
          'totalPages': 0,
        },
      };
    }
  }

  /// Actualiza el valor de las acciones del campo ecuestre
  Future<ValorAccionesModel> updateAccionesValue(double nuevoValor) async {
    try {
      final response = await apiService.put(
        '/payments/acciones/valor',
        data: {'valor_accion': nuevoValor},
      );
      return ValorAccionesModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error actualizando valor de acciones', e);
      rethrow;
    }
  }

  /// Crea o actualiza acciones de un usuario
  Future<AccionesCampoModel> upsertUserAcciones({
    required String usuarioId,
    required int numeroAcciones,
    required double valorAccion,
    String? fechaAdquisicion,
    String? notas,
  }) async {
    try {
      final response = await apiService.put(
        '/payments/acciones/usuario',
        data: {
          'usuario_id': usuarioId,
          'numero_acciones': numeroAcciones,
          'valor_accion': valorAccion,
          'fecha_adquisicion': fechaAdquisicion,
          'notas': notas,
        },
      );
      return AccionesCampoModel.fromJson(response.data['acciones']);
    } catch (e) {
      AppLogger.e('Error guardando acciones del usuario', e);
      rethrow;
    }
  }

  /// Crea un nuevo pago
  Future<PaymentModel> createPayment({
    required double monto,
    required String metodoPago,
    required String concepto,
    String? numeroTransaccion,
    String? referenciaPago,
    DateTime? fechaPago,
    String estado = 'pendiente',
    String? notas,
  }) async {
    try {
      final response = await apiService.post(
        '/payments',
        data: {
          'monto': monto,
          'metodo_pago': metodoPago,
          'concepto': concepto,
          'numero_transaccion': numeroTransaccion,
          'referencia_pago': referenciaPago,
          'fecha_pago': fechaPago?.toIso8601String(),
          'estado': estado,
          'notas': notas,
        },
      );
      return PaymentModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error creando pago', e);
      rethrow;
    }
  }

  /// Actualiza un pago
  Future<PaymentModel> updatePayment({
    required String id,
    double? monto,
    String? metodoPago,
    String? concepto,
    String? numeroTransaccion,
    String? referenciaPago,
    DateTime? fechaPago,
    String? estado,
    String? notas,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (monto != null) data['monto'] = monto;
      if (metodoPago != null) data['metodo_pago'] = metodoPago;
      if (concepto != null) data['concepto'] = concepto;
      if (numeroTransaccion != null)
        data['numero_transaccion'] = numeroTransaccion;
      if (referenciaPago != null) data['referencia_pago'] = referenciaPago;
      if (fechaPago != null) data['fecha_pago'] = fechaPago.toIso8601String();
      if (estado != null) data['estado'] = estado;
      if (notas != null) data['notas'] = notas;

      final response = await apiService.patch('/payments/$id', data: data);
      return PaymentModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error actualizando pago', e);
      rethrow;
    }
  }

  /// Elimina un pago (soft delete, solo para administradores)
  Future<void> deletePayment(String id) async {
    try {
      await apiService.delete('/payments/$id');
    } catch (e) {
      AppLogger.e('Error eliminando pago', e);
      rethrow;
    }
  }

  /// Obtiene un pago por ID
  Future<PaymentModel> getPaymentById(String id) async {
    try {
      final response = await apiService.get('/payments/$id');
      return PaymentModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo pago por ID', e);
      rethrow;
    }
  }

  /// Obtiene todas las acciones del campo ecuestre (solo para administradores)
  Future<Map<String, dynamic>> getAllAcciones({
    int page = 1,
    int limit = 100,
  }) async {
    try {
      final response = await apiService.get(
        '/payments/acciones?page=$page&limit=$limit',
      );
      final List<dynamic> accionesData =
          response.data['acciones'] as List<dynamic>? ?? [];
      final acciones = accionesData
          .map((json) => AccionesCampoModel.fromJson(json))
          .toList();

      return {
        'acciones': acciones,
        'pagination':
            response.data['pagination'] ??
            {
              'page': page,
              'limit': limit,
              'total': acciones.length,
              'totalPages': acciones.isEmpty ? 0 : 1,
            },
      };
    } catch (e) {
      AppLogger.e('Error obteniendo todas las acciones', e);
      return {
        'acciones': <AccionesCampoModel>[],
        'pagination': {
          'page': page,
          'limit': limit,
          'total': 0,
          'totalPages': 0,
        },
      };
    }
  }

  /// Obtiene una acción por ID
  Future<AccionesCampoModel> getAccionById(String id) async {
    try {
      final response = await apiService.get('/payments/acciones/$id');
      return AccionesCampoModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo acción por ID', e);
      rethrow;
    }
  }

  /// Elimina una acción (soft delete, solo para administradores)
  Future<void> deleteAccion(String id) async {
    try {
      await apiService.delete('/payments/acciones/$id');
    } catch (e) {
      AppLogger.e('Error eliminando acción', e);
      rethrow;
    }
  }

  /// Obtiene todos los pagos (solo para administradores)
  Future<Map<String, dynamic>> getAllPayments({
    int page = 1,
    int limit = 100,
    String? estado,
    String? usuarioId,
  }) async {
    try {
      String url = '/payments?page=$page&limit=$limit';
      if (estado != null) url += '&estado=$estado';
      if (usuarioId != null) url += '&usuario_id=$usuarioId';

      final response = await apiService.get(url);
      final List<dynamic> paymentsData =
          response.data['payments'] as List<dynamic>? ?? [];
      final payments = paymentsData
          .map((json) => PaymentModel.fromJson(json))
          .toList();

      return {
        'payments': payments,
        'pagination':
            response.data['pagination'] ??
            {
              'page': page,
              'limit': limit,
              'total': payments.length,
              'totalPages': payments.isEmpty ? 0 : 1,
            },
      };
    } catch (e) {
      AppLogger.e('Error obteniendo todos los pagos', e);
      rethrow;
    }
  }
}
