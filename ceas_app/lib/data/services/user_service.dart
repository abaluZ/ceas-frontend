import '../../../core/errors/app_exceptions.dart';
import '../../../core/utils/logger.dart';
import '../models/user_model.dart';
import '../models/role_model.dart';
import 'api_service.dart';

/// Servicio de usuarios
class UserService {
  final ApiService apiService;

  UserService({required this.apiService});

  /// Obtiene lista de usuarios
  Future<Map<String, dynamic>> getUsers({
    int page = 1,
    int limit = 10,
    String? search,
  }) async {
    try {
      String url = '/users?page=$page&limit=$limit';
      if (search != null && search.isNotEmpty) {
        url += '&search=$search';
      }

      final response = await apiService.get(url);
      final List<dynamic> usersData = response.data['users'] as List<dynamic>;
      final users = usersData.map((json) => UserModel.fromJson(json)).toList();

      return {
        'users': users,
        'pagination': response.data['pagination'],
      };
    } catch (e) {
      AppLogger.e('Error obteniendo usuarios', e);
      rethrow;
    }
  }

  /// Obtiene un usuario por ID
  Future<UserModel> getUserById(String id) async {
    try {
      final response = await apiService.get('/users/$id');
      return UserModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo usuario', e);
      rethrow;
    }
  }

  /// Deshabilita un usuario
  Future<UserModel> disableUser(String id) async {
    try {
      final response = await apiService.patch('/users/$id/disable', data: {});
      return UserModel.fromJson(response.data['user']);
    } catch (e) {
      AppLogger.e('Error deshabilitando usuario', e);
      rethrow;
    }
  }

  /// Habilita un usuario
  Future<UserModel> enableUser(String id) async {
    try {
      final response = await apiService.patch('/users/$id/enable', data: {});
      return UserModel.fromJson(response.data['user']);
    } catch (e) {
      AppLogger.e('Error habilitando usuario', e);
      rethrow;
    }
  }

  /// Obtiene los roles de un usuario
  Future<List<RoleModel>> getUserRoles(String userId) async {
    try {
      final response = await apiService.get('/users/$userId/roles');
      final List<dynamic> data = response.data['roles'] as List<dynamic>;
      return data.map((json) => RoleModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo roles del usuario', e);
      rethrow;
    }
  }

  /// Obtiene los permisos de un usuario
  Future<List<PermissionModel>> getUserPermissions(String userId) async {
    try {
      final response = await apiService.get('/users/$userId/permissions');
      final List<dynamic> data = response.data['permissions'] as List<dynamic>;
      return data.map((json) => PermissionModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo permisos del usuario', e);
      rethrow;
    }
  }

  /// Obtiene todos los roles disponibles
  Future<List<RoleModel>> getAllRoles() async {
    try {
      final response = await apiService.get('/users/roles/all');
      final List<dynamic> data = response.data['roles'] as List<dynamic>;
      return data.map((json) => RoleModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo todos los roles', e);
      rethrow;
    }
  }

  /// Obtiene todos los permisos disponibles
  Future<List<PermissionModel>> getAllPermissions() async {
    try {
      final response = await apiService.get('/users/permissions/all');
      final List<dynamic> data = response.data['permissions'] as List<dynamic>;
      return data.map((json) => PermissionModel.fromJson(json)).toList();
    } catch (e) {
      AppLogger.e('Error obteniendo todos los permisos', e);
      rethrow;
    }
  }

  /// Crea un nuevo usuario (solo Super Admin)
  Future<UserModel> createUser({
    required String email,
    required String password,
    required String nombre,
    required String apellido,
    String? telefono,
    String? rolId,
  }) async {
    try {
      final data = {
        'email': email,
        'password': password,
        'nombre': nombre,
        'apellido': apellido,
        if (telefono != null && telefono.isNotEmpty) 'telefono': telefono,
        if (rolId != null) 'rolId': rolId,
      };
      final response = await apiService.post('/users', data: data);
      return UserModel.fromJson(response.data['user']);
    } catch (e) {
      AppLogger.e('Error creando usuario', e);
      rethrow;
    }
  }

  /// Actualiza el rol de un usuario (solo Super Admin)
  Future<void> updateUserRole(String userId, String rolId) async {
    try {
      await apiService.patch('/users/$userId/role', data: {'rolId': rolId});
    } catch (e) {
      AppLogger.e('Error actualizando rol del usuario', e);
      rethrow;
    }
  }

  /// Obtiene el perfil del usuario actual
  Future<UserModel> getMyProfile() async {
    try {
      final response = await apiService.get('/users/me');
      return UserModel.fromJson(response.data);
    } catch (e) {
      AppLogger.e('Error obteniendo perfil', e);
      rethrow;
    }
  }

  /// Cambia la contraseña del usuario autenticado
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      await apiService.patch(
        '/users/me/password',
        data: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
    } catch (e) {
      AppLogger.e('Error cambiando contraseña', e);
      rethrow;
    }
  }
}
