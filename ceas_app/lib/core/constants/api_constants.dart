/// Constantes de API
/// 
/// ⚠️ SEGURIDAD: Nunca hardcodear URLs, tokens o secrets aquí.
/// Usar variables de entorno o flutter_dotenv para valores sensibles.
/// 
/// Este archivo solo contiene constantes de configuración no sensibles.
class ApiConstants {
  // Base URL se obtiene de .env en tiempo de ejecución
  // Por defecto para desarrollo local
  static const String defaultBaseUrl = 'http://localhost:3000/api';
  
  // Timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const Duration sendTimeout = Duration(seconds: 30);

  // Endpoints
  static const String loginEndpoint = '/auth/login';
  static const String refreshEndpoint = '/auth/refresh';
  static const String logoutEndpoint = '/auth/logout';

  static const String twoFaStatusEndpoint = '/auth/2fa/status';
  static const String twoFaSetupEndpoint = '/auth/2fa/setup';
  static const String twoFaActivarEndpoint = '/auth/2fa/activar';
  static const String twoFaVerificarEndpoint = '/auth/2fa/verificar';
  static const String twoFaDeshabilitarEndpoint = '/auth/2fa/deshabilitar';
  
  static const String usersEndpoint = '/users';
  static const String usersMeEndpoint = '/users/me';
  
  static const String paymentsEndpoint = '/payments';
  static const String paymentsMyEndpoint = '/payments/my';
  
  static const String servicesEndpoint = '/services';
  
  static const String reservationsEndpoint = '/reservations';
  static const String reservationsMyEndpoint = '/reservations/my';
  
  static const String publicationsEndpoint = '/publications';
  
  static const String auditLogsEndpoint = '/audit/logs';
  static const String auditSessionsEndpoint = '/audit/sessions';

  // Headers
  static const String authorizationHeader = 'Authorization';
  static const String bearerPrefix = 'Bearer ';
  static const String contentTypeHeader = 'Content-Type';
  static const String applicationJson = 'application/json';
}
