import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/service_service.dart';
import '../../../data/services/api_service.dart';
import '../../../data/models/service_model.dart';
import '../../../core/utils/logger.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/dynamic_nav_bar.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final ServiceService _serviceService;

  final Map<String, List<ServiceModel>> _servicesByCategory = {};
  bool _isLoading = true;
  String? _error;
  List<String> _managedCategories = [];

  final List<String> _categories = [
    'hotel', 'salon', 'restaurante', 'tenis', 'gimnasio',
  ];
  final Map<String, String> _categoryNames = {
    'hotel': 'Hotel', 'salon': 'Salón', 'restaurante': 'Restaurante',
    'tenis': 'Tenis', 'gimnasio': 'Gimnasio',
  };
  final Map<String, IconData> _categoryIcons = {
    'hotel': Icons.hotel_outlined, 'salon': Icons.celebration_outlined,
    'restaurante': Icons.restaurant_outlined, 'tenis': Icons.sports_tennis_outlined,
    'gimnasio': Icons.fitness_center_outlined,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    _tabController.addListener(() { if (mounted) setState(() {}); });
    _serviceService = ServiceService(apiService: getIt<ApiService>());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_managedCategories.isEmpty) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        _managedCategories = _getManagedCategories(user);
        _loadServices();
      }
    }
  }

  List<String> _getManagedCategories(dynamic user) {
    if (user.hasRole(AppRole.administradorDeportivo)) return ['tenis', 'gimnasio'];
    if (user.hasRole(AppRole.administradorHotelSalones)) return ['hotel', 'salon'];
    if (user.hasRole(AppRole.administradorComedores)) return ['restaurante'];
    return [];
  }

  bool get _canManageCurrentTab =>
      _managedCategories.contains(_categories[_tabController.index]);

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final futures = _categories.map((cat) async {
        final services = await _serviceService.getServicesByCategory(cat);
        return MapEntry(cat, services);
      });
      final results = await Future.wait(futures);
      if (mounted) {
        setState(() {
          for (final e in results) _servicesByCategory[e.key] = e.value;
          _isLoading = false;
        });
      }
    } catch (e) {
      AppLogger.e('Error cargando servicios', e);
      if (mounted) setState(() { _error = 'Error al cargar los servicios'; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicios del Club'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _categories.map((cat) => Tab(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(_categoryIcons[cat]!, size: 18),
              const SizedBox(width: 6),
              Text(_categoryNames[cat]!),
              if (_managedCategories.contains(cat)) ...[
                const SizedBox(width: 4),
                const Icon(Icons.edit_outlined, size: 12),
              ],
            ]),
          )).toList(),
        ),
      ),
      floatingActionButton: _managedCategories.isNotEmpty && _canManageCurrentTab
          ? FloatingActionButton(
              onPressed: () => _showServiceDialog(context, null),
              backgroundColor: CeasColors.primaryGreen,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      bottomNavigationBar: const DynamicNavBar(currentRoute: '/services'),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _loadServices,
                  color: CeasColors.primaryGreen,
                  child: TabBarView(
                    controller: _tabController,
                    children: _categories
                        .map((cat) => _buildCategoryServices(cat))
                        .toList(),
                  ),
                ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(color: CeasColors.error.withOpacity(0.1), shape: BoxShape.circle),
              child: const Icon(Icons.error_outline, size: 36, color: CeasColors.error),
            ),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(fontSize: 16, color: CeasColors.darkText)),
            const SizedBox(height: 20),
            OutlinedButton.icon(onPressed: _loadServices, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryServices(String category) {
    final services = _servicesByCategory[category] ?? [];
    final canManage = _managedCategories.contains(category);
    final icon = _categoryIcons[category]!;

    if (services.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: CeasColors.paleGreen.withOpacity(0.5), shape: BoxShape.circle),
            child: Icon(icon, size: 36, color: CeasColors.primaryGreen),
          ),
          const SizedBox(height: 16),
          const Text('No hay servicios disponibles',
              style: TextStyle(color: CeasColors.subtleText, fontSize: 15, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text('Los servicios de ${_categoryNames[category]} aparecerán aquí',
              style: const TextStyle(color: CeasColors.subtleText, fontSize: 13)),
          if (canManage) ...[
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showServiceDialog(context, null),
              icon: const Icon(Icons.add),
              label: const Text('Agregar servicio'),
            ),
          ],
        ]),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: services.length,
      itemBuilder: (_, i) => _buildServiceCard(services[i], icon, canManage),
    );
  }

  Widget _buildServiceCard(ServiceModel service, IconData categoryIcon, bool canManage) {
    final isAvailable = service.activo;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAvailable ? CeasColors.primaryGreen.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
        ),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: isAvailable ? CeasColors.primaryGreen.withOpacity(0.1) : Colors.grey.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(categoryIcon, color: isAvailable ? CeasColors.primaryGreen : Colors.grey, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(service.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700,
                        color: isAvailable ? CeasColors.darkText : Colors.grey)),
                if (service.descripcion != null && service.descripcion!.isNotEmpty)
                  Text(service.descripcion!,
                      style: const TextStyle(fontSize: 13, color: CeasColors.subtleText),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
              ]),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: isAvailable ? CeasColors.success.withOpacity(0.1) : CeasColors.error.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                isAvailable ? 'Disponible' : 'No disponible',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600,
                    color: isAvailable ? CeasColors.success : CeasColors.error),
              ),
            ),
          ]),
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: Row(children: [
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(color: CeasColors.gold.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                  child: const Icon(Icons.attach_money_rounded, size: 16, color: CeasColors.gold),
                ),
                const SizedBox(width: 8),
                Text('${service.precio.toStringAsFixed(0)} ${service.moneda}',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: CeasColors.darkGreen)),
              ]),
            ),
            if (service.duracionMinutos != null)
              Row(children: [
                Icon(Icons.schedule_outlined, size: 16, color: CeasColors.subtleText),
                const SizedBox(width: 4),
                Text('${service.duracionMinutos} min',
                    style: const TextStyle(fontSize: 13, color: CeasColors.subtleText)),
              ]),
            if (service.capacidadMaxima != null) ...[
              const SizedBox(width: 16),
              Row(children: [
                Icon(Icons.people_outline, size: 16, color: CeasColors.subtleText),
                const SizedBox(width: 4),
                Text('${service.capacidadMaxima}',
                    style: const TextStyle(fontSize: 13, color: CeasColors.subtleText)),
              ]),
            ],
          ]),
          if (canManage) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              TextButton.icon(
                onPressed: () => _showServiceDialog(context, service),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Editar', style: TextStyle(fontSize: 13)),
                style: TextButton.styleFrom(foregroundColor: CeasColors.primaryGreen),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _confirmDelete(context, service),
                icon: const Icon(Icons.delete_outline, size: 16),
                label: const Text('Eliminar', style: TextStyle(fontSize: 13)),
                style: TextButton.styleFrom(foregroundColor: CeasColors.error),
              ),
            ]),
          ],
        ]),
      ),
    );
  }

  Future<void> _showServiceDialog(BuildContext context, ServiceModel? service) async {
    final isEdit = service != null;
    final nameCtrl = TextEditingController(text: service?.nombre ?? '');
    final descCtrl = TextEditingController(text: service?.descripcion ?? '');
    final precioCtrl = TextEditingController(text: service?.precio.toStringAsFixed(0) ?? '');
    final durCtrl = TextEditingController(text: service?.duracionMinutos?.toString() ?? '');
    final capCtrl = TextEditingController(text: service?.capacidadMaxima?.toString() ?? '');
    bool activo = service?.activo ?? true;
    final formKey = GlobalKey<FormState>();
    final currentCategory = _categories[_tabController.index];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar Servicio' : 'Nuevo Servicio'),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    decoration: const InputDecoration(labelText: 'Descripción'),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: precioCtrl,
                    decoration: const InputDecoration(labelText: 'Precio (BOB) *', prefixIcon: Icon(Icons.attach_money_rounded)),
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Requerido';
                      if (double.tryParse(v) == null) return 'Número inválido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                      child: TextFormField(
                        controller: durCtrl,
                        decoration: const InputDecoration(labelText: 'Duración (min)'),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v != null && v.isNotEmpty && int.tryParse(v) == null) return 'Inválido';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: capCtrl,
                        decoration: const InputDecoration(labelText: 'Capacidad'),
                        keyboardType: TextInputType.number,
                        validator: (v) {
                          if (v != null && v.isNotEmpty && int.tryParse(v) == null) return 'Inválido';
                          return null;
                        },
                      ),
                    ),
                  ]),
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: activo,
                    onChanged: (v) => setDialogState(() => activo = v),
                    title: const Text('Disponible', style: TextStyle(fontSize: 14)),
                    activeColor: CeasColors.primaryGreen,
                    contentPadding: EdgeInsets.zero,
                  ),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(ctx).pop();
                try {
                  if (isEdit) {
                    final updated = await _serviceService.updateService(
                      id: service.id,
                      nombre: nameCtrl.text.trim(),
                      descripcion: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                      precio: double.parse(precioCtrl.text),
                      duracionMinutos: durCtrl.text.isEmpty ? null : int.parse(durCtrl.text),
                      capacidadMaxima: capCtrl.text.isEmpty ? null : int.parse(capCtrl.text),
                      activo: activo,
                    );
                    if (mounted) {
                      setState(() {
                        final list = _servicesByCategory[currentCategory]!;
                        final idx = list.indexWhere((s) => s.id == updated.id);
                        if (idx != -1) list[idx] = updated;
                      });
                      _showSnack('Servicio actualizado', CeasColors.success);
                    }
                  } else {
                    final created = await _serviceService.createService(
                      nombre: nameCtrl.text.trim(),
                      descripcion: descCtrl.text.trim().isEmpty ? null : descCtrl.text.trim(),
                      categoria: currentCategory,
                      precio: double.parse(precioCtrl.text),
                      duracionMinutos: durCtrl.text.isEmpty ? null : int.parse(durCtrl.text),
                      capacidadMaxima: capCtrl.text.isEmpty ? null : int.parse(capCtrl.text),
                      activo: activo,
                    );
                    if (mounted) {
                      setState(() => _servicesByCategory[currentCategory]!.add(created));
                      _showSnack('Servicio creado', CeasColors.success);
                    }
                  }
                } catch (e) {
                  if (mounted) _showSnack('Error al guardar el servicio', CeasColors.error);
                }
              },
              child: Text(isEdit ? 'Guardar' : 'Crear'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, ServiceModel service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar servicio'),
        content: Text('¿Deseas eliminar "${service.nombre}"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: CeasColors.error),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      try {
        await _serviceService.deleteService(service.id);
        setState(() {
          _servicesByCategory[service.categoria]?.removeWhere((s) => s.id == service.id);
        });
        _showSnack('Servicio eliminado', CeasColors.success);
      } catch (e) {
        _showSnack('Error al eliminar el servicio', CeasColors.error);
      }
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }
}
