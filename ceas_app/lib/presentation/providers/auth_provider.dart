import 'package:flutter/foundation.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../../data/models/user_model.dart';
import '../../data/services/auth_service.dart';
import '../../data/services/storage_service.dart';

/// Provider de autenticación
/// 
/// ⚠️ SEGURIDAD:
/// - Maneja estado de autenticación
/// - Controla intentos fallidos de login
/// - Implementa rate limiting visual
class AuthProvider with ChangeNotifier {
  final AuthService authService;
  final StorageService storageService;

  UserModel? _user;
  bool _isLoading = false;
  bool _isAuthenticated = false;
  String? _errorMessage;
  int _failedLoginAttempts = 0;
  DateTime? _lockoutUntil;

  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;
  String? get errorMessage => _errorMessage;
  bool get isLockedOut => _lockoutUntil != null && _lockoutUntil!.isAfter(DateTime.now());

  AuthProvider({
    required this.authService,
    required this.storageService,
  });

  /// Verifica el estado de autenticación al iniciar la app
  Future<void> checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      // Verificar solo localmente primero (sin llamada al backend)
      final isAuth = await authService.isAuthenticated();
      if (isAuth) {
        // Verificar si el usuario eligió recordar sesión
        final shouldRemember = await storageService.getRememberSession();
        if (!shouldRemember) {
          // El usuario no marcó "Recordar sesión", limpiar y no restaurar
          AppLogger.security('Sesión no recordada, limpiando tokens');
          await authService.logout();
          _isAuthenticated = false;
          _isLoading = false;
          notifyListeners();
          return;
        }

        // Intentar obtener usuario del backend con timeout
        try {
          final user = await authService.getCurrentUser()
              .timeout(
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
            // Si no se puede obtener del backend, usar datos locales si existen
            final userId = await storageService.getUserId();
            final email = await storageService.getUserEmail();
            final roles = await storageService.getUserRoles();
            if (userId != null && email != null) {
              // Crear usuario básico desde storage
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
              // Token inválido, limpiar
              await authService.logout();
              _isAuthenticated = false;
            }
          }
        } catch (e) {
          AppLogger.w('Error obteniendo usuario del backend, usando datos locales', e);
          // Intentar usar datos locales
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

  /// Inicia sesión
  Future<bool> login({
    required String email,
    required String password,
    String? dispositivo,
    bool rememberSession = false,
  }) async {
    // Verificar si está bloqueado
    if (isLockedOut) {
      final remainingMinutes = _lockoutUntil!.difference(DateTime.now()).inMinutes;
      _errorMessage = 'Cuenta bloqueada. Intenta en $remainingMinutes minutos.';
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final user = await authService.login(
        email: email,
        password: password,
        dispositivo: dispositivo,
      );

      _user = user;
      _isAuthenticated = true;
      _failedLoginAttempts = 0;
      _lockoutUntil = null;

      if (rememberSession) {
        await storageService.setRememberSession(true);
      }

      AppLogger.security('Login exitoso', metadata: {'userId': user.id});
      _isLoading = false;
      notifyListeners();
      return true;
    } on AuthenticationException catch (e) {
      _failedLoginAttempts++;
      
      // Rate limiting: Bloquear después de 5 intentos fallidos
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
      return false;
    } catch (e) {
      _errorMessage = 'Error al iniciar sesión. Intenta más tarde.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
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
    } catch (e) {
      AppLogger.e('Error en logout', e);
      // Limpiar estado local incluso si hay error
      _user = null;
      _isAuthenticated = false;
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
