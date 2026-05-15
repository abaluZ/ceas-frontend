import 'package:flutter/foundation.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../../data/models/user_model.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/storage_service.dart';

/// Resultado del método login — distingue entre éxito, 2FA y fallo.
enum LoginStatus { success, requires2FA, failed }

/// Provider de autenticación
///
/// ⚠️ SEGURIDAD:
/// - El temp_token de 2FA solo se almacena en memoria (_tempToken)
/// - Nunca se persiste en FlutterSecureStorage
/// - Rate limiting visual: bloqueo tras 5 intentos fallidos
class AuthProvider with ChangeNotifier {
  final AuthService authService;
  final StorageService storageService;

  UserModel? _user;
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;
  int _failedLoginAttempts = 0;
  DateTime? _lockoutUntil;

  // Temp token para flujo 2FA — SOLO en memoria
  String? _tempToken;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;
  bool get isLockedOut => _lockoutUntil != null && _lockoutUntil!.isAfter(DateTime.now());

  /// Temp token del flujo 2FA. Se borra tras completar o fallar la verificación.
  String? get tempToken => _tempToken;

  AuthProvider({
    required this.authService,
    required this.storageService,
  });

  /// Verifica el estado de autenticación al iniciar la app
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      final isAuth = await authService.isAuthenticated();
      if (isAuth) {
        final shouldRemember = await storageService.getRememberSession();
        if (!shouldRemember) {
          AppLogger.security('Sesión no recordada, limpiando tokens');
          await authService.logout();
          _isAuthenticated = false;
          _isLoading = false;
          notifyListeners();
          return;
        }

        try {
          final user = await authService.getCurrentUser().timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              AppLogger.w('Timeout obteniendo usuario, usando datos locales');
              return null;
            },
          );
          if (user != null) {
            _user = user;
            _isAuthenticated = true;
          } else {
            final userId = await storageService.getUserId();
            final email = await storageService.getUserEmail();
            final roles = await storageService.getUserRoles();
            if (userId != null && email != null) {
              _user = UserModel(
                id: userId,
                email: email,
                roles: roles ?? [],
                nombre: '',
                apellido: '',
                activo: true,
                emailVerificado: false,
                createdAt: DateTime.now(),
              );
              _isAuthenticated = true;
            } else {
              await authService.logout();
              _isAuthenticated = false;
            }
          }
        } catch (e) {
          AppLogger.w('Error obteniendo usuario del backend, usando datos locales', e);
          final userId = await storageService.getUserId();
          final email = await storageService.getUserEmail();
          final roles = await storageService.getUserRoles();
          if (userId != null && email != null) {
            _user = UserModel(
              id: userId,
              email: email,
              roles: roles ?? [],
              nombre: '',
              apellido: '',
              activo: true,
              emailVerificado: false,
              createdAt: DateTime.now(),
            );
            _isAuthenticated = true;
          } else {
            _isAuthenticated = false;
          }
        }
      } else {
        _isAuthenticated = false;
      }
    } catch (e) {
      AppLogger.e('Error verificando estado de autenticación', e);
      _isAuthenticated = false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Inicia sesión. Devuelve [LoginStatus] para que la UI navegue correctamente.
  Future<LoginStatus> login({
    required String email,
    required String password,
    String? dispositivo,
    bool rememberSession = false,
  }) async {
    if (isLockedOut) {
      final remainingMinutes = _lockoutUntil!.difference(DateTime.now()).inMinutes;
      _errorMessage = 'Cuenta bloqueada. Intenta en $remainingMinutes minutos.';
      notifyListeners();
      return LoginStatus.failed;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await authService.login(
        email: email,
        password: password,
        dispositivo: dispositivo,
      );

      if (result.requires2FA) {
        // Guardar temp_token en memoria; la UI navegará a TwoFactorScreen
        _tempToken = result.tempToken;
        _isLoading = false;
        notifyListeners();
        return LoginStatus.requires2FA;
      }

      _user = result.user;
      _isAuthenticated = true;
      _failedLoginAttempts = 0;
      _lockoutUntil = null;
      _tempToken = null;

      if (rememberSession) {
        await storageService.setRememberSession(true);
      }

      AppLogger.security('Login exitoso', metadata: {'userId': result.user!.id});
      _isLoading = false;
      notifyListeners();
      return LoginStatus.success;
    } on AuthenticationException catch (e) {
      _failedLoginAttempts++;

      if (_failedLoginAttempts >= 5) {
        _lockoutUntil = DateTime.now().add(const Duration(minutes: 30));
        _errorMessage = 'Demasiados intentos fallidos. Cuenta bloqueada por 30 minutos.';
      } else {
        _errorMessage = e.message;
      }

      AppLogger.security('Login fallido', metadata: {
        'attempts': _failedLoginAttempts,
        'email': email,
      });

      _isLoading = false;
      notifyListeners();
      return LoginStatus.failed;
    } catch (e) {
      _errorMessage = 'Error al iniciar sesión. Intenta más tarde.';
      _isLoading = false;
      notifyListeners();
      return LoginStatus.failed;
    }
  }

  /// Completa el login con el código TOTP. Llama a la pantalla del paso 2FA.
  Future<bool> complete2FALogin({
    required String codigo,
    String? dispositivo,
  }) async {
    if (_tempToken == null) {
      _errorMessage = 'Sesión de verificación expirada. Vuelve a iniciar sesión.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await authService.verify2FA(
        tempToken: _tempToken!,
        codigo: codigo,
        dispositivo: dispositivo,
      );

      _user = user;
      _isAuthenticated = true;
      _failedLoginAttempts = 0;
      _lockoutUntil = null;
      _tempToken = null; // Borrar de memoria tras éxito

      AppLogger.security('Login 2FA completado', metadata: {'userId': user.id});
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Código inválido o expirado';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Borra el temp_token de memoria (ej. si el usuario cancela el flujo 2FA).
  void clearTempToken() {
    _tempToken = null;
  }

  /// Cierra sesión
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await authService.logout();
      _user = null;
      _isAuthenticated = false;
      _failedLoginAttempts = 0;
      _lockoutUntil = null;
      _errorMessage = null;
      _tempToken = null;
    } catch (e) {
      AppLogger.e('Error en logout', e);
      _user = null;
      _isAuthenticated = false;
      _tempToken = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Limpia el mensaje de error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
