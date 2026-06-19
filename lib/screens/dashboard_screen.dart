import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../models/producto.dart';
import '../models/venta.dart';
import '../models/movimiento_caja.dart';
import '../models/tarea.dart';
import '../utils/theme.dart';
import 'inventory_screen.dart';
import 'sales_screen.dart';
import 'wms_screen.dart';
import 'caja_screen.dart';
import 'tareas_screen.dart';
import 'consulting_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _nombreEmpresa = 'Mi Empresa';

  @override
  void initState() {
    super.initState();
    _cargarNombreEmpresa();
  }

  Future<void> _cargarNombreEmpresa() async {
    final auth = Provider.of<AuthService>(context, listen: false);
    if (auth.user != null) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('empresas')
            .doc(auth.user!.uid)
            .get();
        if (doc.exists && doc.data() != null) {
          setState(() {
            _nombreEmpresa = doc.data()!['nombre'] ?? 'Mi Empresa';
          });
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final db = Provider.of<DatabaseService?>(context);
    final user = auth.user;

    if (db == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final isTablet = MediaQuery.sizeOf(context).width >= 640 && MediaQuery.sizeOf(context).width < 1024;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(
          _nombreEmpresa,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        leading: const Padding(
          padding: EdgeInsets.all(12.0),
          child: CircleAvatar(
            backgroundColor: AppTheme.primaryColor,
            child: Text('SL', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, size: 20, color: AppTheme.textSecondary),
            onPressed: () async {
              await auth.signOut();
            },
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 40 : 20,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hola, ${user?.email?.split('@')[0] ?? 'Operador'}',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Monitoreo y administración de tu logística en tiempo real.',
                        style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                  Text(
                    DateFormat('EEEE, d MMMM', 'es').format(DateTime.now()),
                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // GRID DE KPIs EN TIEMPO REAL
              StreamBuilder<List<Producto>>(
                stream: db.getProductosStream(),
                builder: (context, snapshotProductos) {
                  final productos = snapshotProductos.data ?? [];
                  final totalProductos = productos.length;
                  final bajoStock = productos.where((p) => p.stockActual <= 5).length;

                  return StreamBuilder<List<Map<String, dynamic>>>(
                    stream: db.getNodosStream(),
                    builder: (context, snapshotNodos) {
                      final nodos = snapshotNodos.data ?? [];
                      final totalNodos = nodos.length;
                      final ocupados = nodos.where((n) => (n['productosIds'] as List? ?? []).isNotEmpty).length;
                      final ocupacionPercent = totalNodos > 0 ? (ocupados / totalNodos * 100).round() : 0;

                      return StreamBuilder<List<Venta>>(
                        stream: db.getVentasStream(),
                        builder: (context, snapshotVentas) {
                          final ventas = snapshotVentas.data ?? [];
                          final hoy = DateTime.now();
                          final ventasHoyList = ventas.where((v) =>
                              v.fecha.year == hoy.year &&
                              v.fecha.month == hoy.month &&
                              v.fecha.day == hoy.day);
                          final facturadoHoy = ventasHoyList.fold<double>(0.0, (sum, v) => sum + v.total);

                          return LayoutBuilder(
                            builder: (context, constraints) {
                              final crossAxisCount = isDesktop ? 4 : (isTablet ? 2 : 2);
                              return GridView.count(
                                crossAxisCount: crossAxisCount,
                                crossAxisSpacing: 14,
                                mainAxisSpacing: 14,
                                childAspectRatio: isDesktop ? 1.8 : 1.5,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                children: [
                                  _buildKpiCard(
                                    title: 'Productos',
                                    value: '$totalProductos',
                                    icon: Icons.inventory_2_outlined,
                                    color: AppTheme.primaryColor,
                                    subtitle: 'Catálogo unificado',
                                  ),
                                  _buildKpiCard(
                                    title: 'Ocupación WMS',
                                    value: '$ocupacionPercent%',
                                    icon: Icons.grid_view_outlined,
                                    color: AppTheme.successColor,
                                    subtitle: '$ocupados de $totalNodos posiciones',
                                  ),
                                  _buildKpiCard(
                                    title: 'Facturado Hoy',
                                    value: '\$${NumberFormat('#,###', 'es').format(facturadoHoy)}',
                                    icon: Icons.trending_up_outlined,
                                    color: AppTheme.accentColor,
                                    subtitle: '${ventasHoyList.length} transacciones',
                                  ),
                                  _buildKpiCard(
                                    title: 'Bajo Stock',
                                    value: '$bajoStock',
                                    icon: Icons.warning_amber_outlined,
                                    color: AppTheme.errorColor,
                                    subtitle: 'Requiere reposición',
                                    isWarning: bajoStock > 0,
                                  ),
                                ],
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 32),

              // ACCESOS A MÓDULOS
              const Text(
                'Módulos del Sistema',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.3),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = isDesktop ? 6 : (isTablet ? 3 : 2);
                  return GridView.count(
                    crossAxisCount: columns,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1.15,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildModuleCard(
                        icon: Icons.inventory_2_outlined,
                        label: 'Inventario',
                        color: AppTheme.primaryColor,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InventoryScreen())),
                      ),
                      _buildModuleCard(
                        icon: Icons.warehouse_outlined,
                        label: 'Ubicación WMS',
                        color: AppTheme.successColor,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WmsScreen())),
                      ),
                      _buildModuleCard(
                        icon: Icons.point_of_sale_outlined,
                        label: 'Ventas (POS)',
                        color: AppTheme.accentColor,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SalesScreen())),
                      ),
                      _buildModuleCard(
                        icon: Icons.account_balance_wallet_outlined,
                        label: 'Caja Chica',
                        color: AppTheme.warningColor,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CajaScreen())),
                      ),
                      _buildModuleCard(
                        icon: Icons.assignment_outlined,
                        label: 'Tareas / Picking',
                        color: Colors.cyan,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TareasScreen())),
                      ),
                      _buildModuleCard(
                        icon: Icons.analytics_outlined,
                        label: 'Consultoría',
                        color: Colors.purpleAccent,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ConsultingScreen())),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 32),

              // ÚLTIMA ACTIVIDAD (COMBINADA)
              const Text(
                'Actividad Reciente',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.3),
              ),
              const SizedBox(height: 16),
              StreamBuilder<List<MovimientoCaja>>(
                stream: db.getCajaStream(),
                builder: (context, snapshotCaja) {
                  final movimientos = snapshotCaja.data ?? [];
                  
                  return StreamBuilder<List<Tarea>>(
                    stream: db.getTareasStream(),
                    builder: (context, snapshotTareas) {
                      final tareas = snapshotTareas.data ?? [];
                      
                      // Combinar últimas actividades
                      final actividades = <Widget>[];

                      // Tomar hasta 2 movimientos de caja recientes
                      for (var i = 0; i < movimientos.length && i < 2; i++) {
                        final m = movimientos[i];
                        actividades.add(
                          _buildActivityItem(
                            icon: m.tipo == 'ingreso' ? Icons.arrow_downward : Icons.arrow_upward,
                            iconColor: m.tipo == 'ingreso' ? AppTheme.successColor : AppTheme.errorColor,
                            title: m.concepto,
                            time: DateFormat('HH:mm').format(m.fecha),
                            subtitle: '${m.tipo == 'ingreso' ? '+' : '-'}\$${NumberFormat('#,###', 'es').format(m.monto)} • ${m.categoria}',
                          ),
                        );
                      }

                      // Tomar hasta 2 tareas pendientes recientes
                      final tareasPendientes = tareas.where((t) => t.estado == 'pendiente').toList();
                      for (var i = 0; i < tareasPendientes.length && i < 2; i++) {
                        final t = tareasPendientes[i];
                        Color priorityColor = AppTheme.textSecondary;
                        if (t.prioridad == 'alta') priorityColor = AppTheme.errorColor;
                        if (t.prioridad == 'media') priorityColor = AppTheme.warningColor;

                        actividades.add(
                          _buildActivityItem(
                            icon: Icons.assignment_late_outlined,
                            iconColor: priorityColor,
                            title: 'Tarea: ${t.titulo}',
                            time: DateFormat('HH:mm').format(t.creadoEn),
                            subtitle: '${t.tipo.toUpperCase()} • Asignado a: ${t.asignadoA}',
                          ),
                        );
                      }

                      if (actividades.isEmpty) {
                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withOpacity(0.03)),
                          ),
                          child: const Center(
                            child: Text(
                              'No se registran actividades recientes en el sistema.',
                              style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                            ),
                          ),
                        );
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.03)),
                        ),
                        child: Column(
                          children: [
                            ...actividades,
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
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required String subtitle,
    bool isWarning = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isWarning ? AppTheme.errorColor.withOpacity(0.4) : color.withOpacity(0.12),
          width: 1.2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12, fontWeight: FontWeight.w500),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: (isWarning ? AppTheme.errorColor : color).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: isWarning ? AppTheme.errorColor : color),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(color: AppTheme.textMuted, fontSize: 10),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModuleCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      color: AppTheme.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withOpacity(0.02)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String time,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.02))),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            time,
            style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
      ),
    );
  }
}