import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/services/auth_service.dart';

class TwoFactorSetupScreen extends StatefulWidget {
  const TwoFactorSetupScreen({super.key});

  @override
  State<TwoFactorSetupScreen> createState() => _TwoFactorSetupScreenState();
}

class _TwoFactorSetupScreenState extends State<TwoFactorSetupScreen>
    with SingleTickerProviderStateMixin {
  late final AuthService _authService;
  late AnimationController _animCtrl;
  late Animation<double> _fadeAnim;

  bool _isLoading = true;
  bool _totpHabilitado = false;
  String? _error;

  String? _qrDataUrl;
  String? _secretBase32;
  final _codigoCtrl = TextEditingController();
  bool _activando = false;

  final _passwordCtrl = TextEditingController();
  bool _showPassword = false;
  bool _deshabilitando = false;

  @override
  void initState() {
    super.initState();
    _authService = getIt<AuthService>();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _loadStatus();
  }

  @override
  void dispose() {
    _codigoCtrl.dispose();
    _passwordCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadStatus() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final habilitado = await _authService.get2FAStatus();
      setState(() { _totpHabilitado = habilitado; _isLoading = false; });
      _animCtrl.forward(from: 0);
    } catch (e) {
      AppLogger.e('Error cargando estado 2FA', e);
      setState(() { _error = 'Error al cargar el estado de 2FA'; _isLoading = false; });
    }
  }

  Future<void> _handleSetup() async {
    setState(() => _activando = true);
    try {
      final data = await _authService.setup2FA();
      setState(() {
        _qrDataUrl = data['qr'] as String?;
        _secretBase32 = data['secret'] as String?;
        _activando = false;
      });
      _animCtrl.forward(from: 0);
    } catch (e) {
      AppLogger.e('Error en setup 2FA', e);
      setState(() => _activando = false);
      if (mounted) _showSnack('Error al generar el QR. Intenta de nuevo.', error: true);
    }
  }

  Future<void> _handleActivar() async {
    final codigo = _codigoCtrl.text.trim();
    if (codigo.length != 6 || !RegExp(r'^\d{6}$').hasMatch(codigo)) {
      _showSnack('Ingresa el código de 6 dígitos de tu aplicación', error: true);
      return;
    }
    setState(() => _activando = true);
    try {
      await _authService.activate2FA(codigo);
      if (mounted) {
        _showSnack('¡2FA activado correctamente!');
        setState(() {
          _totpHabilitado = true;
          _qrDataUrl = null;
          _secretBase32 = null;
          _codigoCtrl.clear();
          _activando = false;
        });
        _animCtrl.forward(from: 0);
      }
    } catch (e) {
      AppLogger.e('Error activando 2FA', e);
      _codigoCtrl.clear();
      setState(() => _activando = false);
      if (mounted) _showSnack('Código inválido. Verifica la hora de tu dispositivo e intenta de nuevo.', error: true);
    }
  }

  Future<void> _handleDeshabilitar() async {
    if (_passwordCtrl.text.isEmpty) {
      _showSnack('Ingresa tu contraseña actual', error: true);
      return;
    }
    setState(() => _deshabilitando = true);
    try {
      await _authService.disable2FA(_passwordCtrl.text);
      if (mounted) {
        _passwordCtrl.clear();
        _showSnack('2FA desactivado correctamente');
        setState(() { _totpHabilitado = false; _deshabilitando = false; });
        _animCtrl.forward(from: 0);
      }
    } catch (e) {
      AppLogger.e('Error deshabilitando 2FA', e);
      _passwordCtrl.clear();
      setState(() => _deshabilitando = false);
      if (mounted) {
        final msg = e.toString().contains('incorrecta')
            ? 'Contraseña incorrecta'
            : 'Error al desactivar el 2FA. Intenta de nuevo.';
        _showSnack(msg, error: true);
      }
    }
  }

  void _showSnack(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg)),
      ]),
      backgroundColor: error ? CeasColors.error : CeasColors.success,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  /// Formatea el secreto TOTP en grupos de 4 para legibilidad
  String _formatSecret(String secret) {
    final buf = StringBuffer();
    for (int i = 0; i < secret.length; i++) {
      if (i > 0 && i % 4 == 0) buf.write('  ');
      buf.write(secret[i]);
    }
    return buf.toString();
  }

  Uint8List? _decodeQr(String dataUrl) {
    try {
      return base64Decode(dataUrl.split(',').last);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        title: const Text(
          'Autenticación en dos pasos',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 17),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/profile'),
        ),
        backgroundColor: CeasColors.primaryGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : FadeTransition(
                  opacity: _fadeAnim,
                  child: _totpHabilitado
                      ? _buildDeshabilitarView()
                      : _buildActivarView(),
                ),
    );
  }

  // ── Error ────────────────────────────────────────────────────────────────

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: CeasColors.error.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded, size: 36, color: CeasColors.error),
            ),
            const SizedBox(height: 16),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: CeasColors.subtleText)),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _loadStatus,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  // ── Flujo de ACTIVACIÓN ───────────────────────────────────────────────────

  Widget _buildActivarView() {
    if (_qrDataUrl == null) return _buildIntro();
    return _buildQrStep();
  }

  Widget _buildIntro() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(children: [
        // Hero card
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 32),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [CeasColors.primaryGreen, CeasColors.darkGreen],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: CeasColors.primaryGreen.withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.security_rounded,
                  size: 38, color: Colors.white),
            ),
            const SizedBox(height: 16),
            const Text(
              'Protege tu cuenta',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'El 2FA añade una segunda capa de seguridad. '
              'Además de tu contraseña, necesitarás un código temporal de tu aplicación autenticadora.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withOpacity(0.85),
                fontSize: 13,
                height: 1.55,
              ),
            ),
          ]),
        ),
        const SizedBox(height: 28),

        // Pasos
        _stepCard(
          number: '1',
          icon: Icons.phone_android_rounded,
          title: 'Instala una app autenticadora',
          subtitle: 'Google Authenticator, Authy o Microsoft Authenticator',
          iconColor: CeasColors.info,
        ),
        const SizedBox(height: 12),
        _stepCard(
          number: '2',
          icon: Icons.qr_code_scanner_rounded,
          title: 'Escanea el código QR',
          subtitle: 'Vincula tu cuenta en la aplicación',
          iconColor: CeasColors.warning,
        ),
        const SizedBox(height: 12),
        _stepCard(
          number: '3',
          icon: Icons.verified_user_rounded,
          title: 'Confirma con un código',
          subtitle: 'Ingresa el código de 6 dígitos para activar',
          iconColor: CeasColors.success,
        ),
        const SizedBox(height: 32),

        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton.icon(
            onPressed: _activando ? null : _handleSetup,
            style: FilledButton.styleFrom(
              backgroundColor: CeasColors.primaryGreen,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            icon: _activando
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : const Icon(Icons.lock_open_rounded),
            label: Text(
              _activando ? 'Generando...' : 'Activar autenticación 2FA',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(height: 16),
      ]),
    );
  }

  Widget _stepCard({
    required String number,
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(children: [
        Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 14)),
            const SizedBox(height: 3),
            Text(subtitle,
                style: const TextStyle(
                    fontSize: 12, color: CeasColors.subtleText)),
          ],
        )),
        Container(
          width: 28, height: 28,
          decoration: BoxDecoration(
            color: CeasColors.cream,
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(number,
                style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: CeasColors.primaryGreen,
                    fontSize: 13)),
          ),
        ),
      ]),
    );
  }

  Widget _buildQrStep() {
    final qrBytes = _decodeQr(_qrDataUrl!);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(children: [
        // Indicador de progreso
        _progressIndicator(currentStep: 1),
        const SizedBox(height: 28),

        // ── Paso 1: QR ──────────────────────────────────────
        _sectionLabel('Paso 1', 'Escanea el código QR',
            Icons.qr_code_2_rounded, CeasColors.info),
        const SizedBox(height: 6),
        Text(
          'Abre tu aplicación autenticadora y escanea el siguiente código.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: CeasColors.subtleText, height: 1.4),
        ),
        const SizedBox(height: 20),

        // QR card
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 20,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            if (qrBytes != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(qrBytes, width: 200, height: 200),
              )
            else
              Container(
                width: 200, height: 200,
                decoration: BoxDecoration(
                  color: CeasColors.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Icon(Icons.broken_image_outlined,
                      size: 48, color: CeasColors.subtleText),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_rounded,
                    size: 14, color: CeasColors.primaryGreen),
                const SizedBox(width: 4),
                Text('CEAS · Autenticador',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: CeasColors.primaryGreen.withOpacity(0.8))),
              ],
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // Código manual (sin overflow)
        if (_secretBase32 != null) ...[
          Text(
            '¿No puedes escanear? Ingresa este código manualmente:',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: CeasColors.subtleText),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: _secretBase32!));
              _showSnack('Código copiado al portapapeles');
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: CeasColors.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: CeasColors.primaryGreen.withOpacity(0.25),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _formatSecret(_secretBase32!),
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                        color: CeasColors.darkText,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: CeasColors.primaryGreen.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.copy_rounded,
                        size: 16, color: CeasColors.primaryGreen),
                  ),
                ],
              ),
            ),
          ),
        ],

        const SizedBox(height: 28),
        _dividerWithLabel('Paso 2'),
        const SizedBox(height: 20),

        // ── Paso 2: Verificar ────────────────────────────────
        _sectionLabel('Paso 2', 'Confirma la vinculación',
            Icons.verified_user_rounded, CeasColors.success),
        const SizedBox(height: 6),
        Text(
          'Ingresa el código de 6 dígitos que muestra tu aplicación autenticadora.',
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 13, color: CeasColors.subtleText, height: 1.4),
        ),
        const SizedBox(height: 20),

        // Campo código
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
          child: TextField(
            controller: _codigoCtrl,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            enabled: !_activando,
            autofocus: false,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              letterSpacing: 14,
              color: CeasColors.primaryGreen,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '------',
              hintStyle: TextStyle(
                color: CeasColors.subtleText.withOpacity(0.3),
                fontSize: 30,
                letterSpacing: 14,
              ),
              border: InputBorder.none,
            ),
          ),
        ),
        const SizedBox(height: 20),

        SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton.icon(
            onPressed: _activando ? null : _handleActivar,
            style: FilledButton.styleFrom(
              backgroundColor: CeasColors.success,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            icon: _activando
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.5, color: Colors.white))
                : const Icon(Icons.check_circle_rounded),
            label: Text(
              _activando ? 'Activando...' : 'Confirmar y activar 2FA',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  // ── Flujo de DESACTIVACIÓN ────────────────────────────────────────────────

  Widget _buildDeshabilitarView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(children: [
        // Badge activo
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CeasColors.success.withOpacity(0.12),
                CeasColors.success.withOpacity(0.04),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: CeasColors.success.withOpacity(0.2)),
          ),
          child: Row(children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: CeasColors.success,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: CeasColors.success.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.verified_user_rounded,
                  color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('2FA Activo',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: CeasColors.success)),
                  SizedBox(height: 3),
                  Text(
                    'Tu cuenta tiene autenticación en dos pasos habilitada.',
                    style: TextStyle(
                        fontSize: 13,
                        color: CeasColors.subtleText,
                        height: 1.4),
                  ),
                ],
              ),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // Qué protege
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: [
            _protectionRow(Icons.lock_rounded,
                'Cada inicio de sesión requiere tu código TOTP'),
            const Divider(height: 20),
            _protectionRow(Icons.phone_android_rounded,
                'Vinculado a tu aplicación autenticadora'),
            const Divider(height: 20),
            _protectionRow(Icons.block_rounded,
                'Bloquea accesos no autorizados aunque roben tu contraseña'),
          ]),
        ),
        const SizedBox(height: 28),

        // Sección desactivar
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: CeasColors.error.withOpacity(0.15)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                width: 38, height: 38,
                decoration: BoxDecoration(
                  color: CeasColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.no_encryption_rounded,
                    color: CeasColors.error, size: 20),
              ),
              const SizedBox(width: 12),
              const Text('Desactivar 2FA',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700)),
            ]),
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: CeasColors.error.withOpacity(0.05),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(children: [
                const Icon(Icons.warning_amber_rounded,
                    size: 16, color: CeasColors.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Desactivar el 2FA reduce la seguridad de tu cuenta.',
                    style: TextStyle(
                        fontSize: 12,
                        color: CeasColors.error.withOpacity(0.8),
                        height: 1.4),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),

            Text('Confirma tu contraseña actual:',
                style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: CeasColors.darkText)),
            const SizedBox(height: 10),

            TextFormField(
              controller: _passwordCtrl,
              obscureText: !_showPassword,
              enabled: !_deshabilitando,
              decoration: InputDecoration(
                hintText: 'Contraseña actual',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  icon: Icon(_showPassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined),
                  onPressed: () =>
                      setState(() => _showPassword = !_showPassword),
                ),
                filled: true,
                fillColor: const Color(0xFFF5F7F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: CeasColors.error, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _deshabilitando ? null : _handleDeshabilitar,
                icon: _deshabilitando
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: CeasColors.error))
                    : const Icon(Icons.no_encryption_rounded),
                label: Text(
                  _deshabilitando ? 'Desactivando...' : 'Desactivar 2FA',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: CeasColors.error,
                  side: const BorderSide(color: CeasColors.error, width: 1.5),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }

  // ── Widgets auxiliares ────────────────────────────────────────────────────

  Widget _progressIndicator({required int currentStep}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _stepDot(1, currentStep >= 1, 'Escanear QR'),
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                CeasColors.primaryGreen,
                currentStep >= 2
                    ? CeasColors.success
                    : CeasColors.primaryGreen.withOpacity(0.2),
              ]),
            ),
          ),
        ),
        _stepDot(2, currentStep >= 2, 'Verificar'),
      ],
    );
  }

  Widget _stepDot(int n, bool active, String label) {
    return Column(children: [
      AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: active ? CeasColors.primaryGreen : Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: active
                ? CeasColors.primaryGreen
                : CeasColors.primaryGreen.withOpacity(0.3),
            width: 2,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: CeasColors.primaryGreen.withOpacity(0.3),
                    blurRadius: 8,
                  )
                ]
              : null,
        ),
        child: Center(
          child: Text('$n',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : CeasColors.subtleText,
                  fontSize: 14)),
        ),
      ),
      const SizedBox(height: 4),
      Text(label,
          style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active
                  ? CeasColors.primaryGreen
                  : CeasColors.subtleText)),
    ]);
  }

  Widget _sectionLabel(
      String step, String title, IconData icon, Color color) {
    return Column(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(step,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
                letterSpacing: 0.5)),
      ),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700)),
      ]),
    ]);
  }

  Widget _dividerWithLabel(String label) {
    return Row(children: [
      Expanded(child: Divider(color: Colors.grey.withOpacity(0.3))),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: CeasColors.subtleText.withOpacity(0.6))),
      ),
      Expanded(child: Divider(color: Colors.grey.withOpacity(0.3))),
    ]);
  }

  Widget _protectionRow(IconData icon, String text) {
    return Row(children: [
      Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: CeasColors.success.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: CeasColors.success),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(text,
            style: const TextStyle(fontSize: 13, height: 1.4)),
      ),
      const Icon(Icons.check_circle_rounded,
          size: 18, color: CeasColors.success),
    ]);
  }
}
