import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'data/services/storage_service.dart';
import 'presentation/providers/auth_provider.dart';
import 'presentation/routes/app_router.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Status bar transparente para un look limpio
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  // Inicializar locale español para DateFormat
  await initializeDateFormatting('es', null);

  // Cargar variables de entorno (opcional - si no existe, usa valores por defecto)
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    // Si el archivo .env no existe, continuar con valores por defecto
    debugPrint('⚠️ Archivo .env no encontrado. Usando valores por defecto.');
  }

  // Configurar inyección de dependencias
  await setupDependencies();

  // Pre-calentar flutter_secure_storage antes del primer frame.
  // En Android, EncryptedSharedPreferences.create() corre en el hilo principal
  // la primera vez que se usa, bloqueando el render por decenas de segundos si
  // se deja para el primer acceso dentro de la UI.
  try {
    await getIt<StorageService>().getAccessToken();
  } catch (_) {}

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => getIt<AuthProvider>()..checkAuthStatus(),
        ),
      ],
      child: MaterialApp.router(
        title: 'CEAS - Centro Ecuestre Apóstol Santiago',
        debugShowCheckedModeBanner: false,
        theme: CeasTheme.lightTheme,
        routerConfig: AppRouter.router,
      ),
    );
  }
}
