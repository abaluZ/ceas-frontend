import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/di/injection_container.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/payment_service.dart';
import '../../../data/services/api_service.dart';
import '../../../data/models/payment_model.dart';
import '../../../core/utils/logger.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/dynamic_nav_bar.dart';
import '../../../core/constants/app_roles.dart';

/// Pantalla de pagos - CEAS
///
/// ⚠️ SEGURIDAD:
/// - RBAC: Solo roles financieros/admin ven todos los pagos
/// - Encriptación de datos financieros en tránsito
/// - Auditoría de consultas sensibles
class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  late final PaymentService _paymentService;

  List<PaymentModel> _allPayments = [];
  List<PaymentModel> _paidPayments = [];
  List<PaymentModel> _pendingPayments = [];
  ValorAccionesModel? _accionesValue;
  AccionesCampoModel? _userAcciones;

  double _totalPagado = 0;
  double _totalPendiente = 0;

  bool _isLoading = true;
  String? _error;
  int _selectedTab = 0; // 0: Todos, 1: Pagados, 2: Pendientes

  @override
  void initState() {
    super.initState();
    _paymentService = PaymentService(apiService: getIt<ApiService>());
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      Map<String, dynamic> historyData;
      ValorAccionesModel accionesValue;
      AccionesCampoModel? userAcciones;

      final authProvider = context.read<AuthProvider>();
      final isAdmin = authProvider.user?.hasAnyRole([
            AppRole.superAdministrador,
            AppRole.administradorFinanciero,
          ]) ??
          false;

      try {
        historyData = isAdmin
            ? await _paymentService.getAllPayments(limit: 200)
            : await _paymentService.getPaymentHistory();
      } catch (e) {
        AppLogger.e('Error en carga de pagos', e);
        historyData = {
          'payments': <PaymentModel>[],
          'pagination': {'page': 1, 'limit': 20, 'total': 0, 'totalPages': 0},
        };
      }

      try {
        accionesValue = await _paymentService.getAccionesCampoEcuestreValue();
      } catch (e) {
        AppLogger.e('Error en getAccionesCampoEcuestreValue', e);
        accionesValue =
            ValorAccionesModel(valorAccion: 0, fechaUltimaActualizacion: null);
      }

      userAcciones = await _paymentService.getUserAcciones();

      final allPayments =
          (historyData['payments'] as List<PaymentModel>?) ?? <PaymentModel>[];

      setState(() {
        _allPayments = allPayments;
        _paidPayments = allPayments
            .where((p) =>
                p.estado.toLowerCase() == 'completado' ||
                p.estado.toLowerCase() == 'pagado')
            .toList();
        _pendingPayments = allPayments
            .where((p) => p.estado.toLowerCase() == 'pendiente')
            .toList();

        _totalPagado = _paidPayments.fold(0.0, (sum, p) => sum + p.monto);
        _totalPendiente =
            _pendingPayments.fold(0.0, (sum, p) => sum + p.monto);

        _accionesValue = accionesValue;
        _userAcciones = userAcciones;
        _isLoading = false;
      });
    } catch (e) {
      AppLogger.e('Error cargando datos de pagos', e);
      setState(() {
        _error = 'Error al cargar los datos';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pagos y Acciones'),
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
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorState()
              : RefreshIndicator(
                  onRefresh: _loadData,
                  color: CeasColors.primaryGreen,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Subtítulo
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                          child: Text(
                            'Gestión de cuotas de mantenimiento y estado de acciones',
                            style: TextStyle(
                              fontSize: 14,
                              color: CeasColors.subtleText,
                            ),
                          ),
                        ),

                        // Resumen financiero
                        _buildSummaryCards(),

                        // Usuarios pendientes (admin)
                        if ((context.read<AuthProvider>().user?.hasAnyRole([
                                  AppRole.superAdministrador,
                                  AppRole.administradorFinanciero,
                                ]) ??
                                false))
                          _buildPendingUsersSummary(),

                        // Mi Acción
                        if (_userAcciones != null) _buildMiAccionCard(),

                        // Historial
                        _buildPaymentHistory(),
                      ],
                    ),
                  ),
                ),
      bottomNavigationBar: const DynamicNavBar(currentRoute: '/payments'),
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
              child:
                  const Icon(Icons.error_outline, size: 36, color: CeasColors.error),
            ),
            const SizedBox(height: 16),
            Text(
              _error!,
              style:
                  const TextStyle(fontSize: 16, color: CeasColors.darkText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildCompactSummary(
                  label: 'Pagado',
                  value: '${_totalPagado.toStringAsFixed(0)}',
                  currency: 'BOB',
                  icon: Icons.check_circle_outline,
                  color: CeasColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildCompactSummary(
                  label: 'Pendiente',
                  value: '${_totalPendiente.toStringAsFixed(0)}',
                  currency: 'BOB',
                  icon: Icons.schedule_outlined,
                  color: CeasColors.warning,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildValueAccionCard(),
        ],
      ),
    );
  }

  Widget _buildCompactSummary({
    required String label,
    required String value,
    required String currency,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.15)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const Spacer(),
              Text(
                currency,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color.withOpacity(0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: CeasColors.subtleText,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValueAccionCard() {
    final isFinanciero = context.read<AuthProvider>().user?.hasRole(
          AppRole.administradorFinanciero,
        ) ??
        false;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [CeasColors.darkGreen, CeasColors.primaryGreen],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: CeasColors.primaryGreen.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.trending_up_rounded,
                color: CeasColors.lightGold, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Valor de Acción',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _accionesValue != null
                      ? '${_accionesValue!.valorAccion.toStringAsFixed(0)} BOB'
                      : '0 BOB',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          if (isFinanciero)
            IconButton(
              icon: const Icon(Icons.edit_outlined,
                  color: Colors.white70, size: 22),
              onPressed: _showEditAccionValueDialog,
            )
          else
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white38, size: 18),
        ],
      ),
    );
  }

  Future<void> _showEditAccionValueDialog() async {
    final controller = TextEditingController(
      text: _accionesValue?.valorAccion.toStringAsFixed(0) ?? '0',
    );
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Actualizar Valor de Acción'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'Nuevo valor (BOB)',
              prefixIcon: Icon(Icons.attach_money_rounded),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) return 'Ingresa un valor';
              final n = double.tryParse(v);
              if (n == null || n <= 0) return 'Valor inválido';
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(ctx).pop(true);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final nuevoValor = double.parse(controller.text);
      try {
        final updated =
            await _paymentService.updateAccionesValue(nuevoValor);
        if (mounted) {
          setState(() => _accionesValue = updated);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Valor de acción actualizado'),
              backgroundColor: CeasColors.success,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Error al actualizar el valor'),
              backgroundColor: CeasColors.error,
            ),
          );
        }
      }
    }
  }

  Widget _buildPendingUsersSummary() {
    final pendingByUser = <String, double>{};

    for (final payment in _pendingPayments) {
      final key = payment.usuarioNombreCompleto;
      pendingByUser[key] = (pendingByUser[key] ?? 0) + payment.monto;
    }

    if (pendingByUser.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CeasColors.warning.withOpacity(0.2)),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(horizontal: 16),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: CeasColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.people_outline,
                  color: CeasColors.warning, size: 22),
            ),
            title: const Text(
              'Usuarios con pendientes',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            subtitle: Text(
              '${pendingByUser.length} miembros',
              style:
                  const TextStyle(fontSize: 12, color: CeasColors.subtleText),
            ),
            children: [
              const Divider(height: 1),
              ...pendingByUser.entries.map(
                (e) => ListTile(
                  dense: true,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: CeasColors.warning.withOpacity(0.1),
                    child: Text(
                      e.key.isNotEmpty ? e.key[0] : '?',
                      style: const TextStyle(
                        color: CeasColors.warning,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  title: Text(e.key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500)),
                  trailing: Text(
                    '${e.value.toStringAsFixed(0)} BOB',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CeasColors.warning,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiAccionCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CeasColors.gold.withOpacity(0.2)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: CeasColors.gold.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.card_membership_rounded,
                      color: CeasColors.gold, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Mi Acción',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: CeasColors.darkText,
                        ),
                      ),
                      Text(
                        'Información de propiedad',
                        style: TextStyle(
                          fontSize: 12,
                          color: CeasColors.subtleText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: CeasColors.success.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified,
                          size: 14, color: CeasColors.success),
                      SizedBox(width: 4),
                      Text(
                        'Activa',
                        style: TextStyle(
                          color: CeasColors.success,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _buildInfoRow(
                'Número de Acción',
                _userAcciones!.id.substring(0, 8).toUpperCase(),
                Icons.tag),
            if (_userAcciones!.fechaAdquisicion != null)
              _buildInfoRow(
                'Fecha de Adquisición',
                DateFormat('d \'de\' MMMM \'de\' yyyy', 'es')
                    .format(_userAcciones!.fechaAdquisicion!),
                Icons.calendar_today_outlined,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: CeasColors.subtleText),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: CeasColors.subtleText,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: CeasColors.darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentHistory() {
    final tabs = ['Todos', 'Pagados', 'Pendientes'];
    final List<PaymentModel> currentPayments;
    switch (_selectedTab) {
      case 1:
        currentPayments = _paidPayments;
        break;
      case 2:
        currentPayments = _pendingPayments;
        break;
      default:
        currentPayments = _allPayments;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: CeasColors.primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.history_rounded,
                    color: CeasColors.primaryGreen, size: 20),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Historial de Pagos',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Registro de transacciones',
                    style: TextStyle(
                      fontSize: 12,
                      color: CeasColors.subtleText,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // Tab selector (sin TabBarView para evitar overflow)
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 20),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: CeasColors.paleGreen.withOpacity(0.5),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: List.generate(tabs.length, (index) {
              final isSelected = _selectedTab == index;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedTab = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? CeasColors.primaryGreen
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      tabs[index],
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : CeasColors.primaryGreen,
                        fontWeight:
                            isSelected ? FontWeight.w600 : FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 12),

        // Lista de pagos (renderizada directamente en la columna principal)
        if (currentPayments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: Column(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: CeasColors.paleGreen.withOpacity(0.5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.receipt_long_outlined,
                        size: 32, color: CeasColors.primaryGreen),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No hay pagos registrados',
                    style: TextStyle(
                      color: CeasColors.subtleText,
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ...currentPayments.map((payment) => _buildPaymentCard(payment)),

        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildPaymentCard(PaymentModel payment) {
    final isPaid = payment.estado.toLowerCase() == 'completado' ||
        payment.estado.toLowerCase() == 'pagado';

    String title = _getPaymentTitle(payment);

    final authProvider = context.read<AuthProvider>();
    final isAdmin = authProvider.user?.hasAnyRole([
          AppRole.superAdministrador,
          AppRole.administradorFinanciero,
        ]) ??
        false;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isPaid
                ? CeasColors.success.withOpacity(0.1)
                : CeasColors.warning.withOpacity(0.15),
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Usuario (admin)
            if (isAdmin && payment.usuarioNombreCompleto.isNotEmpty) ...[
              Row(
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: CeasColors.primaryGreen.withOpacity(0.1),
                    child: Text(
                      payment.usuarioNombreCompleto[0],
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: CeasColors.primaryGreen,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      payment.usuarioNombreCompleto,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: CeasColors.primaryGreen,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],

            // Título y monto
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: CeasColors.darkText,
                    ),
                  ),
                ),
                Text(
                  '${payment.monto.toStringAsFixed(0)} ${payment.moneda}',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: isPaid ? CeasColors.success : CeasColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Fecha y estado
            Row(
              children: [
                Icon(Icons.calendar_today_outlined,
                    size: 14, color: CeasColors.subtleText),
                const SizedBox(width: 4),
                Text(
                  DateFormat('d \'de\' MMMM \'de\' yyyy', 'es').format(
                    payment.fechaPago ?? payment.createdAt,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    color: CeasColors.subtleText,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isPaid
                        ? CeasColors.success.withOpacity(0.1)
                        : CeasColors.warning.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPaid
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        size: 14,
                        color: isPaid ? CeasColors.success : CeasColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isPaid ? 'Pagado' : 'Pendiente',
                        style: TextStyle(
                          color:
                              isPaid ? CeasColors.success : CeasColors.warning,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),
            Text(
              'Método: ${_getPaymentMethodName(payment.metodoPago)}',
              style: const TextStyle(
                fontSize: 12,
                color: CeasColors.subtleText,
              ),
            ),

          ],
        ),
      ),
    );
  }

  String _getPaymentTitle(PaymentModel payment) {
    if (payment.monto == 350) {
      final month = DateFormat('MMMM', 'es').format(
        payment.fechaPago ?? payment.createdAt,
      );
      return 'Cuota Mantenimiento - ${_capitalizeFirst(month)} ${DateFormat('yyyy').format(payment.fechaPago ?? payment.createdAt)}';
    }
    return 'Pago - ${DateFormat('MMMM yyyy', 'es').format(payment.fechaPago ?? payment.createdAt)}';
  }

  String _capitalizeFirst(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String _getPaymentMethodName(String metodo) {
    switch (metodo.toLowerCase()) {
      case 'tarjeta':
        return 'Tarjeta';
      case 'transferencia':
        return 'Transferencia Bancaria';
      case 'efectivo':
        return 'Efectivo';
      default:
        return metodo;
    }
  }
}
