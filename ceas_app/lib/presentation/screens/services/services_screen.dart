import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/service_service.dart';
import '../../../data/services/api_service.dart';
import '../../../data/models/service_model.dart';
import '../../../core/utils/logger.dart';

/// Pantalla de servicios del club - CEAS
///
/// ⚠️ SEGURIDAD:
/// - Permisos diferenciados por tipo de servicio
/// - Validación de disponibilidad en backend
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

  final List<String> _categories = [
    'hotel',
    'salon',
    'restaurante',
    'tenis',
    'gimnasio',
  ];

  final Map<String, String> _categoryNames = {
    'hotel': 'Hotel',
    'salon': 'Salón',
    'restaurante': 'Restaurante',
    'tenis': 'Tenis',
    'gimnasio': 'Gimnasio',
  };

  final Map<String, IconData> _categoryIcons = {
    'hotel': Icons.hotel_outlined,
    'salon': Icons.celebration_outlined,
    'restaurante': Icons.restaurant_outlined,
    'tenis': Icons.sports_tennis_outlined,
    'gimnasio': Icons.fitness_center_outlined,
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    _serviceService = ServiceService(apiService: getIt<ApiService>());
    _loadServices();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final futures = _categories.map((category) async {
        final services = await _serviceService.getServicesByCategory(category);
        return MapEntry(category, services);
      });

      final results = await Future.wait(futures);

      setState(() {
        for (final entry in results) {
          _servicesByCategory[entry.key] = entry.value;
        }
        _isLoading = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando servicios', e);
      setState(() {
        _error = 'Error al cargar los servicios';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servicios del Club'),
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
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _categories.map((cat) {
            return Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(_categoryIcons[cat] ?? Icons.star_outline, size: 18),
                  const SizedBox(width: 6),
                  Text(_categoryNames[cat] ?? cat),
                ],
              ),
            );
          }).toList(),
        ),
      ),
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
                        .map((category) => _buildCategoryServices(category))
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
            Text(_error!,
                style: const TextStyle(
                    fontSize: 16, color: CeasColors.darkText)),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadServices,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryServices(String category) {
    final services = _servicesByCategory[category] ?? [];
    final categoryIcon = _categoryIcons[category] ?? Icons.star_outline;

    if (services.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: CeasColors.paleGreen.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child:
                  Icon(categoryIcon, size: 36, color: CeasColors.primaryGreen),
            ),
            const SizedBox(height: 16),
            const Text(
              'No hay servicios disponibles',
              style: TextStyle(
                color: CeasColors.subtleText,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Los servicios de ${_categoryNames[category]} aparecerán aquí',
              style: const TextStyle(
                color: CeasColors.subtleText,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: services.length,
      itemBuilder: (context, index) {
        final service = services[index];
        return _buildServiceCard(service, categoryIcon);
      },
    );
  }

  Widget _buildServiceCard(ServiceModel service, IconData categoryIcon) {
    final isAvailable = service.activo;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isAvailable
              ? CeasColors.primaryGreen.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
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
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabecera
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? CeasColors.primaryGreen.withOpacity(0.1)
                        : Colors.grey.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    categoryIcon,
                    color: isAvailable ? CeasColors.primaryGreen : Colors.grey,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        service.nombre,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: isAvailable
                              ? CeasColors.darkText
                              : Colors.grey,
                        ),
                      ),
                      if (service.descripcion != null &&
                          service.descripcion!.isNotEmpty)
                        Text(
                          service.descripcion!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: CeasColors.subtleText,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: isAvailable
                        ? CeasColors.success.withOpacity(0.1)
                        : CeasColors.error.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAvailable ? 'Disponible' : 'No disponible',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color:
                          isAvailable ? CeasColors.success : CeasColors.error,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),

            // Detalles
            Row(
              children: [
                // Precio
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: CeasColors.gold.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.attach_money_rounded,
                            size: 16, color: CeasColors.gold),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${service.precio.toStringAsFixed(0)} ${service.moneda}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: CeasColors.darkGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                // Duración
                if (service.duracionMinutos != null)
                  Row(
                    children: [
                      Icon(Icons.schedule_outlined,
                          size: 16, color: CeasColors.subtleText),
                      const SizedBox(width: 4),
                      Text(
                        '${service.duracionMinutos} min',
                        style: const TextStyle(
                          fontSize: 13,
                          color: CeasColors.subtleText,
                        ),
                      ),
                    ],
                  ),
                // Capacidad
                if (service.capacidadMaxima != null) ...[
                  const SizedBox(width: 16),
                  Row(
                    children: [
                      Icon(Icons.people_outline,
                          size: 16, color: CeasColors.subtleText),
                      const SizedBox(width: 4),
                      Text(
                        '${service.capacidadMaxima}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: CeasColors.subtleText,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
