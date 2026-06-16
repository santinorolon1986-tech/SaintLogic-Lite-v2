import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/logistics_service.dart';
import '../utils/theme.dart';
import 'sales_screen.dart';

class SalesDashboardScreen extends StatefulWidget {
  const SalesDashboardScreen({super.key});

  @override
  State<SalesDashboardScreen> createState() => _SalesDashboardScreenState();
}

class _SalesDashboardScreenState extends State<SalesDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedChannelFilter = 'Todos';
  String _selectedStatusFilter = 'Todos';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = context.watch<LogisticsService>();
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    // Lógica de filtrado de transacciones
    List<SaleTransaction> getFilteredTransactions(int tabIndex) {
      List<SaleTransaction> list = service.transactions;

      // Filtrado por Tabs
      if (tabIndex == 1) {
        // Hoy
        final today = DateTime.now();
        list = list.where((t) => t.date.year == today.year && t.date.month == today.month && t.date.day == today.day).toList();
      } else if (tabIndex == 2) {
        // Pendientes
        list = list.where((t) => t.status == 'Pendiente' || t.status == 'Procesando').toList();
      } else if (tabIndex == 3) {
        // MercadoLibre
        list = list.where((t) => t.channel == 'MercadoLibre').toList();
      }

      // Filtrado por buscador
      if (_searchQuery.isNotEmpty) {
        list = list.where((t) =>
          t.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.customerName.toLowerCase().contains(_searchQuery.toLowerCase())
        ).toList();
      }

      // Filtros desplegables
      if (_selectedChannelFilter != 'Todos') {
        list = list.where((t) => t.channel == _selectedChannelFilter).toList();
      }
      if (_selectedStatusFilter != 'Todos') {
        list = list.where((t) => t.status == _selectedStatusFilter).toList();
      }

      return list;
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: EdgeInsets.all(isDesktop ? 32 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Cabecera superior
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ventas', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        const Text('Gestiona y factura todas las transacciones de tu negocio.',
                            style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                      ],
                    ),
                    Row(
                      children: [
                        // Botón de Sincronización
                        ElevatedButton.icon(
                          onPressed: () => service.syncChannels(),
                          icon: const Icon(Icons.sync_rounded, size: 18),
                          label: const Text('Sincronizar Canales'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.surfaceColor,
                            foregroundColor: AppTheme.primaryColor,
                            side: const BorderSide(color: AppTheme.primaryColor, width: 1.2),
                            minimumSize: const Size(0, 44),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Botón Nueva Venta
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const SalesScreen()),
                            );
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Nueva venta'),
                          style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // KPIs financieros con variación de porcentaje (Zaiko)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final crossAxisCount = constraints.maxWidth > 700 ? 4 : 2;
                    return GridView.count(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: constraints.maxWidth > 700 ? 1.85 : 1.45,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _KpiMetricCard(
                          title: 'Total facturado',
                          value: '\$${service.totalFacturadoHistorico.toStringAsFixed(0)}',
                          growth: '+12.4%',
                          color: const Color(0xFF6366F1),
                          subtitle: 'Últimos 30 días',
                        ),
                        _KpiMetricCard(
                          title: 'Cantidad de ventas',
                          value: '${service.totalSalesCount}',
                          growth: '+8.1%',
                          color: const Color(0xFF10B981),
                          subtitle: 'Transacciones totales',
                        ),
                        _KpiMetricCard(
                          title: 'Ticket promedio',
                          value: '\$${service.averageTicket.toStringAsFixed(0)}',
                          growth: '+3.9%',
                          color: const Color(0xFFF59E0B),
                          subtitle: 'Por venta',
                        ),
                        _KpiMetricCard(
                          title: 'Pendientes de envío',
                          value: '${service.pendingShipmentCount}',
                          growth: '4 de ML',
                          color: const Color(0xFFEF4444),
                          subtitle: 'Para despacho',
                          isCritical: true,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),

                // Reportes en tiempo real y Gráficos
                if (isDesktop) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Gráfico de Ventas por Hora
                      Expanded(
                        flex: 6,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Ventas por hora', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text('Pico 16:00 hs',
                                          style: TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                const _HourlySalesChart(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Gráfico de Canales
                      Expanded(
                        flex: 4,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Distribución por Canal', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                                const SizedBox(height: 24),
                                _ChannelShareMetric(label: 'Mostrador', percent: 0.58, color: const Color(0xFF6366F1)),
                                const SizedBox(height: 14),
                                _ChannelShareMetric(label: 'MercadoLibre', percent: 0.30, color: const Color(0xFF10B981)),
                                const SizedBox(height: 14),
                                _ChannelShareMetric(label: 'Tiendanube', percent: 0.12, color: const Color(0xFF38BDF8)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                ],

                // Filtros y Tabla de transacciones
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Tabs de estado (Todas, Hoy, Pendientes, MercadoLibre)
                        TabBar(
                          controller: _tabController,
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          labelColor: AppTheme.primaryColor,
                          unselectedLabelColor: AppTheme.textMuted,
                          indicatorColor: AppTheme.primaryColor,
                          dividerColor: Colors.white.withValues(alpha: 0.05),
                          tabs: const [
                            Tab(text: 'Todas'),
                            Tab(text: 'Hoy'),
                            Tab(text: 'Pendientes'),
                            Tab(text: 'MercadoLibre'),
                          ],
                          onTap: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 20),

                        // Barra de herramientas de filtros
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _searchController,
                                onChanged: (v) => setState(() => _searchQuery = v),
                                decoration: InputDecoration(
                                  hintText: 'Buscar por orden o cliente...',
                                  prefixIcon: const Icon(Icons.search_rounded, size: 18),
                                  filled: true,
                                  fillColor: AppTheme.backgroundColor,
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedChannelFilter,
                                dropdownColor: AppTheme.surfaceColor,
                                decoration: const InputDecoration(
                                  labelText: 'Canal',
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                                items: ['Todos', 'Mostrador', 'MercadoLibre', 'Tiendanube']
                                    .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12))))
                                    .toList(),
                                onChanged: (v) => setState(() => _selectedChannelFilter = v!),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                value: _selectedStatusFilter,
                                dropdownColor: AppTheme.surfaceColor,
                                decoration: const InputDecoration(
                                  labelText: 'Estado',
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                                ),
                                items: ['Todos', 'Completada', 'Procesando', 'Pendiente', 'Enviada']
                                    .map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 12))))
                                    .toList(),
                                onChanged: (v) => setState(() => _selectedStatusFilter = v!),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Listado / Tabla de Órdenes
                        Builder(
                          builder: (context) {
                            final filteredList = getFilteredTransactions(_tabController.index);
                            
                            if (filteredList.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Center(
                                  child: Column(
                                    children: [
                                      Icon(Icons.assignment_late_outlined, size: 40, color: AppTheme.textMuted),
                                      SizedBox(height: 10),
                                      Text('No se encontraron órdenes con los filtros aplicados', style: TextStyle(color: AppTheme.textMuted)),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: filteredList.length,
                              itemBuilder: (context, i) {
                                final t = filteredList[i];
                                
                                // Color de badge por estado
                                Color badgeColor = AppTheme.successColor;
                                if (t.status == 'Procesando') badgeColor = AppTheme.primaryColor;
                                if (t.status == 'Pendiente') badgeColor = AppTheme.warningColor;
                                if (t.status == 'Enviada') badgeColor = AppTheme.accentColor;

                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                  decoration: BoxDecoration(
                                    border: Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05))),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        flex: 2,
                                        child: Text(t.id, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, fontFamily: 'monospace')),
                                      ),
                                      Expanded(
                                        flex: 4,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(t.customerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${t.date.hour}:${t.date.minute.toString().padLeft(2, '0')} hs • Pago: ${t.paymentMethod}',
                                              style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Text(t.channel, style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                                      ),
                                      Expanded(
                                        flex: 3,
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: badgeColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(6),
                                            ),
                                            child: Text(
                                              t.status,
                                              style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: Text('\$${t.total.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Banner flotante de Sincronización (Estilo Zaiko)
          if (service.syncNotificationMessage != null)
            Positioned(
              top: 24,
              right: 24,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 300),
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, -20 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: Card(
                  color: AppTheme.surfaceColor,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: AppTheme.successColor.withValues(alpha: 0.3), width: 1.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircleAvatar(
                          radius: 12,
                          backgroundColor: Color(0xFF10B981),
                          child: Icon(Icons.check, size: 14, color: Colors.white),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          service.syncNotificationMessage!,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Card personalizada de KPI para métricas con variación porcentual
class _KpiMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String growth;
  final Color color;
  final String subtitle;
  final bool isCritical;

  const _KpiMetricCard({
    required this.title,
    required this.value,
    required this.growth,
    required this.color,
    required this.subtitle,
    this.isCritical = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (isCritical ? AppTheme.errorColor : AppTheme.successColor).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  growth,
                  style: TextStyle(
                    color: isCritical ? AppTheme.errorColor : AppTheme.successColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// Widget gráfico de barras customizado para representar Ventas por hora
class _HourlySalesChart extends StatelessWidget {
  const _HourlySalesChart();

  @override
  Widget build(BuildContext context) {
    final List<double> heights = [18, 30, 24, 45, 32, 28, 55, 78, 62, 40, 50, 35];
    final List<String> hours = ['9', '10', '11', '12', '13', '14', '15', '16', '17', '18', '19', '20'];

    return SizedBox(
      height: 120,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(heights.length, (index) {
          final isPeak = index == 7; // 16:00 hs es el pico
          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: isPeak ? AppTheme.primaryColor : AppTheme.primaryColor.withValues(alpha: 0.3),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                    height: heights[index],
                  ),
                ),
                const SizedBox(height: 6),
                Text('${hours[index]}h', style: TextStyle(fontSize: 9, color: isPeak ? AppTheme.textPrimary : AppTheme.textMuted, fontWeight: isPeak ? FontWeight.bold : FontWeight.normal)),
              ],
            ),
          );
        }),
      ),
    );
  }
}

// Indicador radial/de barra de porcentaje para canales de venta
class _ChannelShareMetric extends StatelessWidget {
  final String label;
  final double percent;
  final Color color;

  const _ChannelShareMetric({required this.label, required this.percent, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              ],
            ),
            Text('${(percent * 100).toStringAsFixed(0)}%', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percent,
            color: color,
            backgroundColor: Colors.white.withValues(alpha: 0.05),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
