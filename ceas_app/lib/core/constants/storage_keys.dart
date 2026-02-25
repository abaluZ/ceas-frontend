/// Claves para almacenamiento seguro
/// 
/// ⚠️ SEGURIDAD: Estas claves se usan con flutter_secure_storage
/// que encripta los datos usando el Keychain (iOS) o Keystore (Android).
/// 
/// Nunca almacenar contraseñas en texto plano.
/// Solo almacenar tokens de acceso y refresh tokens.
class StorageKeys {
  // Tokens de autenticación
  static const String accessToken = 'access_token';
  static const String refreshToken = 'refresh_token';
  
  // Información del usuario (no sensible)
  static const String userId = 'user_id';
  static const String userEmail = 'user_email';
  static const String userRoles = 'user_roles';
  
  // Configuración
  static const String rememberSession = 'remember_session';
  static const String selectedRole = 'selected_role'; // Solo para demo/testing
  
  // ⚠️ NUNCA almacenar:
  // - Contraseñas
  // - Datos médicos sin encriptar
  // - Datos financieros sin encriptar
}
