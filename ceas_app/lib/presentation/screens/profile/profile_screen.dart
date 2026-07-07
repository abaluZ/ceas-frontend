import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_roles.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../data/models/role_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/api_service.dart';
import '../../../data/services/user_service.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/dynamic_nav_bar.dart';

/// Pantalla de perfil - CEAS
///
/// ⚠️ SEGURIDAD:
/// - Datos sensibles protegidos
/// - Re-autenticación para cambios críticos
/// - RBAC: Admin ve gestión de usuarios
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final UserService _userService;
  UserModel? _profile;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _userService = UserService(apiService: getIt<ApiService>());
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final profile = await _userService.getMyProfile();
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando perfil', e);
      setState(() {
        _error = 'Error al cargar el perfil';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final user = authProvider.user;
    final isSuperAdmin = user?.isSuperAdmin ?? false;

    return DefaultTabController(
      length: isSuperAdmin ? 2 : 1,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Mi Perfil'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/dashboard');
              }
            },
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Cerrar sesión',
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Cerrar sesión'),
                    content: const Text(
                        '¿Estás seguro de que deseas cerrar sesión?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Cerrar sesión',
                            style: TextStyle(color: CeasColors.error)),
                      ),
                    ],
                  ),
                );
                if (confirm == true && context.mounted) {
                  await authProvider.logout();
                  if (context.mounted) context.go('/login');
                }
              },
            ),
          ],
          bottom: isSuperAdmin
              ? const TabBar(
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.person_outline_rounded, size: 18),
                          SizedBox(width: 6),
                          Text('Mi Perfil'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.admin_panel_settings_outlined, size: 18),
                          SizedBox(width: 6),
                          Text('Usuarios'),
                        ],
                      ),
                    ),
                  ],
                )
              : null,
        ),
        bottomNavigationBar: const DynamicNavBar(currentRoute: '/profile'),
        body: isSuperAdmin
            ? TabBarView(
                children: [
                  _buildMyProfileTab(),
                  _AdminUsersTab(userService: _userService),
                ],
              )
            : _buildMyProfileTab(),
      ),
    );
  }

  Widget _buildMyProfileTab() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: CeasColors.error.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.error_outline,
                    size: 36, color: CeasColors.error),
              ),
              const SizedBox(height: 16),
              Text(_error!, style: const TextStyle(fontSize: 16)),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _loadProfile,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      );
    }

    final profile = _profile;
    if (profile == null) {
      return const Center(child: Text('No se pudo cargar el perfil'));
    }

    return RefreshIndicator(
      onRefresh: _loadProfile,
      color: CeasColors.primaryGreen,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          children: [
            // Header con gradiente
            _buildProfileHeader(profile),

            // Contenido
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  _buildInfoCard(profile),
                  const SizedBox(height: 16),
                  _buildRolesCard(profile),
                  const SizedBox(height: 16),
                  _buildAccessCard(profile),
                  const SizedBox(height: 16),
                  _buildSecurityCard(),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileHeader(UserModel profile) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [CeasColors.primaryGreen, CeasColors.darkGreen],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        children: [
          // Avatar
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.15),
              border:
                  Border.all(color: Colors.white.withOpacity(0.4), width: 3),
            ),
            child: Center(
              child: Text(
                profile.nombre.isNotEmpty
                    ? profile.nombre[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            profile.nombreCompleto,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            profile.email,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: profile.activo
                      ? Colors.white.withOpacity(0.2)
                      : CeasColors.error.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      profile.activo
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      size: 16,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      profile.activo ? 'Cuenta Activa' : 'Cuenta Inactiva',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(UserModel profile) {
    return Container(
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: CeasColors.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.info_outline,
                    color: CeasColors.primaryGreen, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Información Personal',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          _infoRow(Icons.person_outline, 'Nombre', profile.nombreCompleto),
          _infoRow(Icons.email_outlined, 'Correo', profile.email),
          if (profile.telefono != null && profile.telefono!.isNotEmpty)
            _infoRow(Icons.phone_outlined, 'Teléfono', profile.telefono!),
          _infoRow(
            Icons.verified_outlined,
            'Email verificado',
            profile.emailVerificado ? 'Sí' : 'No',
          ),
          if (profile.createdAt != null)
            _infoRow(
              Icons.calendar_today_outlined,
              'Miembro desde',
              _formatDate(profile.createdAt!),
            ),
        ],
      ),
    );
  }

  Widget _buildRolesCard(UserModel profile) {
    return Container(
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.deepPurple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shield_outlined,
                    color: Colors.deepPurple, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Roles Asignados',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          if (profile.roles.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: CeasColors.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline, color: CeasColors.subtleText, size: 20),
                  SizedBox(width: 8),
                  Text('Sin roles asignados',
                      style: TextStyle(color: CeasColors.subtleText)),
                ],
              ),
            )
          else
            ...profile.roles.map((role) {
              final roleColor = _getRoleColor(role);
              final roleName = _getRoleDisplayName(role);
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      roleColor.withOpacity(0.08),
                      roleColor.withOpacity(0.03),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: roleColor.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: roleColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.shield_rounded,
                          color: roleColor, size: 22),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            roleName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: roleColor,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _getRoleDescription(role),
                            style: const TextStyle(
                              fontSize: 12,
                              color: CeasColors.subtleText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildAccessCard(UserModel profile) {
    final allModules = [
      _AccessModule(
        name: 'Usuarios',
        icon: Icons.people_outline,
        permissions: [
          'usuarios:crear',
          'usuarios:leer',
          'usuarios:actualizar',
          'usuarios:eliminar',
          'usuarios:asignar_roles'
        ],
      ),
      _AccessModule(
        name: 'Pagos',
        icon: Icons.account_balance_wallet_outlined,
        permissions: [
          'pagos:crear',
          'pagos:leer',
          'pagos:actualizar',
          'pagos:procesar'
        ],
      ),
      _AccessModule(
        name: 'Servicios',
        icon: Icons.holiday_village_outlined,
        permissions: [
          'servicios:crear',
          'servicios:leer',
          'servicios:actualizar',
          'servicios:eliminar'
        ],
      ),
      _AccessModule(
        name: 'Reservas',
        icon: Icons.calendar_month_outlined,
        permissions: [
          'reservas:crear',
          'reservas:leer',
          'reservas:actualizar',
          'reservas:cancelar'
        ],
      ),
      _AccessModule(
        name: 'Publicaciones',
        icon: Icons.feed_outlined,
        permissions: [
          'publicaciones:crear',
          'publicaciones:leer',
          'publicaciones:actualizar',
          'publicaciones:eliminar',
          'publicaciones:publicar'
        ],
      ),
      _AccessModule(
        name: 'Auditoría',
        icon: Icons.history_rounded,
        permissions: ['auditoria:leer', 'auditoria:exportar'],
      ),
      _AccessModule(
        name: 'Administración',
        icon: Icons.admin_panel_settings_outlined,
        permissions: [
          'administracion:roles',
          'administracion:configuracion'
        ],
      ),
    ];

    final userRoles = profile.roles
        .map((r) => AppRole.fromString(r))
        .whereType<AppRole>()
        .toList();

    return Container(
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: CeasColors.gold.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.lock_open_outlined,
                    color: CeasColors.gold, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Accesos del Sistema',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          ...allModules.map((module) {
            final hasAccess = module.permissions
                .any((perm) => RolePermissions.hasAnyPermission(userRoles, perm));
            final grantedCount = module.permissions
                .where(
                    (perm) => RolePermissions.hasAnyPermission(userRoles, perm))
                .length;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: hasAccess
                    ? CeasColors.success.withOpacity(0.04)
                    : CeasColors.cream,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: hasAccess
                      ? CeasColors.success.withOpacity(0.15)
                      : Colors.transparent,
                ),
              ),
              child: ListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: hasAccess
                        ? CeasColors.success.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    module.icon,
                    color: hasAccess ? CeasColors.success : Colors.grey,
                    size: 20,
                  ),
                ),
                title: Text(
                  module.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: hasAccess ? CeasColors.darkText : Colors.grey,
                  ),
                ),
                subtitle: Text(
                  hasAccess
                      ? '$grantedCount/${module.permissions.length} permisos'
                      : 'Sin acceso',
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        hasAccess ? CeasColors.success : CeasColors.subtleText,
                  ),
                ),
                trailing: Icon(
                  hasAccess
                      ? Icons.check_circle_rounded
                      : Icons.cancel_outlined,
                  color: hasAccess ? CeasColors.success : Colors.grey.shade300,
                  size: 22,
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildSecurityCard() {
    return Container(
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
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: CeasColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.lock_outline_rounded,
                    color: CeasColors.error, size: 20),
              ),
              const SizedBox(width: 12),
              const Text(
                'Seguridad',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),
          // Criterios de seguridad
          _securityItem(Icons.verified_user_outlined, 'Autenticación JWT',
              'Tokens seguros con expiración automática'),
          _securityItem(Icons.admin_panel_settings_outlined,
              'Control de acceso por roles (RBAC)',
              'Permisos diferenciados según el rol asignado'),
          _securityItem(Icons.password_rounded, 'Gestión segura de contraseñas',
              'Cifrado bcrypt · Mínimo 8 caracteres, mayúscula, número y símbolo'),
          _securityItem(Icons.phonelink_lock_rounded, 'Autenticación en dos pasos (2FA)',
              'Protección TOTP adicional al iniciar sesión'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => context.push('/profile/two-factor-setup'),
              icon: const Icon(Icons.security_rounded),
              label: const Text('Configurar 2FA'),
              style: OutlinedButton.styleFrom(
                foregroundColor: CeasColors.primaryGreen,
                side: BorderSide(color: CeasColors.primaryGreen.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _showChangePasswordDialog(),
              icon: const Icon(Icons.lock_reset_rounded),
              label: const Text('Cambiar contraseña'),
              style: OutlinedButton.styleFrom(
                foregroundColor: CeasColors.error,
                side: BorderSide(color: CeasColors.error.withOpacity(0.5)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _securityItem(IconData icon, String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: CeasColors.primaryGreen.withOpacity(0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 16, color: CeasColors.primaryGreen),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 14, color: CeasColors.success),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(title,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                  ),
                ]),
                const SizedBox(height: 2),
                Text(subtitle,
                    overflow: TextOverflow.visible,
                    style: const TextStyle(
                        fontSize: 12, color: CeasColors.subtleText)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool showCurrent = false;
    bool showNew = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Row(children: [
            Icon(Icons.lock_reset_rounded, color: CeasColors.primaryGreen),
            SizedBox(width: 8),
            Text('Cambiar Contraseña'),
          ]),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(
                  controller: currentCtrl,
                  obscureText: !showCurrent,
                  decoration: InputDecoration(
                    labelText: 'Contraseña actual',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(showCurrent
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setS(() => showCurrent = !showCurrent),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: newCtrl,
                  obscureText: !showNew,
                  decoration: InputDecoration(
                    labelText: 'Nueva contraseña',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(showNew
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      onPressed: () => setS(() => showNew = !showNew),
                    ),
                    helperText: 'Mín. 8 chars, mayúscula, número y símbolo',
                    helperMaxLines: 2,
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Requerido';
                    if (v.length < 8) return 'Mínimo 8 caracteres';
                    if (!v.contains(RegExp(r'[A-Z]')))
                      return 'Debe tener al menos una mayúscula';
                    if (!v.contains(RegExp(r'[0-9]')))
                      return 'Debe tener al menos un número';
                    if (!v.contains(RegExp(r'[^A-Za-z0-9]')))
                      return 'Debe tener al menos un símbolo';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirmar nueva contraseña',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Requerido';
                    if (v != newCtrl.text) return 'Las contraseñas no coinciden';
                    return null;
                  },
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(ctx).pop();
                try {
                  await _userService.changePassword(
                    currentPassword: currentCtrl.text,
                    newPassword: newCtrl.text,
                  );
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content: Text('Contraseña actualizada correctamente'),
                      backgroundColor: CeasColors.success,
                    ));
                  }
                } catch (e) {
                  if (mounted) {
                    final msg = e.toString().contains('incorrecta')
                        ? 'Contraseña actual incorrecta'
                        : 'Error al cambiar la contraseña';
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                      content: Text(msg),
                      backgroundColor: CeasColors.error,
                    ));
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: CeasColors.subtleText),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              color: CeasColors.subtleText,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final months = [
      'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
      'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
    ];
    return '${date.day} de ${months[date.month - 1]} de ${date.year}';
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'SUPER_ADMINISTRADOR':
        return Colors.deepPurple;
      case 'ADMINISTRADOR_FINANCIERO':
        return CeasColors.primaryGreen;
      case 'ADMINISTRADOR_DEPORTIVO':
        return CeasColors.info;
      case 'ADMINISTRADOR_HOTEL_SALONES':
        return CeasColors.gold;
      case 'ADMINISTRADOR_COMEDORES':
        return CeasColors.warning;
      case 'USUARIO_GENERAL':
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }

  String _getRoleDisplayName(String role) {
    switch (role) {
      case 'SUPER_ADMINISTRADOR':
        return 'Super Administrador';
      case 'ADMINISTRADOR_FINANCIERO':
        return 'Administrador Financiero';
      case 'ADMINISTRADOR_DEPORTIVO':
        return 'Administrador Deportivo';
      case 'ADMINISTRADOR_HOTEL_SALONES':
        return 'Administrador Hotel y Salones';
      case 'ADMINISTRADOR_COMEDORES':
        return 'Administrador de Comedores';
      case 'USUARIO_GENERAL':
        return 'Usuario General';
      default:
        return role;
    }
  }

  String _getRoleDescription(String role) {
    switch (role) {
      case 'SUPER_ADMINISTRADOR':
        return 'Acceso total al sistema';
      case 'ADMINISTRADOR_FINANCIERO':
        return 'Gestión de pagos y auditoría';
      case 'ADMINISTRADOR_DEPORTIVO':
        return 'Gestión deportiva, reservas y publicaciones';
      case 'ADMINISTRADOR_HOTEL_SALONES':
        return 'Gestión de hotel, salones y reservas';
      case 'ADMINISTRADOR_COMEDORES':
        return 'Gestión de comedores y reservas';
      case 'USUARIO_GENERAL':
        return 'Acceso básico al sistema';
      default:
        return 'Rol del sistema';
    }
  }
}

// =============================================
// Modelo auxiliar para módulos de acceso
// =============================================
class _AccessModule {
  final String name;
  final IconData icon;
  final List<String> permissions;

  const _AccessModule({
    required this.name,
    required this.icon,
    required this.permissions,
  });
}

// =============================================
// Tab de administración de usuarios
// =============================================
class _AdminUsersTab extends StatefulWidget {
  final UserService userService;

  const _AdminUsersTab({required this.userService});

  @override
  State<_AdminUsersTab> createState() => _AdminUsersTabState();
}

class _AdminUsersTabState extends State<_AdminUsersTab> {
  List<UserModel> _users = [];
  List<RoleModel> _allRoles = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  int _currentPage = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        widget.userService.getUsers(
          page: _currentPage,
          limit: 20,
          search: _searchQuery.isNotEmpty ? _searchQuery : null,
        ),
        widget.userService.getAllRoles(),
      ]);

      final usersResult = results[0] as Map<String, dynamic>;
      final roles = results[1] as List<RoleModel>;

      if (mounted) setState(() {
        _users = usersResult['users'] as List<UserModel>;
        _totalPages = usersResult['pagination']['totalPages'] as int? ?? 1;
        _allRoles = roles;
        _isLoading = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando usuarios', e);
      if (mounted) setState(() {
        _error = 'Error al cargar los usuarios';
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleUserStatus(UserModel user) async {
    try {
      if (user.activo) {
        await widget.userService.disableUser(user.id);
      } else {
        await widget.userService.enableUser(user.id);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              user.activo
                  ? '${user.nombreCompleto} desactivado'
                  : '${user.nombreCompleto} activado',
            ),
            backgroundColor: CeasColors.success,
          ),
        );
      }
      await _loadData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: CeasColors.error,
          ),
        );
      }
    }
  }

  Future<void> _showChangeRoleDialog(UserModel user) async {
    RoleModel? selectedRole;

    if (user.roles.isNotEmpty) {
      selectedRole = _allRoles.cast<RoleModel?>().firstWhere(
            (r) => r!.nombre == user.roles.first,
            orElse: () => null,
          );
    }

    final result = await showDialog<RoleModel>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: Text('Cambiar rol de ${user.nombreCompleto}'),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: CeasColors.paleGreen.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.info_outline,
                                size: 18, color: CeasColors.primaryGreen),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Rol actual: ${user.roles.isNotEmpty ? _getRoleDisplayName(user.roles.first) : "Sin rol"}',
                                style: const TextStyle(
                                  color: CeasColors.darkGreen,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text('Seleccionar nuevo rol:',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      ..._allRoles.where((r) => r.activo).map((role) {
                        final isSelected = selectedRole?.id == role.id;
                        final roleColor = _getRoleColor(role.nombre);
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? roleColor.withOpacity(0.08)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? roleColor.withOpacity(0.3)
                                  : Colors.grey.withOpacity(0.15),
                            ),
                          ),
                          child: RadioListTile<RoleModel>(
                            value: role,
                            groupValue: selectedRole,
                            title: Text(
                              _getRoleDisplayName(role.nombre),
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: role.descripcion != null
                                ? Text(role.descripcion!,
                                    style: const TextStyle(fontSize: 12))
                                : null,
                            onChanged: (val) {
                              setDialogState(() => selectedRole = val);
                            },
                            activeColor: roleColor,
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: selectedRole != null
                      ? () => Navigator.of(ctx).pop(selectedRole)
                      : null,
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result != null) {
      try {
        await widget.userService.updateUserRole(user.id, result.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Rol de ${user.nombreCompleto} actualizado a ${_getRoleDisplayName(result.nombre)}',
              ),
              backgroundColor: CeasColors.success,
            ),
          );
        }
        await _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error actualizando rol: ${e.toString()}'),
              backgroundColor: CeasColors.error,
            ),
          );
        }
      }
    }
  }

  Future<void> _showCreateUserDialog() async {
    final formKey = GlobalKey<FormState>();
    final nombreCtrl = TextEditingController();
    final apellidoCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final telefonoCtrl = TextEditingController();
    RoleModel? selectedRole;
    bool obscurePassword = true;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              title: const Row(
                children: [
                  Icon(Icons.person_add_outlined,
                      color: CeasColors.primaryGreen),
                  SizedBox(width: 8),
                  Text('Crear Nuevo Usuario'),
                ],
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: nombreCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nombre *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Campo requerido' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: apellidoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Apellido *',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Campo requerido' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Correo electrónico *',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        keyboardType: TextInputType.emailAddress,
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Campo requerido';
                          if (!v.contains('@')) return 'Email inválido';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: passwordCtrl,
                        obscureText: obscurePassword,
                        decoration: InputDecoration(
                          labelText: 'Contraseña *',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined),
                            onPressed: () {
                              setDialogState(
                                  () => obscurePassword = !obscurePassword);
                            },
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) return 'Campo requerido';
                          if (v.length < 8) return 'Mínimo 8 caracteres';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: telefonoCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Teléfono (opcional)',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<RoleModel>(
                        decoration: const InputDecoration(
                          labelText: 'Rol',
                          prefixIcon: Icon(Icons.shield_outlined),
                        ),
                        value: selectedRole,
                        items: _allRoles
                            .where((r) => r.activo)
                            .map((role) => DropdownMenuItem(
                                  value: role,
                                  child: Text(
                                      _getRoleDisplayName(role.nombre)),
                                ))
                            .toList(),
                        onChanged: (val) {
                          setDialogState(() => selectedRole = val);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: const Text('Cancelar'),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(ctx).pop(true);
                    }
                  },
                  icon: const Icon(Icons.person_add, size: 18),
                  label: const Text('Crear'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true) {
      try {
        await widget.userService.createUser(
          email: emailCtrl.text.trim(),
          password: passwordCtrl.text,
          nombre: nombreCtrl.text.trim(),
          apellido: apellidoCtrl.text.trim(),
          telefono: telefonoCtrl.text.trim().isNotEmpty
              ? telefonoCtrl.text.trim()
              : null,
          rolId: selectedRole?.id,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Usuario creado exitosamente'),
              backgroundColor: CeasColors.success,
            ),
          );
        }
        await _loadData();
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error creando usuario: ${e.toString()}'),
              backgroundColor: CeasColors.error,
            ),
          );
        }
      }
    }

    nombreCtrl.dispose();
    apellidoCtrl.dispose();
    emailCtrl.dispose();
    passwordCtrl.dispose();
    telefonoCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Barra de búsqueda
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar miembro...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                                _currentPage = 1;
                              });
                              _loadData();
                            },
                          )
                        : null,
                  ),
                  onSubmitted: (value) {
                    setState(() {
                      _searchQuery = value;
                      _currentPage = 1;
                    });
                    _loadData();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Container(
                decoration: BoxDecoration(
                  color: CeasColors.primaryGreen,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: CeasColors.primaryGreen.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: _showCreateUserDialog,
                  icon: const Icon(Icons.person_add_rounded,
                      color: Colors.white),
                  tooltip: 'Crear usuario',
                ),
              ),
            ],
          ),
        ),

        // Lista de usuarios
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: CeasColors.error.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.error_outline,
                                color: CeasColors.error, size: 32),
                          ),
                          const SizedBox(height: 16),
                          Text(_error!),
                          const SizedBox(height: 12),
                          OutlinedButton(
                              onPressed: _loadData,
                              child: const Text('Reintentar')),
                        ],
                      ),
                    )
                  : _users.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: CeasColors.paleGreen.withOpacity(0.5),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.people_outline,
                                    size: 32,
                                    color: CeasColors.primaryGreen),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _searchQuery.isNotEmpty
                                    ? 'No se encontraron miembros'
                                    : 'No hay miembros',
                                style: const TextStyle(
                                    color: CeasColors.subtleText),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadData,
                          color: CeasColors.primaryGreen,
                          child: ListView.builder(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: _users.length + 1,
                            itemBuilder: (context, index) {
                              if (index == _users.length) {
                                return _buildPagination();
                              }
                              return _buildUserCard(_users[index]);
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildUserCard(UserModel user) {
    final roleColor =
        _getRoleColor(user.roles.isNotEmpty ? user.roles.first : '');
    final roleName = user.roles.isNotEmpty
        ? _getRoleDisplayName(user.roles.first)
        : 'Sin rol';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: user.activo
              ? Colors.transparent
              : CeasColors.error.withOpacity(0.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                // Avatar
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: user.activo
                        ? roleColor.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.08),
                    border: Border.all(
                      color: user.activo
                          ? roleColor.withOpacity(0.3)
                          : Colors.grey.withOpacity(0.15),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      user.nombre.isNotEmpty
                          ? user.nombre[0].toUpperCase()
                          : '?',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: user.activo ? roleColor : Colors.grey,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              user.nombreCompleto,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: user.activo
                                    ? CeasColors.darkText
                                    : Colors.grey,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: user.activo
                                  ? CeasColors.success.withOpacity(0.1)
                                  : CeasColors.error.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              user.activo ? 'Activo' : 'Inactivo',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: user.activo
                                    ? CeasColors.success
                                    : CeasColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        user.email,
                        style: const TextStyle(
                          fontSize: 13,
                          color: CeasColors.subtleText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: roleColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          roleName,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: roleColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            // Acciones
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _showChangeRoleDialog(user),
                  icon: const Icon(Icons.shield_outlined, size: 16),
                  label:
                      const Text('Rol', style: TextStyle(fontSize: 13)),
                  style: TextButton.styleFrom(
                    foregroundColor: CeasColors.info,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () async {
                    final action = user.activo ? 'desactivar' : 'activar';
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(
                            '${action[0].toUpperCase()}${action.substring(1)} usuario'),
                        content: Text(
                          '¿Estás seguro de que deseas $action a ${user.nombreCompleto}?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: const Text('Cancelar'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: user.activo
                                  ? CeasColors.error
                                  : CeasColors.success,
                            ),
                            child: Text(
                              action[0].toUpperCase() + action.substring(1),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await _toggleUserStatus(user);
                    }
                  },
                  icon: Icon(
                    user.activo
                        ? Icons.block_rounded
                        : Icons.check_circle_outline,
                    size: 16,
                  ),
                  label: Text(
                    user.activo ? 'Desactivar' : 'Activar',
                    style: const TextStyle(fontSize: 13),
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor:
                        user.activo ? CeasColors.error : CeasColors.success,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPagination() {
    if (_totalPages <= 1) return const SizedBox(height: 20);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            decoration: BoxDecoration(
              color: _currentPage > 1
                  ? CeasColors.primaryGreen.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              onPressed: _currentPage > 1
                  ? () {
                      setState(() => _currentPage--);
                      _loadData();
                    }
                  : null,
              icon: const Icon(Icons.chevron_left_rounded),
              color: CeasColors.primaryGreen,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Pág. $_currentPage de $_totalPages',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: CeasColors.darkText,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: _currentPage < _totalPages
                  ? CeasColors.primaryGreen.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: IconButton(
              onPressed: _currentPage < _totalPages
                  ? () {
                      setState(() => _currentPage++);
                      _loadData();
                    }
                  : null,
              icon: const Icon(Icons.chevron_right_rounded),
              color: CeasColors.primaryGreen,
            ),
          ),
        ],
      ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'SUPER_ADMINISTRADOR':
        return Colors.deepPurple;
      case 'ADMINISTRADOR_FINANCIERO':
        return CeasColors.primaryGreen;
      case 'ADMINISTRADOR_DEPORTIVO':
        return CeasColors.info;
      case 'ADMINISTRADOR_HOTEL_SALONES':
        return CeasColors.gold;
      case 'ADMINISTRADOR_COMEDORES':
        return CeasColors.warning;
      case 'USUARIO_GENERAL':
        return Colors.blueGrey;
      default:
        return Colors.grey;
    }
  }

  String _getRoleDisplayName(String role) {
    switch (role) {
      case 'SUPER_ADMINISTRADOR':
        return 'Super Administrador';
      case 'ADMINISTRADOR_FINANCIERO':
        return 'Admin. Financiero';
      case 'ADMINISTRADOR_DEPORTIVO':
        return 'Admin. Deportivo';
      case 'ADMINISTRADOR_HOTEL_SALONES':
        return 'Admin. Hotel y Salones';
      case 'ADMINISTRADOR_COMEDORES':
        return 'Admin. Comedores';
      case 'USUARIO_GENERAL':
        return 'Usuario General';
      default:
        return role;
    }
  }
}
