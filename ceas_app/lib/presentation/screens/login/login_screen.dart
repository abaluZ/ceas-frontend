import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../providers/auth_provider.dart';

/// Pantalla de login - CEAS
///
/// ⚠️ SEGURIDAD:
/// - Validación de entrada contra inyección
/// - Rate limiting visual (bloqueo tras N intentos)
/// - No almacena contraseñas
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberSession = false;

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _animController.forward();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final email = Validators.sanitizeInput(_emailController.text.trim());
    final password = _passwordController.text;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);

    final status = await authProvider.login(
      email: email,
      password: password,
      dispositivo: 'mobile',
      rememberSession: _rememberSession,
    );

    if (!mounted) return;

    if (status == LoginStatus.success) {
      context.go('/dashboard');
    } else if (status == LoginStatus.requires2FA) {
      context.go('/two-factor');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Error al iniciar sesión'),
          backgroundColor: CeasColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Fondo con gradiente verde
          Container(
            height: size.height * 0.45,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  CeasColors.darkGreen,
                  CeasColors.primaryGreen,
                ],
              ),
            ),
          ),

          // Patrón decorativo sutil
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),
          Positioned(
            top: 60,
            left: -60,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.04),
              ),
            ),
          ),

          // Contenido
          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  children: [
                    SizedBox(height: size.height * 0.06),

                    // Logo / Branding
                    _buildLogo(),
                    const SizedBox(height: 12),

                    // Nombre del club
                    const Text(
                      'Centro Ecuestre\nApóstol Santiago',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sistema de Gestión',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.8),
                        letterSpacing: 1.0,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Card de login
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(28),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Iniciar Sesión',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: CeasColors.darkText,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Ingresa tus credenciales para acceder',
                              style: TextStyle(
                                fontSize: 14,
                                color: CeasColors.subtleText,
                              ),
                            ),
                            const SizedBox(height: 28),



                            // Email
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: InputDecoration(
                                labelText: 'Correo electrónico',
                                prefixIcon: const Icon(Icons.email_outlined),
                                hintText: 'usuario@ejemplo.com',
                              ),
                              validator: Validators.validateEmail,
                              enabled: !authProvider.isLoading &&
                                  !authProvider.isLockedOut,
                            ),
                            const SizedBox(height: 16),

                            // Contraseña
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              decoration: InputDecoration(
                                labelText: 'Contraseña',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: CeasColors.subtleText,
                                  ),
                                  onPressed: () {
                                    setState(() =>
                                        _obscurePassword = !_obscurePassword);
                                  },
                                ),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'La contraseña es requerida';
                                }
                                return null;
                              },
                              enabled: !authProvider.isLoading &&
                                  !authProvider.isLockedOut,
                            ),
                            const SizedBox(height: 12),

                            // Recordar sesión
                            Row(
                              children: [
                                SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: Checkbox(
                                    value: _rememberSession,
                                    onChanged: authProvider.isLoading ||
                                            authProvider.isLockedOut
                                        ? null
                                        : (value) {
                                            setState(() => _rememberSession =
                                                value ?? false);
                                          },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () {
                                    if (!authProvider.isLoading &&
                                        !authProvider.isLockedOut) {
                                      setState(() => _rememberSession =
                                          !_rememberSession);
                                    }
                                  },
                                  child: const Text(
                                    'Recordar sesión',
                                    style: TextStyle(
                                      color: CeasColors.subtleText,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 28),

                            // Botón login
                            SizedBox(
                              height: 52,
                              child: ElevatedButton(
                                onPressed: authProvider.isLoading ||
                                        authProvider.isLockedOut
                                    ? null
                                    : _handleLogin,
                                child: authProvider.isLoading
                                    ? const SizedBox(
                                        height: 22,
                                        width: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.5,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text('Ingresar'),
                              ),
                            ),

                            // Bloqueo
                            if (authProvider.isLockedOut)
                              Padding(
                                padding: const EdgeInsets.only(top: 20),
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: CeasColors.error.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.lock_clock,
                                          color: CeasColors.error, size: 20),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          authProvider.errorMessage ??
                                              'Cuenta bloqueada temporalmente',
                                          style: const TextStyle(
                                            color: CeasColors.error,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 16),

                            // Botón acceso rápido demo
                            OutlinedButton.icon(
                              onPressed: authProvider.isLoading
                                  ? null
                                  : () => _showDemoUsersSheet(context),
                              icon: const Icon(
                                Icons.people_outline,
                                size: 18,
                              ),
                              label: const Text('Acceso rápido (Demo)'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: CeasColors.gold,
                                side: BorderSide(
                                  color: CeasColors.gold.withOpacity(0.5),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Footer
                    Text(
                      '© 2026 CEAS · Todos los derechos reservados',
                      style: TextStyle(
                        color: CeasColors.subtleText.withOpacity(0.6),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 110,
      height: 110,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/ceas_logo.png',
          width: 110,
          height: 110,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            // Fallback si no existe el logo
            return Container(
              width: 110,
              height: 110,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [CeasColors.primaryGreen, CeasColors.darkGreen],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.park_rounded, color: Colors.white, size: 36),
                  const SizedBox(height: 2),
                  Text(
                    'CEAS',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Muestra el bottom sheet con usuarios demo para acceso rápido
  void _showDemoUsersSheet(BuildContext context) {
    const demoUsers = [
      _DemoUser(
        name: 'Super Administrador',
        role: 'Super Administrador',
        email: 'admin@demo.local',
        password: 'Test123!',
        icon: Icons.admin_panel_settings,
      ),
      _DemoUser(
        name: 'Juan Pérez',
        role: 'Admin. Financiero',
        email: 'financiero@demo.local',
        password: 'Test123!',
        icon: Icons.account_balance_outlined,
      ),
      _DemoUser(
        name: 'María González',
        role: 'Admin. Deportivo',
        email: 'deportivo@demo.local',
        password: 'Test123!',
        icon: Icons.sports_outlined,
      ),
      _DemoUser(
        name: 'Carlos Rodríguez',
        role: 'Admin. Hotel y Salones',
        email: 'hotel@demo.local',
        password: 'Test123!',
        icon: Icons.hotel_outlined,
      ),
      _DemoUser(
        name: 'Ana Martínez',
        role: 'Admin. Comedores',
        email: 'comedor@demo.local',
        password: 'Test123!',
        icon: Icons.restaurant_outlined,
      ),
      _DemoUser(
        name: 'Pedro López',
        role: 'Usuario General',
        email: 'usuario1@demo.local',
        password: 'Test123!',
        icon: Icons.person_outline,
      ),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        builder: (ctx, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Indicador de drag
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const Text(
                'Acceso rápido',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: CeasColors.darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Selecciona un usuario para ingresar',
                style: TextStyle(fontSize: 13, color: CeasColors.subtleText),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  children: demoUsers.map((user) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor:
                            CeasColors.primaryGreen.withOpacity(0.1),
                        child: Icon(user.icon,
                            color: CeasColors.primaryGreen, size: 22),
                      ),
                      title: Text(
                        user.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        user.role,
                        style: TextStyle(
                          fontSize: 12,
                          color: CeasColors.subtleText,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_forward_ios,
                        size: 14,
                        color: CeasColors.primaryGreen,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: CeasColors.primaryGreen.withOpacity(0.15),
                        ),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _loginAsDemoUser(user);
                      },
                    ),
                  )).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Auto-llena credenciales y hace login como usuario demo
  Future<void> _loginAsDemoUser(_DemoUser user) async {
    _emailController.text = user.email;
    _passwordController.text = user.password;
    setState(() => _rememberSession = false);

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final status = await authProvider.login(
      email: user.email,
      password: user.password,
      dispositivo: 'mobile',
      rememberSession: false,
    );

    if (!mounted) return;

    if (status == LoginStatus.success) {
      context.go('/dashboard');
    } else if (status == LoginStatus.requires2FA) {
      context.go('/two-factor');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(authProvider.errorMessage ?? 'Error al iniciar sesión'),
          backgroundColor: CeasColors.error,
        ),
      );
    }
  }
}

/// Modelo interno para usuarios demo
class _DemoUser {
  final String name;
  final String role;
  final String email;
  final String password;
  final IconData icon;

  const _DemoUser({
    required this.name,
    required this.role,
    required this.email,
    required this.password,
    required this.icon,
  });
}
