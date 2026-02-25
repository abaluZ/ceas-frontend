/// Excepciones personalizadas de la aplicación
/// 
/// ⚠️ SEGURIDAD: Los mensajes de error no deben exponer información sensible
/// como rutas internas, tokens, o detalles técnicos del sistema.
abstract class AppException implements Exception {
  final String message;
  final String? code;

  const AppException(this.message, {this.code});

  @override
  String toString() => message;
}

/// Error de autenticación
class AuthenticationException extends AppException {
  const AuthenticationException(super.message, {super.code});
}

/// Error de autorización (permisos)
class AuthorizationException extends AppException {
  const AuthorizationException(super.message, {super.code});
}

/// Error de red
class NetworkException extends AppException {
  const NetworkException(super.message, {super.code});
}

/// Error de validación
class ValidationException extends AppException {
  const ValidationException(super.message, {super.code});
}

/// Error del servidor
class ServerException extends AppException {
  final int? statusCode;
  
  const ServerException(super.message, {super.code, this.statusCode});
}

/// Error de almacenamiento
class StorageException extends AppException {
  const StorageException(super.message, {super.code});
}

/// Error desconocido
class UnknownException extends AppException {
  const UnknownException(super.message, {super.code});
}
