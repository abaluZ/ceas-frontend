import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/user_model.dart';
import 'api_service.dart';
import 'storage_service.dart';

/// Servicio de autenticación
/// 
/// ⚠️ SEGURIDAD:
/// - Nunca almacena contraseñas
/// - Maneja tokens de forma segura
/// - Registra eventos de autenticación
class AuthService {
  final ApiService apiService;
  final StorageService storageService;

  AuthService({
    required this.apiService,
    required this.storageService,
  });

  /// Inicia sesión
  /// 
  /// ⚠️ SEGURIDAD: La contraseña se envía al backend pero nunca se almacena
  Future<UserModel> login({
    required String email,
    required String password,
    String? dispositivo,
  }) async {
    try {
      AppLogger.security('Intento de login', metadata: {'email': email});

      final response = await apiService.post(
        ApiConstants.loginEndpoint,
        data: {
          'email': email,
          'password': password,
          'dispositivo': dispositivo ?? 'mobile',
        },
      );

      final accessToken = response.data['accessToken'] as String;
      final refreshToken = response.data['refreshToken'] as String;
      final userData = response.data['user'] as Map<String, dynamic>;

      // Guardar tokens de forma segura
      await storageService.saveAccessToken(accessToken);
      await storageService.saveRefreshToken(refreshToken);

      // Guardar información del usuario (no sensible)
      final user = UserModel.fromJson(userData);
      await storageService.saveUserInfo(
        userId: user.id,
        email: user.email,
        roles: user.roles,
      );

      AppLogger.security('Login exitoso', metadata: {'userId': user.id});
      return user;
    } catch (e) {
      AppLogger.e('Error en login', e);
      rethrow;
    }
  }

  /// Refresca el token de acceso
  Future<void> refreshToken() async {
    try {
      final refreshToken = await storageService.getRefreshToken();
      if (refreshToken == null) {
        throw AuthenticationException('No hay refresh token disponible');
      }

      final response = await apiService.post(
        ApiConstants.refreshEndpoint,
        data: {'refreshToken': refreshToken},
      );

      final newAccessToken = response.data['accessToken'] as String;
      final newRefreshToken = response.data['refreshToken'] as String?;

      await storageService.saveAccessToken(newAccessToken);
      if (newRefreshToken != null) {
        await storageService.saveRefreshToken(newRefreshToken);
      }

      AppLogger.security('Token refrescado exitosamente');
    } catch (e) {
      AppLogger.e('Error refrescando token', e);
      await logout(); // Limpiar sesión si el refresh falla
      rethrow;
    }
  }

  /// Cierra sesión
  Future<void> logout() async {
    try {
      final refreshToken = await storageService.getRefreshToken();
      
      if (refreshToken != null) {
        try {
          await apiService.post(
            ApiConstants.logoutEndpoint,
            data: {'refreshToken': refreshToken},
          );
        } catch (e) {
          // Continuar con limpieza local aunque el logout remoto falle
          AppLogger.w('Error en logout remoto, limpiando localmente', e);
        }
      }

      // Limpiar todos los datos locales
      await storageService.clearAll();
      AppLogger.security('Logout exitoso');
    } catch (e) {
      AppLogger.e('Error en logout', e);
      // Asegurar limpieza local incluso si hay error
      await storageService.clearAll();
      rethrow;
    }
  }

  /// Verifica si hay una sesión activa
  Future<bool> isAuthenticated() async {
    final token = await storageService.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  /// Obtiene el usuario actual desde storage
  Future<UserModel?> getCurrentUser() async {
    try {
      final userId = await storageService.getUserId();
      
      if (userId == null) {
        return null;
      }

      // Obtener información completa del backend
      final response = await apiService.get(ApiConstants.usersMeEndpoint);
      return UserModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo usuario actual', e);
      return null;
    }
  }
}
