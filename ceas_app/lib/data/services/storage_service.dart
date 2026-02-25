import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../core/constants/storage_keys.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';

/// Servicio de almacenamiento seguro
/// 
/// ⚠️ SEGURIDAD:
/// - Usa flutter_secure_storage que encripta datos con Keychain/Keystore
/// - Nunca almacena contraseñas
/// - Solo almacena tokens y datos no sensibles
class StorageService {
  final FlutterSecureStorage _storage;

  StorageService(this._storage);

  /// Guarda un token de acceso de forma segura
  Future<void> saveAccessToken(String token) async {
    try {
      await _storage.write(key: StorageKeys.accessToken, value: token);
      AppLogger.security('Access token guardado');
    } catch (e) {
      AppLogger.e('Error guardando access token', e);
      throw StorageException('Error al guardar token de acceso');
    }
  }

  /// Obtiene el token de acceso
  Future<String?> getAccessToken() async {
    try {
      return await _storage.read(key: StorageKeys.accessToken);
    } catch (e) {
      AppLogger.e('Error leyendo access token', e);
      throw StorageException('Error al leer token de acceso');
    }
  }

  /// Guarda un refresh token de forma segura
  Future<void> saveRefreshToken(String token) async {
    try {
      await _storage.write(key: StorageKeys.refreshToken, value: token);
      AppLogger.security('Refresh token guardado');
    } catch (e) {
      AppLogger.e('Error guardando refresh token', e);
      throw StorageException('Error al guardar refresh token');
    }
  }

  /// Obtiene el refresh token
  Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: StorageKeys.refreshToken);
    } catch (e) {
      AppLogger.e('Error leyendo refresh token', e);
      throw StorageException('Error al leer refresh token');
    }
  }

  /// Guarda información del usuario (no sensible)
  Future<void> saveUserInfo({
    required String userId,
    required String email,
    required List<String> roles,
  }) async {
    try {
      await _storage.write(key: StorageKeys.userId, value: userId);
      await _storage.write(key: StorageKeys.userEmail, value: email);
      await _storage.write(
        key: StorageKeys.userRoles,
        value: roles.join(','),
      );
    } catch (e) {
      AppLogger.e('Error guardando información de usuario', e);
      throw StorageException('Error al guardar información de usuario');
    }
  }

  /// Obtiene el ID del usuario
  Future<String?> getUserId() async {
    try {
      return await _storage.read(key: StorageKeys.userId);
    } catch (e) {
      AppLogger.e('Error leyendo user ID', e);
      return null;
    }
  }

  /// Obtiene el email del usuario
  Future<String?> getUserEmail() async {
    try {
      return await _storage.read(key: StorageKeys.userEmail);
    } catch (e) {
      AppLogger.e('Error leyendo user email', e);
      return null;
    }
  }

  /// Obtiene los roles del usuario
  Future<List<String>> getUserRoles() async {
    try {
      final rolesString = await _storage.read(key: StorageKeys.userRoles);
      if (rolesString == null || rolesString.isEmpty) {
        return [];
      }
      return rolesString.split(',');
    } catch (e) {
      AppLogger.e('Error leyendo roles', e);
      return [];
    }
  }

  /// Limpia todos los datos de autenticación
  /// 
  /// ⚠️ SEGURIDAD: Se llama en logout para asegurar que no queden datos
  Future<void> clearAll() async {
    try {
      await _storage.deleteAll();
      AppLogger.security('Datos de almacenamiento limpiados');
    } catch (e) {
      AppLogger.e('Error limpiando almacenamiento', e);
      throw StorageException('Error al limpiar datos');
    }
  }

  /// Guarda preferencia de "recordar sesión"
  Future<void> setRememberSession(bool remember) async {
    try {
      await _storage.write(
        key: StorageKeys.rememberSession,
        value: remember.toString(),
      );
    } catch (e) {
      AppLogger.e('Error guardando preferencia de sesión', e);
    }
  }

  /// Obtiene preferencia de "recordar sesión"
  Future<bool> getRememberSession() async {
    try {
      final value = await _storage.read(key: StorageKeys.rememberSession);
      return value == 'true';
    } catch (e) {
      return false;
    }
  }
}
