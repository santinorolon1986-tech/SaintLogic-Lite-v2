import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/movimiento_caja.dart';
import '../utils/theme.dart';

class CajaScreen extends StatefulWidget {
  const CajaScreen({super.key});

  @override
  State<CajaScreen> createState() => _CajaScreenState();
}

class _CajaScreenState extends State<CajaScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'Todos'; // 'Todos' | 'Ingresos' | 'Egresos'

  @override
  void dispose() {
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
        title: const Text('Caja Chica', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          ElevatedButton.icon(
            onPressed: () => _showAddExpenseDialog(context, db),
            icon: const Icon(Icons.remove_circle_outline, size: 16),
            label: const Text('Nuevo Gasto'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: StreamBuilder<List<MovimientoCaja>>(
        stream: db.getCajaStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final movements = snapshot.data ?? [];

          // Cálculos de saldo
          final double ingresos = movements
              .where((m) => m.tipo.toLowerCase() == 'ingreso')
              .fold(0.0, (sum, m) => sum + m.monto);
          final double egresos = movements
              .where((m) => m.tipo.toLowerCase() == 'egreso')
              .fold(0.0, (sum, m) => sum + m.monto);
          final double saldoNeto = ingresos - egresos;

          // Filtrar movimientos
          final filteredMovements = movements.where((m) {
            final matchesQuery = m.concepto.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                m.categoria.toLowerCase().contains(_searchQuery.toLowerCase());
            final matchesType = _selectedFilter == 'Todos' ||
                (_selectedFilter == 'Ingresos' && m.tipo.toLowerCase() == 'ingreso') ||
                (_selectedFilter == 'Egresos' && m.tipo.toLowerCase() == 'egreso');
            return matchesQuery && matchesType;
          }).toList();

          return SingleChildScrollView(
            padding: EdgeInsets.all(isDesktop ? 32.0 : 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // BANNER DE SALDO NETO (Estilo Zaiko)
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: saldoNeto >= 0
                          ? [const Color(0xFF10B981).withOpacity(0.15), const Color(0xFF0F172A)]
                          : [const Color(0xFFEF4444).withOpacity(0.15), const Color(0xFF0F172A)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: (saldoNeto >= 0 ? AppTheme.successColor : AppTheme.errorColor).withOpacity(0.2),
                      width: 1.5,
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SALDO ACTUAL EN CAJA',
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary, letterSpacing: 0.5),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '\$${NumberFormat('#,###', 'es').format(saldoNeto)}',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: saldoNeto >= 0 ? AppTheme.successColor : AppTheme.errorColor,
                              letterSpacing: -1,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: (saldoNeto >= 0 ? AppTheme.successColor : AppTheme.errorColor).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          saldoNeto >= 0 ? Icons.account_balance_wallet : Icons.trending_down,
                          color: saldoNeto >= 0 ? AppTheme.successColor : AppTheme.errorColor,
                          size: 26,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // KPIs RESUMEN (Ingresos y Egresos totales por separado)
                Row(
                  children: [
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Total Ingresos',
                        amount: ingresos,
                        icon: Icons.arrow_downward,
                        color: AppTheme.successColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildSummaryCard(
                        title: 'Total Egresos / Gastos',
                        amount: egresos,
                        icon: Icons.arrow_upward,
                        color: AppTheme.errorColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // FILTROS Y TABLA DE MOVIMIENTOS
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withOpacity(0.04)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Filtro Tipo y Buscador
                      Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _searchController,
                                onChanged: (val) => setState(() => _searchQuery = val),
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                decoration: InputDecoration(
                                  hintText: 'Buscar concepto o categoría...',
                                  prefixIcon: const Icon(Icons.search, size: 18, color: AppTheme.textSecondary),
                                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                                  fillColor: AppTheme.backgroundColor,
                                  filled: true,
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            DropdownButton<String>(
                              value: _selectedFilter,
                              dropdownColor: AppTheme.surfaceColor,
                              style: const TextStyle(color: Colors.white, fontSize: 13),
                              underline: const SizedBox(),
                              items: const [
                                DropdownMenuItem(value: 'Todos', child: Text('Todos')),
                                DropdownMenuItem(value: 'Ingresos', child: Text('Ingresos')),
                                DropdownMenuItem(value: 'Egresos', child: Text('Egresos')),
                              ],
                              onChanged: (val) {
                                setState(() {
                                  _selectedFilter = val ?? 'Todos';
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const Divider(color: Colors.white10, height: 1),

                      // Lista de movimientos
                      if (filteredMovements.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40.0),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.receipt_long_outlined, size: 40, color: AppTheme.textMuted),
                                SizedBox(height: 12),
                                Text('No se registran movimientos en caja', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: filteredMovements.length,
                          itemBuilder: (context, idx) {
                            final m = filteredMovements[idx];
                            final isIncome = m.tipo.toLowerCase() == 'ingreso';

                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                              decoration: BoxDecoration(
                                border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.02))),
                              ),
                              child: Row(
                                children: [
                                  // Icono indicador
                                  Container(
                                    width: 32,
                                    height: 32,
                                    decoration: BoxDecoration(
                                      color: (isIncome ? AppTheme.successColor : AppTheme.errorColor).withOpacity(0.08),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                                      size: 14,
                                      color: isIncome ? AppTheme.successColor : AppTheme.errorColor,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  // Concepto y Fecha
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          m.concepto,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                                        ),
                                        const SizedBox(height: 3),
                                        Row(
                                          children: [
                                            Text(
                                              DateFormat('dd/MM/yyyy HH:mm').format(m.fecha),
                                              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: Colors.white.withOpacity(0.05),
                                                borderRadius: BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                m.categoria.toUpperCase(),
                                                style: const TextStyle(fontSize: 8, color: AppTheme.textSecondary, fontWeight: FontWeight.bold),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Monto
                                  Text(
                                    '${isIncome ? '+' : '-'}\$${NumberFormat('#,###', 'es').format(m.monto)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isIncome ? AppTheme.successColor : AppTheme.errorColor,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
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

  Widget _buildSummaryCard({
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                const SizedBox(height: 2),
                Text(
                  '\$${NumberFormat('#,###', 'es').format(amount)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddExpenseDialog(BuildContext context, DatabaseService db) {
    final formKey = GlobalKey<FormState>();
    final conceptController = TextEditingController();
    final amountController = TextEditingController();
    String category = 'Gasto';

    final categories = ['Gasto', 'Insumo', 'Sueldo', 'Servicios', 'Otros'];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Registrar Gasto (Egreso)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: conceptController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Concepto / Motivo del gasto',
                    prefixIcon: Icon(Icons.description, color: AppTheme.textSecondary),
                  ),
                  validator: (v) => v!.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: amountController,
                  style: const TextStyle(color: Colors.white),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Monto (\$)',
                    prefixIcon: Icon(Icons.attach_money, color: AppTheme.textSecondary),
                  ),
                  validator: (v) {
                    if (v!.isEmpty) return 'Requerido';
                    final val = double.tryParse(v);
                    if (val == null || val <= 0) return 'Monto inválido';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  dropdownColor: AppTheme.surfaceColor,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Categoría de Gasto',
                    prefixIcon: Icon(Icons.category, color: AppTheme.textSecondary),
                  ),
                  items: categories.map((cat) {
                    return DropdownMenuItem(value: cat, child: Text(cat));
                  }).toList(),
                  onChanged: (val) {
                    category = val ?? 'Gasto';
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final egreso = MovimientoCaja(
                    id: '',
                    fecha: DateTime.now(),
                    concepto: conceptController.text.trim(),
                    monto: double.parse(amountController.text),
                    tipo: 'egreso',
                    categoria: category,
                  );

                  try {
                    await db.guardarMovimientoCaja(egreso);
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al guardar gasto: $e'), backgroundColor: AppTheme.errorColor),
                      );
                    }
                  }
                }
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
              child: const Text('Registrar Gasto', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }
}
