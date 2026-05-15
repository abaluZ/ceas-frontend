import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/user_model.dart';
import 'api_service.dart';
import 'storage_service.dart';

/// Resultado del intento de login.
class LoginResult {
  final UserModel? user;
  final bool requires2FA;
  final String? tempToken;

  const LoginResult({this.user, this.requires2FA = false, this.tempToken});

  bool get success => user != null;
}

/// Servicio de autenticación
///
/// ⚠️ SEGURIDAD:
/// - Nunca almacena contraseñas
/// - El temp_token de 2FA NUNCA se persiste en storage
/// - Maneja tokens de forma segura
class AuthService {
  final ApiService apiService;
  final StorageService storageService;

  AuthService({
    required this.apiService,
    required this.storageService,
  });

  /// Inicia sesión.
  /// Devuelve [LoginResult] que puede indicar éxito directo o que se requiere 2FA.
  Future<LoginResult> login({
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

      final data = response.data as Map<String, dynamic>;

      // El servidor indica que se requiere verificación 2FA
      if (data['requiere_2fa'] == true) {
        AppLogger.security('Login requiere 2FA', metadata: {'email': email});
        return LoginResult(
          requires2FA: true,
          tempToken: data['temp_token'] as String?,
        );
      }

      final accessToken = data['accessToken'] as String;
      final refreshToken = data['refreshToken'] as String;
      final userData = data['user'] as Map<String, dynamic>;

      await storageService.saveAccessToken(accessToken);
      await storageService.saveRefreshToken(refreshToken);

      final user = UserModel.fromJson(userData);
      await storageService.saveUserInfo(
        userId: user.id,
        email: user.email,
        roles: user.roles,
      );

      AppLogger.security('Login exitoso', metadata: {'userId': user.id});
      return LoginResult(user: user);
    } catch (e) {
      AppLogger.e('Error en login', e);
      rethrow;
    }
  }

  /// Completa el login cuando el servidor requiere 2FA.
  /// El [tempToken] SOLO debe vivir en memoria, nunca en storage.
  Future<UserModel> verify2FA({
    required String tempToken,
    required String codigo,
    String? dispositivo,
  }) async {
    try {
      AppLogger.security('Verificando código 2FA');

      final response = await apiService.post(
        ApiConstants.twoFaVerificarEndpoint,
        data: {
          'temp_token': tempToken,
          'codigo': codigo,
          'dispositivo': dispositivo ?? 'mobile',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final accessToken = data['accessToken'] as String;
      final refreshToken = data['refreshToken'] as String;
      final userData = data['user'] as Map<String, dynamic>;

      await storageService.saveAccessToken(accessToken);
      await storageService.saveRefreshToken(refreshToken);

      final user = UserModel.fromJson(userData);
      await storageService.saveUserInfo(
        userId: user.id,
        email: user.email,
        roles: user.roles,
      );

      AppLogger.security('2FA verificado, login completo', metadata: {'userId': user.id});
      return user;
    } catch (e) {
      AppLogger.e('Error verificando 2FA', e);
      rethrow;
    }
  }

  /// Obtiene el estado actual de 2FA del usuario autenticado.
  Future<bool> get2FAStatus() async {
    try {
      final response = await apiService.get(ApiConstants.twoFaStatusEndpoint);
      return (response.data as Map<String, dynamic>)['habilitado'] == true;
    } catch (e) {
      AppLogger.e('Error obteniendo estado 2FA', e);
      return false;
    }
  }

  /// Genera un nuevo secreto TOTP y devuelve { secret, qr }.
  Future<Map<String, dynamic>> setup2FA() async {
    final response = await apiService.post(ApiConstants.twoFaSetupEndpoint);
    return response.data as Map<String, dynamic>;
  }

  /// Activa el 2FA con el primer código verificado.
  Future<void> activate2FA(String codigo) async {
    await apiService.post(
      ApiConstants.twoFaActivarEndpoint,
      data: {'codigo': codigo},
    );
  }

  /// Desactiva el 2FA previa verificación de la contraseña actual.
  Future<void> disable2FA(String password) async {
    await apiService.post(
      ApiConstants.twoFaDeshabilitarEndpoint,
      data: {'password': password},
    );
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
      await logout();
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
          AppLogger.w('Error en logout remoto, limpiando localmente', e);
        }
      }

      await storageService.clearAll();
      AppLogger.security('Logout exitoso');
    } catch (e) {
      AppLogger.e('Error en logout', e);
      await storageService.clearAll();
      rethrow;
    }
  }

  /// Verifica si hay una sesión activa
  Future<bool> isAuthenticated() async {
    final token = await storageService.getAccessToken();
    return token != null && token.isNotEmpty;
  }

  /// Obtiene el usuario actual desde el backend
  Future<UserModel?> getCurrentUser() async {
    try {
      final userId = await storageService.getUserId();
      if (userId == null) return null;

      final response = await apiService.get(ApiConstants.usersMeEndpoint);
      return UserModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo usuario actual', e);
      return null;
    }
  }
}
