import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../../data/services/storage_service.dart';
import '../../data/services/api_service.dart';
import '../../data/services/auth_service.dart';
import '../../presentation/providers/auth_provider.dart';

/// Contenedor de inyección de dependencias
/// 
/// ⚠️ SEGURIDAD: Centraliza la creación de servicios para facilitar
/// testing y mantener dependencias seguras.
final getIt = GetIt.instance;

/// Configura el contenedor de dependencias
Future<void> setupDependencies() async {
  // Variables de entorno ya cargadas en main.dart
  // Si no se cargaron, dotenv.get() usará el fallback

  // Storage seguro
  getIt.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(
      aOptions: AndroidOptions(
        encryptedSharedPreferences: true,
      ),
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  );

  // Servicio de almacenamiento
  getIt.registerLazySingleton<StorageService>(
    () => StorageService(getIt<FlutterSecureStorage>()),
  );

  // Dio client con configuración base
  getIt.registerLazySingleton<Dio>(
    () {
      final dio = Dio(
        BaseOptions(
          // Para emulador Android, usar 10.0.2.2 en lugar de localhost
          // Para dispositivo físico o iOS, usar la IP de tu máquina
          baseUrl: dotenv.get('API_BASE_URL', fallback: 'http://10.0.2.2:3000/api'),
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          headers: {
            'Content-Type': 'application/json',
          },
        ),
      );

      // Interceptores se agregan en ApiService
      return dio;
    },
  );

  // Servicio de API
  getIt.registerLazySingleton<ApiService>(
    () => ApiService(
      dio: getIt<Dio>(),
      storageService: getIt<StorageService>(),
    ),
  );

  // Servicio de autenticación
  getIt.registerLazySingleton<AuthService>(
    () => AuthService(
      apiService: getIt<ApiService>(),
      storageService: getIt<StorageService>(),
    ),
  );

  // Providers
  getIt.registerFactory<AuthProvider>(
    () => AuthProvider(
      authService: getIt<AuthService>(),
      storageService: getIt<StorageService>(),
    ),
  );
}
