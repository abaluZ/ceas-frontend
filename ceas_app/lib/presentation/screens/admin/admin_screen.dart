import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/di/injection_container.dart';
import '../../../data/services/user_service.dart';
import '../../../data/services/audit_service.dart';
import '../../../data/services/payment_service.dart';
import '../../../data/services/service_service.dart';
import '../../../data/services/publication_service.dart';
import '../../../data/services/reservation_service.dart';
import '../../../data/services/api_service.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/role_model.dart';
import '../../../data/models/audit_model.dart';
import '../../../data/models/payment_model.dart';
import '../../../data/models/service_model.dart';
import '../../../data/models/publication_model.dart';
import '../../../data/models/reservation_model.dart';
import '../../../core/utils/logger.dart';

/// Pantalla de administración
/// 
/// ⚠️ SEGURIDAD:
/// - Acceso exclusivo para roles administrativos
/// - Confirmación doble para acciones destructivas
/// - Registro inmutable de todas las acciones
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final UserService _userService;
  late final AuditService _auditService;
  late final PaymentService _paymentService;
  late final ServiceService _serviceService;
  late final PublicationService _publicationService;
  late final ReservationService _reservationService;

  // Usuarios
  List<UserModel> _users = [];
  bool _isLoadingUsers = true;
  String? _errorUsers;
  String _searchQuery = '';

  // Roles y Permisos
  String? _selectedUserId;
  List<RoleModel> _userRoles = [];
  List<PermissionModel> _userPermissions = [];
  List<RoleModel> _allRoles = [];
  List<PermissionModel> _allPermissions = [];
  bool _isLoadingRoles = false;

  // Auditoría
  List<AuditLogModel> _auditLogs = [];
  bool _isLoadingAudit = true;
  String? _errorAudit;
  String? _selectedAccion;
  String? _selectedEntidad;

  final List<String> _acciones = [
    'login',
    'logout',
    'crear',
    'leer',
    'actualizar',
    'eliminar',
    'modificar',
  ];

  final List<String> _entidades = [
    'usuarios',
    'pagos',
    'servicios',
    'reservas',
    'publicaciones',
  ];

  // Pagos y Acciones
  ValorAccionesModel? _accionesValue;
  bool _isLoadingAcciones = false;
  final TextEditingController _valorAccionController = TextEditingController();
  final TextEditingController _numeroAccionesController = TextEditingController();
  final TextEditingController _fechaAdquisicionController = TextEditingController();
  String? _selectedUserForAcciones;
  List<AccionesCampoModel> _allAcciones = [];
  bool _isLoadingAllAcciones = false;

  // Servicios
  List<ServiceModel> _services = [];
  bool _isLoadingServices = true;
  String? _errorServices;

  // Publicaciones
  List<PublicationModel> _publications = [];
  bool _isLoadingPublications = true;
  String? _errorPublications;

  // Reservas
  List<ReservationModel> _reservations = [];
  bool _isLoadingReservations = true;
  String? _errorReservations;

  // Pagos (todos)
  List<PaymentModel> _allPayments = [];
  bool _isLoadingAllPayments = true;
  String? _errorAllPayments;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 8, vsync: this);
    _userService = UserService(apiService: getIt<ApiService>());
    _auditService = AuditService(apiService: getIt<ApiService>());
    _paymentService = PaymentService(apiService: getIt<ApiService>());
    _serviceService = ServiceService(apiService: getIt<ApiService>());
    _publicationService = PublicationService(apiService: getIt<ApiService>());
    _reservationService = ReservationService(apiService: getIt<ApiService>());
    _loadUsers();
    _loadAuditLogs();
    _loadAllRolesAndPermissions();
    _loadAccionesValue();
    _loadAllAcciones();
    _loadServices();
    _loadPublications();
    _loadReservations();
    _loadAllPayments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _valorAccionController.dispose();
    _numeroAccionesController.dispose();
    _fechaAdquisicionController.dispose();
    super.dispose();
  }

  // ========== USUARIOS ==========

  Future<void> _loadUsers() async {
    setState(() {
      _isLoadingUsers = true;
      _errorUsers = null;
    });

    try {
      final result = await _userService.getUsers(search: _searchQuery);
      setState(() {
        _users = result['users'] as List<UserModel>;
        _isLoadingUsers = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando usuarios', e);
      setState(() {
        _errorUsers = 'Error al cargar los usuarios';
        _isLoadingUsers = false;
      });
    }
  }

  Future<void> _toggleUserStatus(UserModel user) async {
    final action = user.activo ? 'deshabilitar' : 'habilitar';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('¿$action usuario?'),
        content: Text('¿Estás seguro de que deseas $action a ${user.nombreCompleto}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: user.activo ? Colors.red : Colors.green,
            ),
            child: Text(action.toUpperCase()),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        if (user.activo) {
          await _userService.disableUser(user.id);
        } else {
          await _userService.enableUser(user.id);
        }
        _loadUsers();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Usuario ${user.activo ? 'deshabilitado' : 'habilitado'} exitosamente'),
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error cambiando estado del usuario', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // ========== ROLES Y PERMISOS ==========

  Future<void> _loadAllRolesAndPermissions() async {
    try {
      final results = await Future.wait([
        _userService.getAllRoles(),
        _userService.getAllPermissions(),
      ]);
      setState(() {
        _allRoles = results[0] as List<RoleModel>;
        _allPermissions = results[1] as List<PermissionModel>;
      });
    } catch (e) {
      AppLogger.e('Error cargando roles y permisos', e);
    }
  }

  Future<void> _loadUserRolesAndPermissions(String userId) async {
    setState(() {
      _selectedUserId = userId;
      _isLoadingRoles = true;
    });

    try {
      final results = await Future.wait([
        _userService.getUserRoles(userId),
        _userService.getUserPermissions(userId),
      ]);
      setState(() {
        _userRoles = results[0] as List<RoleModel>;
        _userPermissions = results[1] as List<PermissionModel>;
        _isLoadingRoles = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando roles y permisos del usuario', e);
      setState(() {
        _isLoadingRoles = false;
      });
    }
  }

  // ========== AUDITORÍA ==========

  Future<void> _loadAuditLogs() async {
    setState(() {
      _isLoadingAudit = true;
      _errorAudit = null;
    });

    try {
      final result = await _auditService.getAuditLogs(
        accion: _selectedAccion,
        entidad: _selectedEntidad,
      );
      setState(() {
        _auditLogs = result['logs'] as List<AuditLogModel>;
        _isLoadingAudit = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando logs de auditoría', e);
      setState(() {
        _errorAudit = 'Error al cargar los logs';
        _isLoadingAudit = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administración'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/dashboard');
            }
          },
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Usuarios'),
            Tab(text: 'Roles y Permisos'),
            Tab(text: 'Auditoría'),
            Tab(text: 'Pagos y Acciones'),
            Tab(text: 'Servicios'),
            Tab(text: 'Publicaciones'),
            Tab(text: 'Reservas'),
            Tab(text: 'Pagos'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUsersTab(),
          _buildRolesAndPermissionsTab(),
          _buildAuditTab(),
          _buildPagosYAccionesTab(),
          _buildServicesTab(),
          _buildPublicationsTab(),
          _buildReservationsTab(),
          _buildAllPaymentsTab(),
        ],
      ),
    );
  }

  // ========== WIDGETS DE USUARIOS ==========

  Widget _buildUsersTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Buscar usuarios...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
              _loadUsers();
            },
          ),
        ),
        Expanded(
          child: _isLoadingUsers
              ? const Center(child: CircularProgressIndicator())
              : _errorUsers != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorUsers!, textAlign: TextAlign.center, overflow: TextOverflow.visible),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadUsers,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _users.isEmpty
                      ? const Center(child: Text('No hay usuarios'))
                      : RefreshIndicator(
                          onRefresh: _loadUsers,
                          child: ListView.builder(
                            itemCount: _users.length,
                            itemBuilder: (context, index) {
                              final user = _users[index];
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: ListTile(
                                  title: Text(user.nombreCompleto),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(user.email),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 4,
                                        children: user.roles
                                            .map((role) => Chip(
                                                  label: Text(role),
                                                  labelStyle:
                                                      const TextStyle(fontSize: 10),
                                                ))
                                            .toList(),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        user.activo
                                            ? Icons.check_circle
                                            : Icons.cancel,
                                        color: user.activo
                                            ? Colors.green
                                            : Colors.red,
                                      ),
                                      const SizedBox(width: 8),
                                      PopupMenuButton(
                                        itemBuilder: (context) => [
                                          PopupMenuItem(
                                            child: Text(
                                              user.activo
                                                  ? 'Deshabilitar'
                                                  : 'Habilitar',
                                            ),
                                            onTap: () => _toggleUserStatus(user),
                                          ),
                                          PopupMenuItem(
                                            child: const Text('Ver Roles y Permisos'),
                                            onTap: () {
                                              _tabController.animateTo(1);
                                              _loadUserRolesAndPermissions(user.id);
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  // ========== WIDGETS DE ROLES Y PERMISOS ==========

  Widget _buildRolesAndPermissionsTab() {
    return Column(
      children: [
        if (_selectedUserId != null) ...[
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mostrando roles y permisos del usuario seleccionado',
                        style: TextStyle(color: Colors.blue.shade900),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() {
                          _selectedUserId = null;
                          _userRoles = [];
                          _userPermissions = [];
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        Expanded(
          child: _isLoadingRoles
              ? const Center(child: CircularProgressIndicator())
              : _selectedUserId == null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info_outline,
                              size: 64, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(
                            'Selecciona un usuario desde la pestaña Usuarios\npara ver sus roles y permisos',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    )
                  : DefaultTabController(
                      length: 2,
                      child: Column(
                        children: [
                          const TabBar(
                            tabs: [
                              Tab(text: 'Roles'),
                              Tab(text: 'Permisos'),
                            ],
                          ),
                          Expanded(
                            child: TabBarView(
                              children: [
                                _buildUserRoles(),
                                _buildUserPermissions(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildUserRoles() {
    if (_userRoles.isEmpty) {
      return const Center(child: Text('El usuario no tiene roles asignados'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _userRoles.length,
      itemBuilder: (context, index) {
        final role = _userRoles[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text(role.nombre),
            subtitle: role.descripcion != null
                ? Text(role.descripcion!)
                : null,
            trailing: role.activo
                ? const Icon(Icons.check_circle, color: Colors.green)
                : const Icon(Icons.cancel, color: Colors.red),
          ),
        );
      },
    );
  }

  Widget _buildUserPermissions() {
    if (_userPermissions.isEmpty) {
      return const Center(
          child: Text('El usuario no tiene permisos asignados'));
    }

    // Agrupar por recurso
    final grouped = <String, List<PermissionModel>>{};
    for (final perm in _userPermissions) {
      grouped.putIfAbsent(perm.recurso, () => []).add(perm);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        final entry = grouped.entries.elementAt(index);
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: ExpansionTile(
            title: Text(
              entry.key.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            children: entry.value
                .map((perm) => ListTile(
                      title: Text(perm.accion),
                      subtitle: perm.descripcion != null
                          ? Text(perm.descripcion!)
                          : null,
                    ))
                .toList(),
          ),
        );
      },
    );
  }

  // ========== WIDGETS DE AUDITORÍA ==========

  Widget _buildAuditTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Acción',
                    border: OutlineInputBorder(),
                  ),
                  value: _selectedAccion,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todas')),
                    ..._acciones.map((accion) => DropdownMenuItem(
                          value: accion,
                          child: Text(accion),
                        )),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedAccion = value;
                    });
                    _loadAuditLogs();
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Entidad',
                    border: OutlineInputBorder(),
                  ),
                  value: _selectedEntidad,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('Todas')),
                    ..._entidades.map((entidad) => DropdownMenuItem(
                          value: entidad,
                          child: Text(entidad),
                        )),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedEntidad = value;
                    });
                    _loadAuditLogs();
                  },
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingAudit
              ? const Center(child: CircularProgressIndicator())
              : _errorAudit != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorAudit!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadAuditLogs,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _auditLogs.isEmpty
                      ? const Center(child: Text('No hay logs de auditoría'))
                      : RefreshIndicator(
                          onRefresh: _loadAuditLogs,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _auditLogs.length,
                            itemBuilder: (context, index) {
                              final log = _auditLogs[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text('${log.accion} - ${log.entidad}'),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        DateFormat('dd/MM/yyyy HH:mm:ss')
                                            .format(log.timestamp),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      if (log.ipAddress != null)
                                        Text(
                                          'IP: ${log.ipAddress}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                  trailing: Chip(
                                    label: Text(log.resultado),
                                    backgroundColor: _getResultadoColor(log.resultado),
                                  ),
                                  isThreeLine: true,
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  Color _getResultadoColor(String resultado) {
    switch (resultado.toLowerCase()) {
      case 'exito':
        return Colors.green.shade100;
      case 'fallido':
        return Colors.red.shade100;
      case 'denegado':
        return Colors.orange.shade100;
      default:
        return Colors.grey.shade100;
    }
  }

  // ========== SERVICIOS ==========

  Future<void> _loadServices() async {
    setState(() {
      _isLoadingServices = true;
      _errorServices = null;
    });

    try {
      final services = await _serviceService.getServices();
      setState(() {
        _services = services;
        _isLoadingServices = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando servicios', e);
      setState(() {
        _errorServices = 'Error al cargar los servicios';
        _isLoadingServices = false;
      });
    }
  }

  Future<void> _createService() async {
    final nombreController = TextEditingController();
    final descripcionController = TextEditingController();
    final categoriaController = TextEditingController();
    final precioController = TextEditingController();
    final duracionController = TextEditingController();
    final capacidadController = TextEditingController();
    String? selectedCategoria;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Crear Servicio'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedCategoria,
                  items: const [
                    DropdownMenuItem(value: 'hotel', child: Text('Hotel')),
                    DropdownMenuItem(value: 'salon', child: Text('Salón')),
                    DropdownMenuItem(value: 'restaurante', child: Text('Restaurante')),
                    DropdownMenuItem(value: 'tenis', child: Text('Tenis')),
                    DropdownMenuItem(value: 'gimnasio', child: Text('Gimnasio')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedCategoria = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: precioController,
                  decoration: const InputDecoration(
                    labelText: 'Precio (BOB)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: duracionController,
                  decoration: const InputDecoration(
                    labelText: 'Duración (minutos)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: capacidadController,
                  decoration: const InputDecoration(
                    labelText: 'Capacidad Máxima',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nombreController.text.isNotEmpty &&
                    selectedCategoria != null &&
                    precioController.text.isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _serviceService.createService(
          nombre: nombreController.text,
          descripcion: descripcionController.text.isEmpty
              ? null
              : descripcionController.text,
          categoria: selectedCategoria!,
          precio: double.parse(precioController.text),
          duracionMinutos: duracionController.text.isEmpty
              ? null
              : int.parse(duracionController.text),
          capacidadMaxima: capacidadController.text.isEmpty
              ? null
              : int.parse(capacidadController.text),
        );
        _loadServices();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Servicio creado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error creando servicio', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _updateService(ServiceModel service) async {
    final nombreController = TextEditingController(text: service.nombre);
    final descripcionController = TextEditingController(text: service.descripcion ?? '');
    final precioController = TextEditingController(text: service.precio.toStringAsFixed(2));
    final duracionController = TextEditingController(
        text: service.duracionMinutos?.toString() ?? '');
    final capacidadController = TextEditingController(
        text: service.capacidadMaxima?.toString() ?? '');
    String? selectedCategoria = service.categoria;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Servicio'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: descripcionController,
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedCategoria,
                  items: const [
                    DropdownMenuItem(value: 'hotel', child: Text('Hotel')),
                    DropdownMenuItem(value: 'salon', child: Text('Salón')),
                    DropdownMenuItem(value: 'restaurante', child: Text('Restaurante')),
                    DropdownMenuItem(value: 'tenis', child: Text('Tenis')),
                    DropdownMenuItem(value: 'gimnasio', child: Text('Gimnasio')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedCategoria = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: precioController,
                  decoration: const InputDecoration(
                    labelText: 'Precio (BOB)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: duracionController,
                  decoration: const InputDecoration(
                    labelText: 'Duración (minutos)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: capacidadController,
                  decoration: const InputDecoration(
                    labelText: 'Capacidad Máxima',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                CheckboxListTile(
                  title: const Text('Activo'),
                  value: service.activo,
                  onChanged: (value) {},
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _serviceService.updateService(
          id: service.id,
          nombre: nombreController.text,
          descripcion: descripcionController.text.isEmpty
              ? null
              : descripcionController.text,
          categoria: selectedCategoria,
          precio: double.tryParse(precioController.text),
          duracionMinutos: duracionController.text.isEmpty
              ? null
              : int.tryParse(duracionController.text),
          capacidadMaxima: capacidadController.text.isEmpty
              ? null
              : int.tryParse(capacidadController.text),
        );
        _loadServices();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Servicio actualizado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error actualizando servicio', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteService(ServiceModel service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar servicio?'),
        content: Text('¿Estás seguro de eliminar "${service.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _serviceService.deleteService(service.id);
        _loadServices();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Servicio eliminado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error eliminando servicio', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildServicesTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _createService,
                  icon: const Icon(Icons.add),
                  label: const Text('Crear Servicio'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingServices
              ? const Center(child: CircularProgressIndicator())
              : _errorServices != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorServices!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadServices,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _services.isEmpty
                      ? const Center(child: Text('No hay servicios'))
                      : RefreshIndicator(
                          onRefresh: _loadServices,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _services.length,
                            itemBuilder: (context, index) {
                              final service = _services[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(service.nombre),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (service.descripcion != null)
                                        Text(service.descripcion!),
                                      Text('Categoría: ${service.categoria}'),
                                      Text('Precio: ${service.precio.toStringAsFixed(2)} ${service.moneda}'),
                                      Text('Estado: ${service.activo ? "Activo" : "Inactivo"}'),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _updateService(service),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () => _deleteService(service),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  // ========== PUBLICACIONES ==========

  Future<void> _loadPublications() async {
    setState(() {
      _isLoadingPublications = true;
      _errorPublications = null;
    });

    try {
      final result = await _publicationService.getPublications(limit: 100);
      setState(() {
        _publications = result['publications'] as List<PublicationModel>;
        _isLoadingPublications = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando publicaciones', e);
      setState(() {
        _errorPublications = 'Error al cargar las publicaciones';
        _isLoadingPublications = false;
      });
    }
  }

  Future<void> _createPublication() async {
    final tituloController = TextEditingController();
    final contenidoController = TextEditingController();
    String? selectedTipo;
    String? selectedCategoria;
    String? selectedEstado = 'borrador';

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Crear Publicación'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: tituloController,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contenidoController,
                  decoration: const InputDecoration(
                    labelText: 'Contenido',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedTipo,
                  items: const [
                    DropdownMenuItem(value: 'noticia', child: Text('Noticia')),
                    DropdownMenuItem(value: 'evento', child: Text('Evento')),
                    DropdownMenuItem(value: 'anuncio', child: Text('Anuncio')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedTipo = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedCategoria,
                  items: const [
                    DropdownMenuItem(value: 'general', child: Text('General')),
                    DropdownMenuItem(value: 'mantenimiento', child: Text('Mantenimiento')),
                    DropdownMenuItem(value: 'deportivo', child: Text('Deportivo')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedCategoria = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedEstado,
                  items: const [
                    DropdownMenuItem(value: 'borrador', child: Text('Borrador')),
                    DropdownMenuItem(value: 'publicada', child: Text('Publicada')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedEstado = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (tituloController.text.isNotEmpty &&
                    contenidoController.text.isNotEmpty &&
                    selectedTipo != null) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _publicationService.createPublication(
          titulo: tituloController.text,
          contenido: contenidoController.text,
          tipo: selectedTipo!,
          categoria: selectedCategoria,
          estado: selectedEstado ?? 'borrador',
        );
        _loadPublications();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Publicación creada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error creando publicación', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _updatePublication(PublicationModel publication) async {
    final tituloController = TextEditingController(text: publication.titulo);
    final contenidoController = TextEditingController(text: publication.contenido);
    String? selectedTipo = publication.tipo;
    String? selectedCategoria = publication.categoria;
    String? selectedEstado = publication.estado;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Publicación'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: tituloController,
                  decoration: const InputDecoration(
                    labelText: 'Título',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: contenidoController,
                  decoration: const InputDecoration(
                    labelText: 'Contenido',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 5,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Tipo',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedTipo,
                  items: const [
                    DropdownMenuItem(value: 'noticia', child: Text('Noticia')),
                    DropdownMenuItem(value: 'evento', child: Text('Evento')),
                    DropdownMenuItem(value: 'anuncio', child: Text('Anuncio')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedTipo = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Categoría',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedCategoria,
                  items: const [
                    DropdownMenuItem(value: 'general', child: Text('General')),
                    DropdownMenuItem(value: 'mantenimiento', child: Text('Mantenimiento')),
                    DropdownMenuItem(value: 'deportivo', child: Text('Deportivo')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedCategoria = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedEstado,
                  items: const [
                    DropdownMenuItem(value: 'borrador', child: Text('Borrador')),
                    DropdownMenuItem(value: 'publicada', child: Text('Publicada')),
                    DropdownMenuItem(value: 'archivada', child: Text('Archivada')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedEstado = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _publicationService.updatePublication(
          id: publication.id,
          titulo: tituloController.text,
          contenido: contenidoController.text,
          tipo: selectedTipo,
          categoria: selectedCategoria,
          estado: selectedEstado,
        );
        _loadPublications();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Publicación actualizada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error actualizando publicación', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deletePublication(PublicationModel publication) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar publicación?'),
        content: Text('¿Estás seguro de eliminar "${publication.titulo}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _publicationService.deletePublication(publication.id);
        _loadPublications();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Publicación eliminada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error eliminando publicación', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildPublicationsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _createPublication,
                  icon: const Icon(Icons.add),
                  label: const Text('Crear Publicación'),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingPublications
              ? const Center(child: CircularProgressIndicator())
              : _errorPublications != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorPublications!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadPublications,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _publications.isEmpty
                      ? const Center(child: Text('No hay publicaciones'))
                      : RefreshIndicator(
                          onRefresh: _loadPublications,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _publications.length,
                            itemBuilder: (context, index) {
                              final publication = _publications[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(publication.titulo),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Tipo: ${publication.tipo}'),
                                      if (publication.categoria != null)
                                        Text('Categoría: ${publication.categoria}'),
                                      Text('Estado: ${publication.estado}'),
                                      Text(
                                        'Fecha: ${DateFormat('dd/MM/yyyy').format(publication.fechaPublicacion ?? publication.createdAt)}',
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _updatePublication(publication),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () => _deletePublication(publication),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  // ========== RESERVAS ==========

  Future<void> _loadReservations() async {
    setState(() {
      _isLoadingReservations = true;
      _errorReservations = null;
    });

    try {
      final result = await _reservationService.getAllReservations(limit: 100);
      setState(() {
        _reservations = result['reservations'] as List<ReservationModel>;
        _isLoadingReservations = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando reservas', e);
      setState(() {
        _errorReservations = 'Error al cargar las reservas';
        _isLoadingReservations = false;
      });
    }
  }

  Future<void> _updateReservation(ReservationModel reservation) async {
    final fechaController = TextEditingController(
        text: DateFormat('yyyy-MM-dd HH:mm').format(reservation.fechaReserva));
    final numeroPersonasController =
        TextEditingController(text: reservation.numeroPersonas.toString());
    final notasController = TextEditingController(text: reservation.notas ?? '');
    String? selectedEstado = reservation.estado;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Reserva'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: fechaController,
                  decoration: const InputDecoration(
                    labelText: 'Fecha y Hora (YYYY-MM-DD HH:mm)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: numeroPersonasController,
                  decoration: const InputDecoration(
                    labelText: 'Número de Personas',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: notasController,
                  decoration: const InputDecoration(
                    labelText: 'Notas',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedEstado,
                  items: const [
                    DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                    DropdownMenuItem(value: 'confirmada', child: Text('Confirmada')),
                    DropdownMenuItem(value: 'cancelada', child: Text('Cancelada')),
                    DropdownMenuItem(value: 'completada', child: Text('Completada')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedEstado = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _reservationService.updateReservation(
          id: reservation.id,
          fechaReserva: DateTime.tryParse(fechaController.text),
          numeroPersonas: int.tryParse(numeroPersonasController.text),
          notas: notasController.text.isEmpty ? null : notasController.text,
          estado: selectedEstado,
        );
        _loadReservations();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Reserva actualizada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error actualizando reserva', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteReservation(ReservationModel reservation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar reserva?'),
        content: Text(
            '¿Estás seguro de eliminar la reserva del ${DateFormat('dd/MM/yyyy').format(reservation.fechaReserva)}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _reservationService.deleteReservation(reservation.id);
        _loadReservations();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Reserva eliminada exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error eliminando reserva', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildReservationsTab() {
    return Column(
      children: [
        Expanded(
          child: _isLoadingReservations
              ? const Center(child: CircularProgressIndicator())
              : _errorReservations != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorReservations!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadReservations,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _reservations.isEmpty
                      ? const Center(child: Text('No hay reservas'))
                      : RefreshIndicator(
                          onRefresh: _loadReservations,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _reservations.length,
                            itemBuilder: (context, index) {
                              final reservation = _reservations[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(
                                      reservation.servicioNombre ?? 'Servicio'),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                          'Usuario: ${reservation.usuarioEmail ?? reservation.usuarioId}'),
                                      Text(
                                          'Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(reservation.fechaReserva)}'),
                                      Text('Estado: ${reservation.estado}'),
                                      Text(
                                          'Personas: ${reservation.numeroPersonas}'),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _updateReservation(reservation),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () =>
                                            _deleteReservation(reservation),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  // ========== PAGOS (TODOS) ==========

  Future<void> _loadAllPayments() async {
    setState(() {
      _isLoadingAllPayments = true;
      _errorAllPayments = null;
    });

    try {
      // Usar el método del servicio para obtener todos los pagos (solo para administradores)
      final result = await _paymentService.getAllPayments(limit: 100);
      setState(() {
        _allPayments = result['payments'] as List<PaymentModel>;
        _isLoadingAllPayments = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando todos los pagos', e);
      setState(() {
        _errorAllPayments = 'Error al cargar los pagos: ${e.toString()}';
        _isLoadingAllPayments = false;
        _allPayments = [];
      });
    }
  }

  Future<void> _createPayment() async {
    final montoController = TextEditingController();
    final conceptoController = TextEditingController();
    final numeroTransaccionController = TextEditingController();
    String? selectedMetodo = 'transferencia';
    String? selectedEstado = 'pendiente';
    String? selectedUsuario;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Crear Pago'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Usuario',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedUsuario,
                  items: _users.map((user) {
                    return DropdownMenuItem(
                      value: user.id,
                      child: Text('${user.nombreCompleto} (${user.email})'),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setDialogState(() {
                      selectedUsuario = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: montoController,
                  decoration: const InputDecoration(
                    labelText: 'Monto (BOB)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: conceptoController,
                  decoration: const InputDecoration(
                    labelText: 'Concepto',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Método de Pago',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedMetodo,
                  items: const [
                    DropdownMenuItem(value: 'transferencia', child: Text('Transferencia')),
                    DropdownMenuItem(value: 'tarjeta', child: Text('Tarjeta')),
                    DropdownMenuItem(value: 'efectivo', child: Text('Efectivo')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedMetodo = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: numeroTransaccionController,
                  decoration: const InputDecoration(
                    labelText: 'Número de Transacción',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedEstado,
                  items: const [
                    DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                    DropdownMenuItem(value: 'completado', child: Text('Completado')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedEstado = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedUsuario != null &&
                    montoController.text.isNotEmpty &&
                    conceptoController.text.isNotEmpty) {
                  Navigator.pop(context, true);
                }
              },
              child: const Text('Crear'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _paymentService.createPayment(
          monto: double.parse(montoController.text),
          metodoPago: selectedMetodo!,
          concepto: conceptoController.text,
          numeroTransaccion: numeroTransaccionController.text.isEmpty
              ? null
              : numeroTransaccionController.text,
          estado: selectedEstado ?? 'pendiente',
        );
        _loadAllPayments();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pago creado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error creando pago', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _updatePayment(PaymentModel payment) async {
    final montoController = TextEditingController(text: payment.monto.toStringAsFixed(2));
    final conceptoController = TextEditingController();
    String? selectedMetodo = payment.metodoPago;
    String? selectedEstado = payment.estado;

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Pago'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: montoController,
                  decoration: const InputDecoration(
                    labelText: 'Monto (BOB)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: conceptoController,
                  decoration: const InputDecoration(
                    labelText: 'Concepto',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Método de Pago',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedMetodo,
                  items: const [
                    DropdownMenuItem(value: 'transferencia', child: Text('Transferencia')),
                    DropdownMenuItem(value: 'tarjeta', child: Text('Tarjeta')),
                    DropdownMenuItem(value: 'efectivo', child: Text('Efectivo')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedMetodo = value;
                    });
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'Estado',
                    border: OutlineInputBorder(),
                  ),
                  value: selectedEstado,
                  items: const [
                    DropdownMenuItem(value: 'pendiente', child: Text('Pendiente')),
                    DropdownMenuItem(value: 'completado', child: Text('Completado')),
                  ],
                  onChanged: (value) {
                    setDialogState(() {
                      selectedEstado = value;
                    });
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      try {
        await _paymentService.updatePayment(
          id: payment.id,
          monto: double.tryParse(montoController.text),
          metodoPago: selectedMetodo,
          concepto: conceptoController.text.isEmpty
              ? null
              : conceptoController.text,
          estado: selectedEstado,
        );
        _loadAllPayments();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pago actualizado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error actualizando pago', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deletePayment(PaymentModel payment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar pago?'),
        content: Text(
            '¿Estás seguro de eliminar el pago de ${payment.monto.toStringAsFixed(2)} ${payment.moneda}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _paymentService.deletePayment(payment.id);
        _loadAllPayments();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pago eliminado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error eliminando pago', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildAllPaymentsTab() {
    // Calcular estadísticas
    final pagados = _allPayments.where((p) => p.estado.toLowerCase() == 'completado' || p.estado.toLowerCase() == 'pagado').toList();
    final pendientes = _allPayments.where((p) => p.estado.toLowerCase() == 'pendiente').toList();
    final totalPagado = pagados.fold(0.0, (sum, p) => sum + p.monto);
    final totalPendiente = pendientes.fold(0.0, (sum, p) => sum + p.monto);
    
    // Agrupar usuarios que deben
    final usuariosQueDeben = <String, double>{};
    for (final pago in pendientes) {
      usuariosQueDeben[pago.usuarioId] = (usuariosQueDeben[pago.usuarioId] ?? 0) + pago.monto;
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _createPayment,
                  icon: const Icon(Icons.add),
                  label: const Text('Crear Pago'),
                ),
              ),
            ],
          ),
        ),
        // Resumen de estadísticas
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Expanded(
                child: Card(
                  color: Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        const Text('Total Pagado', style: TextStyle(fontSize: 12)),
                        Text(
                          '${totalPagado.toStringAsFixed(0)} BOB',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green.shade700),
                        ),
                        Text('${pagados.length} pagos', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  color: Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        const Text('Total Pendiente', style: TextStyle(fontSize: 12)),
                        Text(
                          '${totalPendiente.toStringAsFixed(0)} BOB',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.orange.shade700),
                        ),
                        Text('${pendientes.length} pagos', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        const Text('Usuarios que Deben', style: TextStyle(fontSize: 12)),
                        Text(
                          '${usuariosQueDeben.length}',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red.shade700),
                        ),
                        Text('usuarios', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        // Lista de usuarios que deben
        if (usuariosQueDeben.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Card(
              color: Colors.red.shade50,
              child: ExpansionTile(
                title: const Text('Usuarios que Deben', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${usuariosQueDeben.length} usuarios con pagos pendientes'),
                children: usuariosQueDeben.entries.map((entry) {
                  final usuario = _users.firstWhere(
                    (u) => u.id == entry.key,
                    orElse: () => UserModel(
                      id: entry.key,
                      email: 'Usuario no encontrado',
                      nombre: '',
                      apellido: '',
                      activo: true,
                      emailVerificado: false,
                      roles: [],
                      createdAt: DateTime.now(),
                    ),
                  );
                  return ListTile(
                    title: Text(usuario.nombreCompleto),
                    subtitle: Text(usuario.email),
                    trailing: Text(
                      '${entry.value.toStringAsFixed(0)} BOB',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: _isLoadingAllPayments
              ? const Center(child: CircularProgressIndicator())
              : _errorAllPayments != null
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_errorAllPayments!),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: _loadAllPayments,
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    )
                  : _allPayments.isEmpty
                      ? const Center(child: Text('No hay pagos'))
                      : RefreshIndicator(
                          onRefresh: _loadAllPayments,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _allPayments.length,
                            itemBuilder: (context, index) {
                              final payment = _allPayments[index];
                              // Buscar el usuario asociado al pago
                              final usuario = _users.firstWhere(
                                (u) => u.id == payment.usuarioId,
                                orElse: () => UserModel(
                                  id: payment.usuarioId,
                                  email: 'Usuario no encontrado',
                                  nombre: '',
                                  apellido: '',
                                  activo: true,
                                  emailVerificado: false,
                                  roles: [],
                                  createdAt: DateTime.now(),
                                ),
                              );
                              
                              final isPaid = payment.estado.toLowerCase() == 'completado' || payment.estado.toLowerCase() == 'pagado';
                              final isPending = payment.estado.toLowerCase() == 'pendiente';

                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                color: isPaid ? Colors.green.shade50 : (isPending ? Colors.orange.shade50 : null),
                                child: ListTile(
                                  leading: Icon(
                                    isPaid ? Icons.check_circle : Icons.access_time,
                                    color: isPaid ? Colors.green : Colors.orange,
                                  ),
                                  title: Text(
                                    '${payment.monto.toStringAsFixed(2)} ${payment.moneda}',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Usuario: ${usuario.nombreCompleto} (${usuario.email})'),
                                      if (payment.concepto != null && payment.concepto!.isNotEmpty)
                                        Text('Concepto: ${payment.concepto}'),
                                      Text('Método: ${payment.metodoPago}'),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: isPaid ? Colors.green : Colors.orange,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              isPaid ? 'Pagado' : 'Pendiente',
                                              style: const TextStyle(color: Colors.white, fontSize: 12),
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (payment.fechaPago != null)
                                        Text(
                                            'Fecha pago: ${DateFormat('dd/MM/yyyy').format(payment.fechaPago!)}')
                                      else
                                        Text(
                                            'Creado: ${DateFormat('dd/MM/yyyy').format(payment.createdAt)}'),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _updatePayment(payment),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete),
                                        color: Colors.red,
                                        onPressed: () => _deletePayment(payment),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
        ),
      ],
    );
  }

  // ========== PAGOS Y ACCIONES ==========

  Future<void> _loadAllAcciones() async {
    setState(() {
      _isLoadingAllAcciones = true;
    });

    try {
      final result = await _paymentService.getAllAcciones(limit: 100);
      setState(() {
        _allAcciones = result['acciones'] as List<AccionesCampoModel>;
        _isLoadingAllAcciones = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando todas las acciones', e);
      setState(() {
        _allAcciones = [];
        _isLoadingAllAcciones = false;
      });
    }
  }

  Future<void> _loadAccionesValue() async {
    setState(() {
      _isLoadingAcciones = true;
    });

    try {
      final value = await _paymentService.getAccionesCampoEcuestreValue();
      setState(() {
        _accionesValue = value;
        _valorAccionController.text = value.valorAccion.toStringAsFixed(0);
        _isLoadingAcciones = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando valor de acciones', e);
      setState(() {
        _isLoadingAcciones = false;
      });
    }
  }

  Future<void> _updateAccionesValue() async {
    final nuevoValor = double.tryParse(_valorAccionController.text);
    if (nuevoValor == null || nuevoValor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingrese un valor válido mayor a 0'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Actualizar valor de acciones?'),
        content: Text('¿Estás seguro de actualizar el valor a ${nuevoValor.toStringAsFixed(0)} BOB?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Actualizar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _paymentService.updateAccionesValue(nuevoValor);
        await _loadAccionesValue();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Valor de acciones actualizado exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        AppLogger.e('Error actualizando valor de acciones', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _saveUserAcciones() async {
    if (_selectedUserForAcciones == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Seleccione un usuario'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final numeroAcciones = int.tryParse(_numeroAccionesController.text) ?? 0;
    final valorAccion = double.tryParse(_valorAccionController.text) ?? 0;

    if (numeroAcciones < 0 || valorAccion <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingrese valores válidos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Guardar acciones?'),
        content: Text(
          '¿Estás seguro de asignar $numeroAcciones acción(es) con valor de ${valorAccion.toStringAsFixed(0)} BOB cada una?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _paymentService.upsertUserAcciones(
          usuarioId: _selectedUserForAcciones!,
          numeroAcciones: numeroAcciones,
          valorAccion: valorAccion,
          fechaAdquisicion: _fechaAdquisicionController.text.isNotEmpty
              ? _fechaAdquisicionController.text
              : null,
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Acciones guardadas exitosamente'),
              backgroundColor: Colors.green,
            ),
          );
          // Limpiar campos
          _numeroAccionesController.clear();
          _fechaAdquisicionController.clear();
          setState(() {
            _selectedUserForAcciones = null;
          });
        }
      } catch (e) {
        AppLogger.e('Error guardando acciones del usuario', e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${e.toString()}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildPagosYAccionesTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sección: Valor de Acciones
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Valor de Acciones del Campo Ecuestre',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_isLoadingAcciones)
                    const Center(child: CircularProgressIndicator())
                  else ...[
                    TextField(
                      controller: _valorAccionController,
                      decoration: const InputDecoration(
                        labelText: 'Valor por Acción (BOB)',
                        border: OutlineInputBorder(),
                        prefixText: 'BOB ',
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _updateAccionesValue,
                        icon: const Icon(Icons.save),
                        label: const Text('Actualizar Valor'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    if (_accionesValue != null && _accionesValue!.fechaUltimaActualizacion != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Última actualización: ${DateFormat('dd/MM/yyyy HH:mm').format(_accionesValue!.fechaUltimaActualizacion!)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Sección: Lista de Todas las Acciones
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Todas las Acciones',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: _loadAllAcciones,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_isLoadingAllAcciones)
                    const Center(child: CircularProgressIndicator())
                  else if (_allAcciones.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Text('No hay acciones registradas'),
                      ),
                    )
                  else
                    SizedBox(
                      height: 300,
                      child: ListView.builder(
                        itemCount: _allAcciones.length,
                        itemBuilder: (context, index) {
                          final accion = _allAcciones[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(accion.usuarioNombreCompleto),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Email: ${accion.usuarioEmail ?? accion.usuarioId}'),
                                  Text('Acciones: ${accion.numeroAcciones}'),
                                  Text('Valor por acción: ${accion.valorAccion.toStringAsFixed(0)} BOB'),
                                  Text('Valor total: ${accion.valorTotal.toStringAsFixed(0)} BOB'),
                                  if (accion.fechaAdquisicion != null)
                                    Text(
                                      'Fecha adquisición: ${DateFormat('dd/MM/yyyy').format(accion.fechaAdquisicion!)}',
                                    ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () async {
                                  final confirmed = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('¿Eliminar acción?'),
                                      content: Text(
                                          '¿Estás seguro de eliminar las acciones de ${accion.usuarioNombreCompleto}?'),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, false),
                                          child: const Text('Cancelar'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                          child: const Text('Eliminar'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed == true) {
                                    try {
                                      await _paymentService.deleteAccion(accion.id);
                                      _loadAllAcciones();
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(
                                            content: Text('Acción eliminada exitosamente'),
                                            backgroundColor: Colors.green,
                                          ),
                                        );
                                      }
                                    } catch (e) {
                                      AppLogger.e('Error eliminando acción', e);
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('Error: ${e.toString()}'),
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  }
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          
          // Sección: Asignar Acciones a Usuario
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Asignar/Actualizar Acciones de Usuario',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Seleccionar Usuario',
                      border: OutlineInputBorder(),
                    ),
                    value: _selectedUserForAcciones,
                    items: _users.map((user) {
                      return DropdownMenuItem(
                        value: user.id,
                        child: Text(
                          '${user.nombreCompleto} (${user.email})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        _selectedUserForAcciones = value;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _numeroAccionesController,
                    decoration: const InputDecoration(
                      labelText: 'Número de Acciones',
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _fechaAdquisicionController,
                    decoration: const InputDecoration(
                      labelText: 'Fecha de Adquisición (YYYY-MM-DD)',
                      border: OutlineInputBorder(),
                      hintText: '2025-01-15',
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saveUserAcciones,
                      icon: const Icon(Icons.save),
                      label: const Text('Guardar Acciones'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
