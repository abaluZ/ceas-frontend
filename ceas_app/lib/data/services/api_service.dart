import 'dart:async';
import 'package:dio/dio.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import 'storage_service.dart';

/// Servicio de API con interceptores de seguridad
/// 
/// ⚠️ SEGURIDAD:
/// - Interceptor para agregar tokens automáticamente
/// - Interceptor para refrescar tokens expirados
/// - Manejo seguro de errores sin exponer información sensible
class ApiService {
  final Dio dio;
  final StorageService storageService;
  bool _isRefreshing = false;
  final List<({Completer<Response> completer, RequestOptions options})> _pendingRequests = [];

  ApiService({
    required this.dio,
    required this.storageService,
  }) {
    _setupInterceptors();
  }

  void _setupInterceptors() {
    // Interceptor de request: Agrega token automáticamente
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Agregar token de acceso si existe
          final token = await storageService.getAccessToken();
          if (token != null) {
            options.headers[ApiConstants.authorizationHeader] =
                '${ApiConstants.bearerPrefix}$token';
          }

          AppLogger.d('Request: ${options.method} ${options.path}');
          return handler.next(options);
        },
        onError: (error, handler) async {
          final requestPath = error.requestOptions.path;
          final isAuthEndpoint = requestPath.contains('/auth/login') ||
              requestPath.contains('/auth/refresh') ||
              requestPath.contains('/auth/logout');

          // Manejar error 401 (token expirado)
          if (error.response?.statusCode == 401 && !isAuthEndpoint) {
            return _handle401Error(error, handler);
          }

          // Otros errores
          return handler.next(error);
        },
      ),
    );

    // Interceptor de respuesta: Logging seguro
    dio.interceptors.add(
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (object) {
          // Sanitizar logs para no exponer datos sensibles
          final logString = object.toString();
          if (logString.contains('password') ||
              logString.contains('token') ||
              logString.contains('accessToken')) {
            AppLogger.d('***REDACTED***');
          } else {
            AppLogger.d(logString);
          }
        },
      ),
    );
  }

  /// Maneja error 401 intentando refrescar el token
  Future<void> _handle401Error(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    // Evitar múltiples refreshes simultáneos
    if (_isRefreshing) {
      // Agregar request a la cola
      final completer = Completer<Response>();
      _pendingRequests.add((completer: completer, options: error.requestOptions));
      return completer.future.then((response) => handler.resolve(response));
    }

    _isRefreshing = true;

    try {
      final refreshToken = await storageService.getRefreshToken();
      if (refreshToken == null) {
        throw AuthenticationException('No hay refresh token disponible');
      }

      // Intentar refrescar token
      final response = await dio.post(
        ApiConstants.refreshEndpoint,
        data: {'refreshToken': refreshToken},
      );

      final newAccessToken = response.data['accessToken'] as String;
      final newRefreshToken = response.data['refreshToken'] as String?;

      // Guardar nuevos tokens
      await storageService.saveAccessToken(newAccessToken);
      if (newRefreshToken != null) {
        await storageService.saveRefreshToken(newRefreshToken);
      }

      // Reintentar request original
      final opts = error.requestOptions;
      opts.headers[ApiConstants.authorizationHeader] =
          '${ApiConstants.bearerPrefix}$newAccessToken';

      final retryResponse = await dio.fetch(opts);

      // Resolver requests pendientes
      for (final pending in _pendingRequests) {
        pending.options.headers[ApiConstants.authorizationHeader] =
            '${ApiConstants.bearerPrefix}$newAccessToken';
        final pendingResponse = await dio.fetch(pending.options);
        pending.completer.complete(pendingResponse);
      }
      _pendingRequests.clear();

      _isRefreshing = false;
      return handler.resolve(retryResponse);
    } catch (e) {
      _isRefreshing = false;
      _pendingRequests.clear();

      // Si el refresh falla, limpiar tokens y lanzar error
      await storageService.clearAll();
      AppLogger.security('Refresh token falló, limpiando sesión');
      
      return handler.reject(
        DioException(
          requestOptions: error.requestOptions,
          error: AuthenticationException('Sesión expirada. Por favor, inicia sesión nuevamente'),
        ),
      );
    }
  }

  /// GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// PATCH request
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  /// Maneja errores de Dio y los convierte en excepciones de la app
  AppException _handleDioError(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return NetworkException('Tiempo de espera agotado. Verifica tu conexión.');
    }

    if (error.type == DioExceptionType.connectionError) {
      return NetworkException('Error de conexión. Verifica tu internet.');
    }

    if (error.response != null) {
      final statusCode = error.response!.statusCode;
      final message = error.response!.data?['error'] as String? ??
          error.response!.data?['message'] as String? ??
          'Error del servidor';

      if (statusCode == 401) {
        return AuthenticationException(message);
      }

      if (statusCode == 403) {
        return AuthorizationException('No tienes permiso para realizar esta acción.');
      }

      if (statusCode == 404) {
        return ServerException('Recurso no encontrado', statusCode: statusCode);
      }

      if (statusCode! >= 500) {
        return ServerException('Error del servidor. Intenta más tarde.', statusCode: statusCode);
      }

      return ServerException(message, statusCode: statusCode);
    }

    return UnknownException('Error desconocido: ${error.message}');
  }
}
