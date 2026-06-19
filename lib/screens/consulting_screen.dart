import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../models/producto.dart';
import '../utils/theme.dart';

class ConsultingScreen extends StatelessWidget {
  const ConsultingScreen({super.key});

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
        title: const Text('Consultoría y Optimización', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
      ),
      body: StreamBuilder<List<Producto>>(
        stream: db.getProductosStream(),
        builder: (context, snapshotProducts) {
          final products = snapshotProducts.data ?? [];
          final criticalStockCount = products.where((p) => p.stockActual <= 5).length;

          return StreamBuilder<List<Map<String, dynamic>>>(
            stream: db.getNodosStream(),
            builder: (context, snapshotNodos) {
              final listNodos = snapshotNodos.data ?? [];
              final totalNodos = listNodos.length;
              final occupiedNodos = listNodos.where((n) => (n['productosIds'] as List? ?? []).isNotEmpty).length;
              final double occupancyRate = totalNodos > 0 ? (occupiedNodos / totalNodos) : 0.0;

              return SingleChildScrollView(
                padding: EdgeInsets.all(isDesktop ? 32.0 : 16.0),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // HEADER BANNER
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF8B5CF6), Color(0xFF3B82F6)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF8B5CF6).withOpacity(0.2),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.analytics, size: 48, color: Colors.white),
                              SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Asesor Logístico SaintLogic',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Analizamos tus datos de stock y almacén en tiempo real para brindarte sugerencias y reportes automáticos de mejora.',
                                      style: TextStyle(fontSize: 12, color: Color(0xE6FFFFFF), height: 1.4),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),

                        const Text(
                          'Sugerencias de Optimización',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: -0.3),
                        ),
                        const SizedBox(height: 16),

                        // TARJETAS DE CONSEJO / REPORTE
                        _buildSuggestionCard(
                          title: 'Rotación de Inventario',
                          description: criticalStockCount > 0
                              ? 'Tienes $criticalStockCount productos con stock crítico (5 unidades o menos). Te aconsejamos solicitar reposición para evitar quiebres de stock en el Mostrador y canales digitales.'
                              : 'Excelente. Todo tu catálogo de productos se encuentra actualmente por encima de los límites críticos de seguridad.',
                          icon: Icons.inventory_2_outlined,
                          statusColor: criticalStockCount > 0 ? AppTheme.warningColor : AppTheme.successColor,
                          statusLabel: criticalStockCount > 0 ? 'Atención Requerida' : 'Óptimo',
                        ),
                        const SizedBox(height: 12),

                        _buildSuggestionCard(
                          title: 'Distribución y Espacio WMS',
                          description: totalNodos > 0
                              ? 'Tu nivel de ocupación de casilleros en depósito es de ${(occupancyRate * 100).toStringAsFixed(0)}% ($occupiedNodos de $totalNodos ocupados). ' +
                                  (occupancyRate > 0.8
                                      ? 'El depósito se encuentra al límite de ocupación. Recomendamos consolidar cargas en pasillos principales.'
                                      : 'Tienes suficiente capacidad disponible para recepcionar nuevas mercancías.')
                              : 'Aún no has configurado posiciones en tu mapa WMS. Coloca estanterías en el mapa para organizar tu espacio físico.',
                          icon: Icons.warehouse_outlined,
                          statusColor: totalNodos == 0
                              ? AppTheme.textSecondary
                              : (occupancyRate > 0.8 ? AppTheme.errorColor : AppTheme.successColor),
                          statusLabel: totalNodos == 0 ? 'Sin datos' : (occupancyRate > 0.8 ? 'Alta ocupación' : 'Normal'),
                        ),
                        const SizedBox(height: 12),

                        _buildSuggestionCard(
                          title: 'Picking Inteligente',
                          description: 'Para agilizar los despachos, implementa una estrategia de "Picking por Zonas" o consolidado en lugar de picking individual. Reduce hasta un 25% el tiempo de caminata del operador en el almacén.',
                          icon: Icons.assignment_outlined,
                          statusColor: AppTheme.primaryColor,
                          statusLabel: 'Consejo Práctico',
                        ),
                        const SizedBox(height: 28),

                        // SECCIÓN DE DESARROLLO FUTURO
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceColor,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Colors.white.withOpacity(0.02)),
                          ),
                          child: const Row(
                            children: [
                              Icon(Icons.info_outline, color: AppTheme.textSecondary, size: 20),
                              SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Módulo de Reportes de Inteligencia (En Desarrollo)',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'En las próximas versiones incluiremos exportación a formatos CSV/PDF de auditorías, previsiones de compra automáticas basadas en IA y curvas de venta por hora.',
                                      style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildSuggestionCard({
    required String title,
    required String description,
    required IconData icon,
    required Color statusColor,
    required String statusLabel,
  }) {
    return Card(
      color: AppTheme.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Colors.white.withOpacity(0.02)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: statusColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.white)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusLabel.toUpperCase(),
                          style: TextStyle(fontSize: 9, color: statusColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}