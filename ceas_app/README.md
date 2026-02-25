# CEAS App - Aplicación Móvil Segura

Aplicación móvil desarrollada con Flutter siguiendo el enfoque **Secure by Design** y alineada con **ISO/IEC 27034**.

## 🏗️ Arquitectura

La aplicación sigue **Clean Architecture** con las siguientes capas:

```
lib/
├── core/                    # Capa de infraestructura
│   ├── constants/          # Constantes (API, roles, storage keys)
│   ├── di/                  # Inyección de dependencias (get_it)
│   ├── errors/              # Excepciones personalizadas
│   └── utils/               # Utilidades (logger, validators)
├── data/                    # Capa de datos
│   ├── models/              # Modelos de datos
│   └── services/            # Servicios (API, Auth, Storage)
└── presentation/            # Capa de presentación
    ├── providers/           # Providers (gestión de estado)
    ├── routes/              # Configuración de rutas
    ├── screens/             # Pantallas
    └── widgets/             # Widgets reutilizables
```

## 🔐 Seguridad Implementada

### Fase 1: Core & Seguridad ✅

- ✅ **SecureStorageService**: Almacenamiento seguro con flutter_secure_storage
- ✅ **ApiInterceptor**: Refresh automático de tokens
- ✅ **AuthProvider**: Estado de autenticación con rate limiting
- ✅ **ProtectedRoute**: Verificación de autenticación y roles
- ✅ **Sistema de roles**: Enums + matriz de permisos

### Fase 2: Autenticación ✅

- ✅ **LoginScreen**: Con validación y selector de rol (demo)
- ✅ **Integración con backend**: Endpoint de login
- ✅ **Manejo de errores**: Estados de carga y mensajes seguros
- ✅ **Navegación post-login**: Según rol del usuario

### Fase 3: Navegación ✅

- ✅ **DynamicNavBar**: Items según permisos
- ✅ **Rutas con guards**: Verificación de autenticación y roles
- ✅ **Transiciones**: Navegación fluida

### Fase 4: Pantallas Principales 🚧

- ✅ **Dashboard**: Con widgets específicos por rol
- 🚧 **Perfil**: Por implementar
- 🚧 **Pagos**: Por implementar
- 🚧 **Servicios**: Por implementar
- 🚧 **Publicaciones**: Por implementar
- 🚧 **Admin**: Por implementar

## 📦 Instalación

### Requisitos

- Flutter 3.10.4+
- Dart 3.0+

### Pasos

1. **Instalar dependencias**:
```bash
flutter pub get
```

2. **Configurar variables de entorno**:
```bash
# El archivo .env ya está creado con valores por defecto
# Ajustar API_BASE_URL según tu backend
```

3. **Ejecutar la aplicación**:
```bash
flutter run
```

## 🔑 Usuarios de Prueba

Todos los usuarios tienen la contraseña: **`Test123!`**

| Email | Rol |
|-------|-----|
| `admin@demo.local` | SUPER_ADMINISTRADOR |
| `financiero@demo.local` | ADMINISTRADOR_FINANCIERO |
| `deportivo@demo.local` | ADMINISTRADOR_DEPORTIVO |
| `hotel@demo.local` | ADMINISTRADOR_HOTEL_SALONES |
| `comedor@demo.local` | ADMINISTRADOR_COMEDORES |
| `usuario1@demo.local` | USUARIO_GENERAL |

## 🛡️ Buenas Prácticas de Seguridad

### ✅ Implementado

- ✅ Almacenamiento seguro de tokens (Keychain/Keystore)
- ✅ Validación exhaustiva de inputs
- ✅ Manejo seguro de errores (sin fuga de información)
- ✅ Logs estructurados (sin datos sensibles)
- ✅ Separación de responsabilidades (Clean Architecture)
- ✅ Principio de mínimo privilegio (RBAC)
- ✅ Rate limiting visual (bloqueo tras 5 intentos)
- ✅ Refresh automático de tokens

### 🚧 Por Implementar (Fases 5-6)

- 🚧 SSL Pinning
- 🚧 Detección de root/jailbreak
- 🚧 Bloqueo de screenshots
- 🚧 Tests de seguridad
- 🚧 Manejo offline con cache
- 🚧 Sistema de notificaciones

## 📱 Pantallas

### Login
- Formulario con validación
- Selector de rol (solo demo)
- Rate limiting visual
- Manejo de errores

### Dashboard
- Widgets personalizados por rol
- KPIs y estadísticas
- Accesos rápidos
- Navegación dinámica

### Otras Pantallas
- Estructura base creada
- Pendiente implementación completa

## 🔄 Flujo de Autenticación

1. Usuario ingresa credenciales
2. Validación local (email, password)
3. Request al backend `/api/auth/login`
4. Backend valida y retorna tokens
5. Tokens se guardan en almacenamiento seguro
6. Usuario navega según su rol

### Refresh Token

- Automático cuando el access token expira
- Interceptor maneja el refresh transparentemente
- Si falla, redirige a login

## 🧪 Testing

```bash
# Ejecutar tests
flutter test

# Coverage (cuando esté implementado)
flutter test --coverage
```

## 📝 Variables de Entorno

Ver `.env` para configuración:
- `API_BASE_URL`: URL del backend
- `API_TIMEOUT`: Timeout de requests
- `ENABLE_SSL_PINNING`: Habilitar SSL pinning (Fase 6)
- `DEBUG_MODE`: Modo debug

## 🚀 Próximos Pasos

1. Completar implementación de pantallas principales
2. Agregar funcionalidades avanzadas (Fase 5)
3. Implementar hardening (Fase 6)
4. Tests de seguridad
5. Documentación completa

## 📚 Referencias

- [Flutter Secure Storage](https://pub.dev/packages/flutter_secure_storage)
- [Dio Interceptors](https://pub.dev/packages/dio)
- [GoRouter](https://pub.dev/packages/go_router)
- [Provider](https://pub.dev/packages/provider)
- [Clean Architecture](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
