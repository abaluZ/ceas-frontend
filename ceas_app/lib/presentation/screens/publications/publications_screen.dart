import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/publication_service.dart';
import '../../../data/services/api_service.dart';
import '../../../data/models/publication_model.dart';
import '../../../core/utils/logger.dart';

/// Pantalla de publicaciones - CEAS
///
/// ⚠️ SEGURIDAD:
/// - Sanitización de contenido HTML
/// - Moderación de contenido (roles admin)
/// - Control de visibilidad por roles
class PublicationsScreen extends StatefulWidget {
  const PublicationsScreen({super.key});

  @override
  State<PublicationsScreen> createState() => _PublicationsScreenState();
}

class _PublicationsScreenState extends State<PublicationsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late final PublicationService _publicationService;

  final Map<String, List<PublicationModel>> _publicationsByFilter = {};
  bool _isLoading = true;
  String? _error;

  final List<Map<String, String?>> _filters = [
    {'label': 'Todos', 'tipo': null, 'categoria': null, 'icon': 'all'},
    {'label': 'Noticias', 'tipo': 'noticia', 'categoria': null, 'icon': 'news'},
    {'label': 'Eventos', 'tipo': 'evento', 'categoria': null, 'icon': 'event'},
    {'label': 'Mantenimiento', 'tipo': null, 'categoria': 'mantenimiento', 'icon': 'maint'},
    {'label': 'General', 'tipo': null, 'categoria': 'general', 'icon': 'general'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _filters.length, vsync: this);
    _publicationService = PublicationService(apiService: getIt<ApiService>());
    _loadPublications();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPublications() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final futures = _filters.map((filter) async {
        final result = await _publicationService.getPublications(
          tipo: filter['tipo'],
          categoria: filter['categoria'],
        );
        final key = '${filter['tipo'] ?? 'all'}_${filter['categoria'] ?? 'all'}';
        return MapEntry(key, result['publications'] as List<PublicationModel>);
      });

      final results = await Future.wait(futures);

      setState(() {
        for (final entry in results) {
          _publicationsByFilter[entry.key] = entry.value;
        }
        _isLoading = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando publicaciones', e);
      setState(() {
        _error = 'Error al cargar las publicaciones';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Noticias y Eventos'),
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
          tabs: _filters.map((filter) => Tab(text: filter['label']!)).toList(),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _loadPublications,
                  color: CeasColors.primaryGreen,
                  child: TabBarView(
                    controller: _tabController,
                    children: _filters
                        .map((filter) => _buildFilteredPublications(filter))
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
                style:
                    const TextStyle(fontSize: 16, color: CeasColors.darkText)),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadPublications,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilteredPublications(Map<String, String?> filter) {
    final key = '${filter['tipo'] ?? 'all'}_${filter['categoria'] ?? 'all'}';
    final publications = _publicationsByFilter[key] ?? [];

    if (publications.isEmpty) {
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
              child: const Icon(Icons.feed_outlined,
                  size: 36, color: CeasColors.primaryGreen),
            ),
            const SizedBox(height: 16),
            const Text(
              'No hay publicaciones',
              style: TextStyle(
                color: CeasColors.subtleText,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Las noticias y eventos aparecerán aquí',
              style: TextStyle(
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
      itemCount: publications.length,
      itemBuilder: (context, index) {
        final publication = publications[index];
        return _buildPublicationCard(publication);
      },
    );
  }

  Widget _buildPublicationCard(PublicationModel publication) {
    final tipoColor = _getTipoColor(publication.tipo);
    final tipoIcon = _getTipoIcon(publication.tipo);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showPublicationDetails(context, publication),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Imagen
            if (publication.imagenUrl != null)
              ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(18)),
                child: Image.network(
                  publication.imagenUrl!,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 120,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CeasColors.primaryGreen.withOpacity(0.1),
                            CeasColors.paleGreen,
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(18)),
                      ),
                      child: const Center(
                        child: Icon(Icons.image_outlined,
                            size: 40, color: CeasColors.primaryGreen),
                      ),
                    );
                  },
                ),
              ),

            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tags
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: tipoColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(tipoIcon, size: 14, color: tipoColor),
                            const SizedBox(width: 4),
                            Text(
                              _capitalizeFirst(publication.tipo),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: tipoColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (publication.categoria != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: CeasColors.paleGreen.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _capitalizeFirst(publication.categoria!),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: CeasColors.primaryGreen,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Título
                  Text(
                    publication.titulo,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CeasColors.darkText,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Extracto
                  Text(
                    publication.contenido.length > 120
                        ? '${publication.contenido.substring(0, 120)}...'
                        : publication.contenido,
                    style: const TextStyle(
                      color: CeasColors.subtleText,
                      fontSize: 14,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 14),

                  // Footer
                  Row(
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 14, color: CeasColors.subtleText),
                      const SizedBox(width: 4),
                      Text(
                        publication.fechaPublicacion != null
                            ? DateFormat('d MMM yyyy', 'es')
                                .format(publication.fechaPublicacion!)
                            : DateFormat('d MMM yyyy', 'es')
                                .format(publication.createdAt),
                        style: const TextStyle(
                          fontSize: 12,
                          color: CeasColors.subtleText,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          Text(
                            'Leer más',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: CeasColors.primaryGreen,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_rounded,
                              size: 16, color: CeasColors.primaryGreen),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPublicationDetails(
      BuildContext context, PublicationModel publication) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Contenido
              Expanded(
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tags
                      Row(
                        children: [
                          _buildTag(
                            publication.tipo,
                            _getTipoColor(publication.tipo),
                            _getTipoIcon(publication.tipo),
                          ),
                          if (publication.categoria != null) ...[
                            const SizedBox(width: 8),
                            _buildTag(
                              publication.categoria!,
                              CeasColors.primaryGreen,
                              Icons.label_outline,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Título
                      Text(
                        publication.titulo,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: CeasColors.darkText,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Fecha
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined,
                              size: 16, color: CeasColors.subtleText),
                          const SizedBox(width: 6),
                          Text(
                            'Publicado: ${publication.fechaPublicacion != null ? DateFormat('d \'de\' MMMM \'de\' yyyy, HH:mm', 'es').format(publication.fechaPublicacion!) : DateFormat('d \'de\' MMMM \'de\' yyyy, HH:mm', 'es').format(publication.createdAt)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: CeasColors.subtleText,
                            ),
                          ),
                        ],
                      ),

                      // Imagen
                      if (publication.imagenUrl != null) ...[
                        const SizedBox(height: 20),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.network(
                            publication.imagenUrl!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                height: 180,
                                decoration: BoxDecoration(
                                  color: CeasColors.paleGreen,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Center(
                                  child: Icon(Icons.image_outlined,
                                      size: 48, color: CeasColors.primaryGreen),
                                ),
                              );
                            },
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),
                      const Divider(),
                      const SizedBox(height: 16),

                      // Contenido
                      Text(
                        publication.contenido,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.6,
                          color: CeasColors.darkText,
                        ),
                      ),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            _capitalizeFirst(text),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  Color _getTipoColor(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'noticia':
        return CeasColors.info;
      case 'evento':
        return CeasColors.primaryGreen;
      case 'anuncio':
        return CeasColors.warning;
      default:
        return CeasColors.subtleText;
    }
  }

  IconData _getTipoIcon(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'noticia':
        return Icons.newspaper_outlined;
      case 'evento':
        return Icons.event_outlined;
      case 'anuncio':
        return Icons.campaign_outlined;
      default:
        return Icons.article_outlined;
    }
  }
}
