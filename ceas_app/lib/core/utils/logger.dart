import 'package:logger/logger.dart';

/// Logger centralizado de la aplicación
/// 
/// ⚠️ SEGURIDAD: 
/// - No registrar datos sensibles (contraseñas, tokens completos, datos médicos)
/// - En producción, usar nivel de log apropiado
/// - Considerar enviar logs críticos a servicio de monitoreo
class AppLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,        // capturar stack trace en cada log es muy caro en debug
      errorMethodCount: 8,
      lineLength: 120,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
    level: Level.debug, // Cambiar a Level.warning en producción
  );

  /// Log de debug (solo desarrollo)
  static void d(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.d(message, error: error, stackTrace: stackTrace);
  }

  /// Log de información
  static void i(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.i(message, error: error, stackTrace: stackTrace);
  }

  /// Log de advertencia
  static void w(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.w(message, error: error, stackTrace: stackTrace);
  }

  /// Log de error
  static void e(String message, [dynamic error, StackTrace? stackTrace]) {
    _logger.e(message, error: error, stackTrace: stackTrace);
  }

  /// Log de eventos de seguridad (sin datos sensibles)
  static void security(String event, {Map<String, dynamic>? metadata}) {
    // Filtrar datos sensibles antes de loguear
    final safeMetadata = _sanitizeMetadata(metadata);
    _logger.i('🔒 SECURITY: $event', error: safeMetadata);
  }

  /// Sanitiza metadata removiendo datos sensibles
  static Map<String, dynamic>? _sanitizeMetadata(Map<String, dynamic>? metadata) {
    if (metadata == null) return null;
    
    final sanitized = Map<String, dynamic>.from(metadata);
    final sensitiveKeys = ['password', 'token', 'accessToken', 'refreshToken', 'email', 'phone'];
    
    for (final key in sensitiveKeys) {
      if (sanitized.containsKey(key)) {
        sanitized[key] = '***REDACTED***';
      }
    }
    
    return sanitized;
  }
}
