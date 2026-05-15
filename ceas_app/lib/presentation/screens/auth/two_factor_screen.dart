import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../providers/auth_provider.dart';

/// Pantalla de verificación TOTP durante el flujo de login.
///
/// ⚠️ SEGURIDAD:
/// - El temp_token se pasa solo como parámetro de navegación (en memoria)
/// - Nunca se persiste en FlutterSecureStorage
/// - Un código incorrecto limpia el campo sin revelar detalles del error
class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _codigoController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _codigoController.dispose();
    super.dispose();
  }

  Future<void> _handleVerificar() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.complete2FALogin(
      codigo: _codigoController.text.trim(),
      dispositivo: 'mobile',
    );

    if (success && mounted) {
      context.go('/dashboard');
    } else if (mounted) {
      // Limpiar campo sin revelar si el usuario tiene 2FA activo
      _codigoController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Código inválido o expirado'),
          backgroundColor: CeasColors.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return PopScope(
      // Al retroceder, borrar el temp_token de memoria
      onPopInvokedWithResult: (didPop, result) {
        Provider.of<AuthProvider>(context, listen: false).clearTempToken();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Verificación 2FA'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).clearTempToken();
              context.go('/login');
            },
          ),
          backgroundColor: CeasColors.primaryGreen,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 24),

                // Icono de seguridad
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: CeasColors.primaryGreen.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shield_rounded,
                    size: 44,
                    color: CeasColors.primaryGreen,
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Verificación en dos pasos',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: CeasColors.darkText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Ingresa el código de 6 dígitos de tu aplicación autenticadora '
                  '(Google Authenticator, Authy, etc.)',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: CeasColors.subtleText,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),

                // Campo de código TOTP
                TextFormField(
                  controller: _codigoController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  enabled: !authProvider.isLoading,
                  autofocus: true,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 12,
                    color: CeasColors.darkText,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••••',
                    hintStyle: TextStyle(
                      color: CeasColors.subtleText.withOpacity(0.4),
                      fontSize: 32,
                      letterSpacing: 12,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      vertical: 20,
                      horizontal: 16,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(
                        color: CeasColors.primaryGreen.withOpacity(0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: CeasColors.primaryGreen,
                        width: 2,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.length != 6) {
                      return 'Ingresa los 6 dígitos del código';
                    }
                    if (!RegExp(r'^\d{6}$').hasMatch(value)) {
                      return 'Solo se permiten números';
                    }
                    return null;
                  },
                  onFieldSubmitted: (_) => _handleVerificar(),
                ),
                const SizedBox(height: 32),

                // Botón verificar
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: authProvider.isLoading ? null : _handleVerificar,
                    icon: authProvider.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.verified_user_rounded),
                    label: Text(
                      authProvider.isLoading ? 'Verificando...' : 'Verificar',
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Ayuda
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: CeasColors.cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: CeasColors.subtleText,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'El código cambia cada 30 segundos. '
                          'Si el código expiró, espera al siguiente sin cerrar esta pantalla.',
                          style: TextStyle(
                            fontSize: 13,
                            color: CeasColors.subtleText,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
