import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_roles.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/publication_service.dart';
import '../../../data/services/api_service.dart';
import '../../../data/models/publication_model.dart';
import '../../../core/utils/logger.dart';
import '../../providers/auth_provider.dart';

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
  String? _managedCategory; // categoria que puede gestionar este admin

  final List<Map<String, String?>> _filters = [
    {'label': 'Todos', 'tipo': null, 'categoria': null},
    {'label': 'Noticias', 'tipo': 'noticia', 'categoria': null},
    {'label': 'Eventos', 'tipo': 'evento', 'categoria': null},
    {'label': 'Mantenimiento', 'tipo': null, 'categoria': 'mantenimiento'},
    {'label': 'General', 'tipo': null, 'categoria': 'general'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _filters.length, vsync: this);
    _publicationService = PublicationService(apiService: getIt<ApiService>());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_managedCategory == null && !_isLoading == false) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        _managedCategory = _getManagedCategory(user);
        _loadPublications();
      }
    }
  }

  String? _getManagedCategory(dynamic user) {
    if (user.hasRole(AppRole.administradorDeportivo)) return 'deportivo';
    if (user.hasRole(AppRole.administradorHotelSalones)) return 'hotel';
    if (user.hasRole(AppRole.administradorComedores)) return 'comedor';
    return null;
  }

  bool get _canManage => _managedCategory != null;

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadPublications() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final futures = _filters.map((filter) async {
        final result = await _publicationService.getPublications(
          tipo: filter['tipo'],
          categoria: filter['categoria'],
          limit: 50,
        );
        final key = '${filter['tipo'] ?? 'all'}_${filter['categoria'] ?? 'all'}';
        return MapEntry(key, result['publications'] as List<PublicationModel>);
      });
      final results = await Future.wait(futures);
      if (mounted) {
        setState(() {
          for (final e in results) _publicationsByFilter[e.key] = e.value;
          _isLoading = false;
        });
      }
    } catch (e) {
      AppLogger.e('Error cargando publicaciones', e);
      if (mounted) setState(() { _error = 'Error al cargar las publicaciones'; _isLoading = false; });
    }
  }

  /// Recarga solo el tab actual tras crear/editar/eliminar
  Future<void> _reloadCurrentTab() async {
    final filter = _filters[_tabController.index];
    final key = '${filter['tipo'] ?? 'all'}_${filter['categoria'] ?? 'all'}';
    try {
      final result = await _publicationService.getPublications(
        tipo: filter['tipo'],
        categoria: filter['categoria'],
        limit: 50,
      );
      if (mounted) {
        setState(() {
          _publicationsByFilter[key] = result['publications'] as List<PublicationModel>;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Noticias y Eventos'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.canPop() ? context.pop() : context.go('/dashboard'),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: _filters.map((f) => Tab(text: f['label']!)).toList(),
        ),
      ),
      floatingActionButton: _canManage
          ? FloatingActionButton(
              onPressed: () => _showPublicationDialog(context, null),
              backgroundColor: CeasColors.primaryGreen,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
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
                        .map((f) => _buildFilteredPublications(f))
                        .toList(),
                  ),
                ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: CeasColors.error.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.error_outline, size: 36, color: CeasColors.error),
          ),
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(fontSize: 16, color: CeasColors.darkText)),
          const SizedBox(height: 20),
          OutlinedButton.icon(onPressed: _loadPublications, icon: const Icon(Icons.refresh), label: const Text('Reintentar')),
        ]),
      ),
    );
  }

  Widget _buildFilteredPublications(Map<String, String?> filter) {
    final key = '${filter['tipo'] ?? 'all'}_${filter['categoria'] ?? 'all'}';
    final publications = _publicationsByFilter[key] ?? [];

    if (publications.isEmpty) {
      return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: CeasColors.paleGreen.withOpacity(0.5), shape: BoxShape.circle),
            child: const Icon(Icons.feed_outlined, size: 36, color: CeasColors.primaryGreen),
          ),
          const SizedBox(height: 16),
          const Text('No hay publicaciones',
              style: TextStyle(color: CeasColors.subtleText, fontSize: 15, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          const Text('Las noticias y eventos aparecerán aquí',
              style: TextStyle(color: CeasColors.subtleText, fontSize: 13)),
          if (_canManage) ...[
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showPublicationDialog(context, null),
              icon: const Icon(Icons.add),
              label: const Text('Nueva publicación'),
            ),
          ],
        ]),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: publications.length,
      itemBuilder: (_, i) => _buildPublicationCard(publications[i]),
    );
  }

  Widget _buildPublicationCard(PublicationModel publication) {
    final tipoColor = _getTipoColor(publication.tipo);
    final tipoIcon = _getTipoIcon(publication.tipo);
    final isMine = _canManage && publication.categoria == _managedCategory;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Imagen
        if (publication.imagenUrl != null)
          InkWell(
            onTap: () => _showPublicationDetails(context, publication),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
              child: Image.network(
                publication.imagenUrl!,
                height: 180, width: double.infinity, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 120,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      CeasColors.primaryGreen.withOpacity(0.1), CeasColors.paleGreen,
                    ]),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  ),
                  child: const Center(child: Icon(Icons.image_outlined, size: 40, color: CeasColors.primaryGreen)),
                ),
              ),
            ),
          ),

        InkWell(
          onTap: () => _showPublicationDetails(context, publication),
          borderRadius: publication.imagenUrl == null
              ? BorderRadius.circular(18)
              : const BorderRadius.vertical(bottom: Radius.circular(18)),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Tags
              Row(children: [
                _buildTag(_capitalizeFirst(publication.tipo), tipoColor, tipoIcon),
                if (publication.categoria != null) ...[
                  const SizedBox(width: 8),
                  _buildTag(_capitalizeFirst(publication.categoria!), CeasColors.primaryGreen, Icons.label_outline),
                ],
              ]),
              const SizedBox(height: 12),
              Text(publication.titulo,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: CeasColors.darkText, height: 1.3)),
              const SizedBox(height: 8),
              Text(
                publication.contenido.length > 120
                    ? '${publication.contenido.substring(0, 120)}...'
                    : publication.contenido,
                style: const TextStyle(color: CeasColors.subtleText, fontSize: 14, height: 1.4),
                maxLines: 3, overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              Row(children: [
                Icon(Icons.calendar_today_outlined, size: 14, color: CeasColors.subtleText),
                const SizedBox(width: 4),
                Text(
                  publication.fechaPublicacion != null
                      ? DateFormat('d MMM yyyy', 'es').format(publication.fechaPublicacion!)
                      : DateFormat('d MMM yyyy', 'es').format(publication.createdAt),
                  style: const TextStyle(fontSize: 12, color: CeasColors.subtleText),
                ),
                const Spacer(),
                Text('Leer más', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: CeasColors.primaryGreen)),
                const SizedBox(width: 4),
                const Icon(Icons.arrow_forward_rounded, size: 16, color: CeasColors.primaryGreen),
              ]),

              // Acciones CRUD
              if (isMine) ...[
                const SizedBox(height: 10),
                const Divider(height: 1),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton.icon(
                    onPressed: () => _showPublicationDialog(context, publication),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Editar', style: TextStyle(fontSize: 13)),
                    style: TextButton.styleFrom(foregroundColor: CeasColors.primaryGreen),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _confirmDelete(context, publication),
                    icon: const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Eliminar', style: TextStyle(fontSize: 13)),
                    style: TextButton.styleFrom(foregroundColor: CeasColors.error),
                  ),
                ]),
              ],
            ]),
          ),
        ),
      ]),
    );
  }

  Future<void> _showPublicationDialog(BuildContext context, PublicationModel? publication) async {
    final isEdit = publication != null;
    final tituloCtrl = TextEditingController(text: publication?.titulo ?? '');
    final contenidoCtrl = TextEditingController(text: publication?.contenido ?? '');
    final imagenCtrl = TextEditingController(text: publication?.imagenUrl ?? '');
    String tipo = publication?.tipo ?? 'noticia';
    String estado = publication?.estado ?? 'publicada';
    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Editar Publicación' : 'Nueva Publicación'),
          content: SizedBox(
            width: double.maxFinite,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(
                    controller: tituloCtrl,
                    decoration: const InputDecoration(labelText: 'Título *'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: contenidoCtrl,
                    decoration: const InputDecoration(labelText: 'Contenido *', alignLabelWithHint: true),
                    maxLines: 5,
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Requerido' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: tipo,
                    decoration: const InputDecoration(labelText: 'Tipo'),
                    items: const [
                      DropdownMenuItem(value: 'noticia', child: Text('Noticia')),
                      DropdownMenuItem(value: 'evento', child: Text('Evento')),
                      DropdownMenuItem(value: 'anuncio', child: Text('Anuncio')),
                    ],
                    onChanged: (v) => setDialogState(() => tipo = v!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: estado,
                    decoration: const InputDecoration(labelText: 'Estado'),
                    items: const [
                      DropdownMenuItem(value: 'publicada', child: Text('Publicada')),
                      DropdownMenuItem(value: 'borrador', child: Text('Borrador')),
                    ],
                    onChanged: (v) => setDialogState(() => estado = v!),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: imagenCtrl,
                    decoration: const InputDecoration(labelText: 'URL de imagen (opcional)', prefixIcon: Icon(Icons.image_outlined)),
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
                    await _publicationService.updatePublication(
                      id: publication.id,
                      titulo: tituloCtrl.text.trim(),
                      contenido: contenidoCtrl.text.trim(),
                      tipo: tipo,
                      estado: estado,
                      imagenUrl: imagenCtrl.text.trim().isEmpty ? null : imagenCtrl.text.trim(),
                    );
                    _showSnack('Publicación actualizada', CeasColors.success);
                  } else {
                    await _publicationService.createPublication(
                      titulo: tituloCtrl.text.trim(),
                      contenido: contenidoCtrl.text.trim(),
                      tipo: tipo,
                      categoria: _managedCategory,
                      estado: estado,
                      imagenUrl: imagenCtrl.text.trim().isEmpty ? null : imagenCtrl.text.trim(),
                      visibilidad: 'publica',
                    );
                    _showSnack('Publicación creada', CeasColors.success);
                  }
                  await _reloadCurrentTab();
                } catch (e) {
                  if (mounted) _showSnack('Error al guardar la publicación', CeasColors.error);
                }
              },
              child: Text(isEdit ? 'Guardar' : 'Publicar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, PublicationModel publication) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar publicación'),
        content: Text('¿Deseas eliminar "${publication.titulo}"?'),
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
        await _publicationService.deletePublication(publication.id);
        _showSnack('Publicación eliminada', CeasColors.success);
        await _reloadCurrentTab();
      } catch (e) {
        _showSnack('Error al eliminar la publicación', CeasColors.error);
      }
    }
  }

  void _showPublicationDetails(BuildContext context, PublicationModel publication) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.9, minChildSize: 0.5, maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(children: [
            Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
            ),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    _buildTag(_capitalizeFirst(publication.tipo), _getTipoColor(publication.tipo), _getTipoIcon(publication.tipo)),
                    if (publication.categoria != null) ...[
                      const SizedBox(width: 8),
                      _buildTag(_capitalizeFirst(publication.categoria!), CeasColors.primaryGreen, Icons.label_outline),
                    ],
                  ]),
                  const SizedBox(height: 20),
                  Text(publication.titulo,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: CeasColors.darkText, height: 1.2)),
                  const SizedBox(height: 12),
                  Row(children: [
                    const Icon(Icons.calendar_today_outlined, size: 16, color: CeasColors.subtleText),
                    const SizedBox(width: 6),
                    Text(
                      'Publicado: ${publication.fechaPublicacion != null ? DateFormat("d 'de' MMMM 'de' yyyy, HH:mm", 'es').format(publication.fechaPublicacion!) : DateFormat("d 'de' MMMM 'de' yyyy, HH:mm", 'es').format(publication.createdAt)}',
                      style: const TextStyle(fontSize: 13, color: CeasColors.subtleText),
                    ),
                  ]),
                  if (publication.imagenUrl != null) ...[
                    const SizedBox(height: 20),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        publication.imagenUrl!,
                        width: double.infinity, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 180,
                          decoration: BoxDecoration(color: CeasColors.paleGreen, borderRadius: BorderRadius.circular(16)),
                          child: const Center(child: Icon(Icons.image_outlined, size: 48, color: CeasColors.primaryGreen)),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Divider(),
                  const SizedBox(height: 16),
                  Text(publication.contenido,
                      style: const TextStyle(fontSize: 16, height: 1.6, color: CeasColors.darkText)),
                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildTag(String text, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  Color _getTipoColor(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'noticia': return CeasColors.info;
      case 'evento': return CeasColors.primaryGreen;
      case 'anuncio': return CeasColors.warning;
      default: return CeasColors.subtleText;
    }
  }

  IconData _getTipoIcon(String tipo) {
    switch (tipo.toLowerCase()) {
      case 'noticia': return Icons.newspaper_outlined;
      case 'evento': return Icons.event_outlined;
      case 'anuncio': return Icons.campaign_outlined;
      default: return Icons.article_outlined;
    }
  }

  void _showSnack(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }
}
