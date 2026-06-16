import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/logistics_service.dart';
import '../utils/theme.dart';

class WmsScreen extends StatefulWidget {
  const WmsScreen({super.key});

  @override
  State<WmsScreen> createState() => _WmsScreenState();
}

class _WmsScreenState extends State<WmsScreen> {
  String _selectedAisle = 'A';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = context.watch<LogisticsService>();
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    // Obtener las posiciones del pasillo seleccionado
    final aislePositions = service.positions.where((p) => p.aisle == _selectedAisle).toList();

    // Organizar posiciones por Sección (1 a 5) y Nivel (3 arriba, 1 abajo)
    Map<int, Map<int, WarehousePosition>> gridData = {};
    for (var pos in aislePositions) {
      gridData.putIfAbsent(pos.level, () => {})[pos.section] = pos;
    }

    final totalAislePositions = aislePositions.length;
    final occupiedAislePositions = aislePositions.where((p) => p.isOccupied).length;
    final aisleOccupationPercent = totalAislePositions > 0
        ? (occupiedAislePositions / totalAislePositions) * 100
        : 0.0;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          // Header y Resumen
          Container(
            padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 16, isDesktop ? 28 : 16, isDesktop ? 32 : 0, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isDesktop) ...[
                  Text('Warehouse Management System (WMS)',
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Gestión visual de posiciones, racks y ocupación del depósito.',
                      style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 20),
                ],

