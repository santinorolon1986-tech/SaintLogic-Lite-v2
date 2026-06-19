import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/venta.dart';
import '../utils/theme.dart';
import 'nueva_venta_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final db = Provider.of<DatabaseService?>(context);

    if (db == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Ventas e Historial', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          ElevatedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NuevaVentaScreen()),
              );
            },
            icon: const Icon(Icons.add_shopping_cart, size: 16),
            label: const Text('Nueva venta'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: StreamBuilder<List<Venta>>(
        stream: db.getVentasStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final ventas = snapshot.data ?? [];

          // Cálculos financieros
          final double totalFacturado = ventas.fold(0.0, (sum, v) => sum + v.total);
          final int totalVentas = ventas.length;
          final double ticketPromedio = totalVentas > 0 ? totalFacturado / totalVentas : 0.0;
          final int totalPendientes = ventas.where((v) => v.estado.toLowerCase() == 'pendiente' || v.estado.toLowerCase() == 'procesando').length;

          // Filtrar por tab
          List<Venta> tabFiltered = [];
          final hoy = DateTime.now();
          if (_tabController.index == 0) {
            tabFiltered = ventas;
          } else if (_tabController.index == 1) {
            // Hoy
            tabFiltered = ventas.where((v) =>
                v.fecha.year == hoy.year &&
                v.fecha.month == hoy.month &&
                v.fecha.day == hoy.day).toList();
          } else if (_tabController.index == 2) {
            // Pendientes
            tabFiltered = ventas.where((v) =>
                v.estado.toLowerCase() == 'pendiente' ||
                v.estado.toLowerCase() == 'procesando').toList();
          } else if (_tabController.index == 3) {
            // MercadoLibre
            tabFiltered = ventas.where((v) => v.canal.toLowerCase() == 'mercadolibre').toList();
          }

          // Filtrar por buscador
          final filteredVentas = tabFiltered.where((v) {
            final matchesQuery = v.cliente.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                v.id.toLowerCase().contains(_searchQuery.toLowerCase());
            return matchesQuery;
          }).toList();

          return SingleChildScrollView(
            padding: EdgeInsets.all(isDesktop ? 32.0 : 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // KPIs SUPERIORES
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cols = isDesktop ? 4 : 2;
                    return GridView.count(
                      crossAxisCount: cols,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: isDesktop ? 2.0 : 1.5,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _buildKpiMetricCard(
                          title: 'Total facturado',
                          value: '\$${NumberFormat('#,###', 'es').format(totalFacturado)}',
                          growth: '+12.4%',
                          color: const Color(0xFF8B5CF6),
                          subtitle: 'Ventas históricas',
                        ),
                        _buildKpiMetricCard(
                          title: 'Cantidad de ventas',
                          value: '$totalVentas',
                          growth: '+8.1%',
                          color: const Color(0xFF10B981),
                          subtitle: 'Órdenes procesadas',
                        ),
                        _buildKpiMetricCard(
                          title: 'Ticket promedio',
                          value: '\$${NumberFormat('#,###', 'es').format(ticketPromedio)}',
                          growth: '+3.9%',
                          color: const Color(0xFFF59E0B),
                          subtitle: 'Por transacción',
                        ),
                        _buildKpiMetricCard(
                          title: 'Pendientes',
                          value: '$totalPendientes',
                          growth: 'Por procesar',
                          color: const Color(0xFFEF4444),
                          subtitle: 'Para despacho',
                          isCritical: totalPendientes > 0,
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 28),

                // FILTROS Y HISTORIAL (Zaiko Table Layout)
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // PESTAÑAS (TabBar)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                        child: TabBar(
                          controller: _tabController,
                          isScrollable: true,
                          tabAlignment: TabAlignment.start,
                          labelColor: AppTheme.primaryColor,
                          unselectedLabelColor: AppTheme.textSecondary,
                          indicatorColor: AppTheme.primaryColor,
                          dividerColor: Colors.transparent,
                          tabs: const [
                            Tab(text: 'Todas'),
                            Tab(text: 'Hoy'),
                            Tab(text: 'Pendientes'),
                            Tab(text: 'MercadoLibre'),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.white10, height: 1),

                      // BUSCADOR
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                            });
                          },
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: 'Buscar por código de orden o cliente...',
                            prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textSecondary),
                            contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            fillColor: AppTheme.backgroundColor,
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),

                      // TABLA DE TRANSACCIONES
                      if (filteredVentas.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40.0),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.assignment_late_outlined, size: 40, color: AppTheme.textMuted),
                                SizedBox(height: 12),
                                Text('No se encontraron órdenes registradas', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                              ],
                            ),
                          ),
                        )
                      else if (!isDesktop)
                        // Listado para vista móvil
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredVentas.length,
                          itemBuilder: (context, idx) {
                            final v = filteredVentas[idx];
                            return _buildMobileOrderCard(v);
                          },
                        )
                      else
                        // Tabla estructurada para vista desktop
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Table(
                            columnWidths: const {
                              0: FlexColumnWidth(1.5), // Orden
                              1: FlexColumnWidth(2.5), // Cliente
                              2: FlexColumnWidth(1.5), // Canal
                              3: FlexColumnWidth(1.5), // Estado
                              4: FlexColumnWidth(1.5), // Total
                            },
                            children: [
                              // Cabecera de la tabla
                              TableRow(
                                decoration: BoxDecoration(
                                  color: AppTheme.backgroundColor.withOpacity(0.5),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                children: const [
                                  Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: Text('ORDEN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textSecondary)),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: Text('CLIENTE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textSecondary)),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: Text('CANAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textSecondary)),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: Text('ESTADO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textSecondary)),
                                  ),
                                  Padding(
                                    padding: EdgeInsets.all(12.0),
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppTheme.textSecondary)),
                                    ),
                                  ),
                                ],
                              ),
                              // Filas de datos
                              ...filteredVentas.map((v) {
                                final isLast = filteredVentas.last == v;
                                return TableRow(
                                  decoration: BoxDecoration(
                                    border: Border(
                                      bottom: BorderSide(
                                        color: isLast ? Colors.transparent : Colors.white.withOpacity(0.02),
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                                      child: Text(
                                        v.id.substring(0, 6).toUpperCase(),
                                        style: const TextStyle(fontFamily: 'monospace', fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(v.cliente.isNotEmpty ? v.cliente : 'Cliente Mostrador', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white)),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${DateFormat('dd/MM HH:mm').format(v.fecha)}h • Pago: ${v.metodoPago}',
                                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                                      child: Text(v.canal, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: _buildStatusBadge(v.estado),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: Text(
                                          '\$${NumberFormat('#,###', 'es').format(v.total)}',
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildKpiMetricCard({
    required String title,
    required String value,
    required String growth,
    required Color color,
    required String subtitle,
    bool isCritical = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (isCritical ? AppTheme.errorColor : AppTheme.successColor).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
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
              Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color, letterSpacing: -0.5)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(color: AppTheme.textMuted, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String estado) {
    Color badgeColor = AppTheme.successColor;
    if (estado.toLowerCase() == 'procesando') badgeColor = AppTheme.primaryColor;
    if (estado.toLowerCase() == 'pendiente') badgeColor = AppTheme.warningColor;
    if (estado.toLowerCase() == 'enviada') badgeColor = AppTheme.accentColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        estado.toUpperCase(),
        style: TextStyle(color: badgeColor, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildMobileOrderCard(Venta v) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.02))),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Orden #${v.id.substring(0, 6).toUpperCase()}',
                style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13),
              ),
              _buildStatusBadge(v.estado),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            v.cliente.isNotEmpty ? v.cliente : 'Cliente Mostrador',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${DateFormat('dd/MM HH:mm').format(v.fecha)}h • Canal: ${v.canal}',
                style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
              Text(
                '\$${NumberFormat('#,###', 'es').format(v.total)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }
}