                // Indicadores de pasillo y ocupación
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.15)),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                              child: const Icon(Icons.grid_view_rounded, color: AppTheme.primaryColor, size: 20),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Ocupación Depósito', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                                  const SizedBox(height: 3),
                                  Text('${service.warehouseOccupationPercentage.toStringAsFixed(1)}%',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary)),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 80,
                              height: 6,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: service.warehouseOccupationPercentage / 100,
                                  color: AppTheme.primaryColor,
                                  backgroundColor: AppTheme.backgroundColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.accentColor.withValues(alpha: 0.15)),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppTheme.accentColor.withValues(alpha: 0.12),
                              child: const Icon(Icons.shelves, color: AppTheme.accentColor, size: 20),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Pasillo $_selectedAisle', style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                                  const SizedBox(height: 3),
                                  Text('$occupiedAislePositions / $totalAislePositions ubi.',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.textPrimary)),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 80,
                              height: 6,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: aisleOccupationPercent / 100,
                                  color: AppTheme.accentColor,
                                  backgroundColor: AppTheme.backgroundColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Selector de pasillo (A, B, C, D)
                Row(
                  children: [
                    const Text('Pasillo:', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
                    const SizedBox(width: 12),
                    Row(
                      children: ['A', 'B', 'C', 'D'].map((aisle) {
                        final isSelected = _selectedAisle == aisle;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('Pasillo $aisle', style: TextStyle(
                              color: isSelected ? AppTheme.primaryColor : AppTheme.textMuted,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            )),
                            selected: isSelected,
                            onSelected: (_) => setState(() => _selectedAisle = aisle),
                            backgroundColor: AppTheme.surfaceColor,
                            selectedColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                            checkmarkColor: AppTheme.primaryColor,
                            side: BorderSide(
                              color: isSelected
                                  ? AppTheme.primaryColor.withValues(alpha: 0.4)
                                  : Colors.transparent,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),

          // Grid de Posiciones (Rack)
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 16, vertical: 8),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Leyenda
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          _LegendItem(color: AppTheme.surfaceColor, label: 'Vacío'),
                          SizedBox(width: 14),
                          _LegendItem(color: AppTheme.primaryColor, label: 'Ocupado'),
                          SizedBox(width: 14),
                          _LegendItem(color: AppTheme.errorColor, label: 'Crítico (+90%)'),
                        ],
                      ),
                      const SizedBox(height: 20),

                      // Dibujo del Rack
                      LayoutBuilder(
                        builder: (context, constraints) {
                          // Generamos niveles desde el 3 (arriba) al 1 (abajo)
                          final levels = [3, 2, 1];
                          final sections = [1, 2, 3, 4, 5];

                          return Column(
                            children: [
                              ...levels.map((lvl) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Row(
                                    children: [
                                      // Etiqueta del nivel
                                      Container(
                                        width: 60,
                                        alignment: Alignment.centerLeft,
                                        child: Text('Nivel $lvl',
                                            style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textMuted, fontSize: 13)),
                                      ),
                                      const SizedBox(width: 8),
                                      // Celdas de secciones
                                      Expanded(
                                        child: Row(
                                          children: sections.map((sec) {
                                            final pos = gridData[lvl]?[sec];
                                            if (pos == null) return const Spacer();
                                            
                                            // Decidir color
                                            Color cellColor = AppTheme.backgroundColor;
                                            Color borderClr = Colors.white.withValues(alpha: 0.05);
                                            
                                            if (pos.isOccupied) {
                                              if (pos.isNearLimit) {
                                                cellColor = AppTheme.errorColor.withValues(alpha: 0.15);
                                                borderClr = AppTheme.errorColor.withValues(alpha: 0.5);
                                              } else {
                                                cellColor = AppTheme.primaryColor.withValues(alpha: 0.15);
                                                borderClr = AppTheme.primaryColor.withValues(alpha: 0.5);
                                              }
                                            }

                                            return Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                                child: Material(
                                                  color: cellColor,
                                                  borderRadius: BorderRadius.circular(8),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(8),
                                                    side: BorderSide(color: borderClr, width: 1.5),
                                                  ),
                                                  child: InkWell(
                                                    borderRadius: BorderRadius.circular(8),
                                                    onTap: () => _showPositionDetails(context, pos, service),
                                                    child: Container(
                                                      height: 70,
                                                      padding: const EdgeInsets.all(8),
                                                      child: Column(
                                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                        crossAxisAlignment: CrossAxisAlignment.start,
                                                        children: [
                                                          Text(pos.id,
                                                              style: TextStyle(
                                                                fontSize: 11,
                                                                fontWeight: FontWeight.bold,
                                                                color: pos.isOccupied ? Colors.white : AppTheme.textMuted,
                                                              )),
                                                          if (pos.isOccupied) ...[
                                                            FutureBuilder<Product?>(
                                                              future: Future.value(
                                                                service.products.firstWhere((p) => p.id == pos.productId)
                                                              ),
                                                              builder: (context, snapshot) {
                                                                final name = snapshot.data?.name ?? 'Cargando...';
                                                                return Text(
                                                                  name,
                                                                  style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary, overflow: TextOverflow.ellipsis),
                                                                  maxLines: 1,
                                                                );
                                                              }
                                                            ),
                                                            Row(
                                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                              children: [
                                                                Text('${pos.occupiedQty}/${pos.maxCapacity}',
                                                                    style: TextStyle(
                                                                      fontSize: 9,
                                                                      color: pos.isNearLimit ? AppTheme.errorColor : AppTheme.accentColor,
                                                                      fontWeight: FontWeight.bold,
                                                                    )),
                                                                Icon(
                                                                  pos.isNearLimit ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                                                                  size: 10,
                                                                  color: pos.isNearLimit ? AppTheme.errorColor : AppTheme.successColor,
                                                                )
                                                              ],
                                                            )
                                                          ] else
                                                            const Center(
                                                              child: Text('VACÍO', style: TextStyle(fontSize: 10, color: AppTheme.textMuted, letterSpacing: 0.5)),
                                                            )
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                              
                              const SizedBox(height: 12),
                              // Eje X: Etiquetas de Secciones
                              Row(
                                children: [
                                  const SizedBox(width: 68), // Offset
                                  Expanded(
                                    child: Row(
                                      children: sections.map((sec) {
                                        return Expanded(
                                          child: Center(
                                            child: Text('Sec $sec',
                                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textMuted, fontSize: 12)),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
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

  void _showPositionDetails(BuildContext context, WarehousePosition pos, LogisticsService service) {
    final qtyController = TextEditingController(text: pos.isOccupied ? pos.occupiedQty.toString() : '');
    String? selectedProductId = pos.productId;
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setBottomSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Posición ${pos.id}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 4),
                        Text('Pasillo ${pos.aisle} · Sección ${pos.section} · Nivel ${pos.level}',
                            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: pos.isOccupied ? AppTheme.primaryColor.withValues(alpha: 0.12) : AppTheme.textMuted.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        pos.isOccupied ? 'OCUPADO' : 'LIBRE',
                        style: TextStyle(
                          color: pos.isOccupied ? AppTheme.primaryColor : AppTheme.textMuted,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    )
                  ],
                ),
                const SizedBox(height: 24),

                // Formulario de asignación
                DropdownButtonFormField<String>(
                  initialValue: selectedProductId,
                  dropdownColor: AppTheme.surfaceColor,
                  decoration: const InputDecoration(labelText: 'Producto Ubicado'),
                  hint: const Text('Seleccionar producto (Ninguno = Vaciar)'),
                  items: [
                    const DropdownMenuItem<String>(value: null, child: Text('Vacío / Libre')),
                    ...service.products.map((p) => DropdownMenuItem(value: p.id, child: Text('${p.name} (${p.sku})'))),
                  ],
                  onChanged: (v) {
                    setBottomSheetState(() {
                      selectedProductId = v;
                    });
                  },
                ),
                if (selectedProductId != null) ...[
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Cantidad Ubicada',
                      helperText: 'Capacidad máxima sugerida: ${pos.maxCapacity} unidades.',
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Ingresa la cantidad';
                      final val = int.tryParse(v);
                      if (val == null || val <= 0) return 'Cantidad inválida';
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 24),

                // Botón Guardar
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      if (selectedProductId != null && !formKey.currentState!.validate()) return;
                      
                      final qty = selectedProductId == null ? 0 : int.parse(qtyController.text);
                      service.assignProductToPosition(pos.id, selectedProductId, qty);

                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content: Text('Ubicación ${pos.id} actualizada correctamente'),
                        backgroundColor: const Color(0xFF10B981),
                        behavior: SnackBarBehavior.floating,
                      ));
                    },
                    child: const Text('Confirmar Ubicación'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(3),
            border: Border.all(color: color.withValues(alpha: 0.5), width: 1.5),
          ),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
      ],
    );
  }
}
