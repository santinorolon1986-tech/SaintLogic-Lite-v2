import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../models/producto.dart';
import '../utils/theme.dart';

class WmsScreen extends StatefulWidget {
  const WmsScreen({super.key});

  @override
  State<WmsScreen> createState() => _WmsScreenState();
}

class _WmsScreenState extends State<WmsScreen> {
  String? _selectedNodeId;

  // Grid dimensions
  static const int gridRows = 5;
  static const int gridCols = 6;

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
        title: const Text('Gestión de Ubicaciones WMS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline, color: AppTheme.textSecondary),
            onPressed: () => _showHelpDialog(context),
            tooltip: 'Ayuda',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: db.getNodosStream(),
        builder: (context, snapshotNodos) {
          if (snapshotNodos.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final listNodos = snapshotNodos.data ?? [];

          // Map by coordinates for grid check
          final Map<String, Map<String, dynamic>> gridMap = {};
          for (var n in listNodos) {
            final int x = (n['x'] as num? ?? 0).toInt();
            final int y = (n['y'] as num? ?? 0).toInt();
            gridMap['$x,$y'] = n;
          }

          return StreamBuilder<List<Producto>>(
            stream: db.getProductosStream(),
            builder: (context, snapshotProducts) {
              final availableProducts = snapshotProducts.data ?? [];

              return isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Left: Interactive Map
                        Expanded(
                          flex: 6,
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Mapa del Depósito', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                                const SizedBox(height: 4),
                                const Text('Haz clic en un casillero vacío para colocar un nodo de almacenamiento, o en uno ocupado para gestionarlo.', style: TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                                const SizedBox(height: 24),
                                Expanded(
                                  child: _buildInteractiveGrid(gridMap, db, availableProducts),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const VerticalDivider(color: Colors.white10, width: 1),
                        // Right: Node sidebar listing & occupancy
                        Expanded(
                          flex: 4,
                          child: Container(
                            color: AppTheme.surfaceColor,
                            padding: const EdgeInsets.all(24.0),
                            child: _buildNodeSidebar(listNodos, db, availableProducts),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text('Mapa del Depósito', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 320,
                            child: _buildInteractiveGrid(gridMap, db, availableProducts),
                          ),
                          const SizedBox(height: 28),
                          const Divider(color: Colors.white10),
                          const SizedBox(height: 16),
                          _buildNodeSidebar(listNodos, db, availableProducts),
                        ],
                      ),
                    );
            },
          );
        },
      ),
    );
  }

  Widget _buildInteractiveGrid(
    Map<String, Map<String, dynamic>> gridMap,
    DatabaseService db,
    List<Producto> products,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.03)),
      ),
      child: Column(
        children: List.generate(gridRows, (row) {
          return Expanded(
            child: Row(
              children: List.generate(gridCols, (col) {
                final key = '$row,$col';
                final node = gridMap[key];
                final isOccupied = node != null;

                Color cellColor = Colors.white.withOpacity(0.015);
                Color borderColor = Colors.white.withOpacity(0.03);
                Widget content = const SizedBox();

                if (isOccupied) {
                  final listProds = node['productosIds'] as List? ?? [];
                  final nodeType = node['tipo'] as String? ?? 'estantería';
                  final isCurrentlyOccupied = listProds.isNotEmpty;

                  borderColor = isCurrentlyOccupied ? AppTheme.accentColor.withOpacity(0.4) : AppTheme.successColor.withOpacity(0.4);
                  cellColor = isCurrentlyOccupied ? AppTheme.accentColor.withOpacity(0.08) : AppTheme.successColor.withOpacity(0.08);

                  content = Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _getNodeIcon(nodeType),
                          size: 20,
                          color: isCurrentlyOccupied ? AppTheme.accentColor : AppTheme.successColor,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          node['nombre'] ?? '',
                          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        if (listProds.isNotEmpty)
                          Text(
                            '${listProds.length} art.',
                            style: const TextStyle(fontSize: 8, color: AppTheme.textSecondary),
                          ),
                      ],
                    ),
                  );
                } else {
                  content = Center(
                    child: Icon(Icons.add, size: 14, color: Colors.white.withOpacity(0.15)),
                  );
                }

                return Expanded(
                  child: Container(
                    margin: const EdgeInsets.all(4),
                    child: InkWell(
                      onTap: () {
                        if (isOccupied) {
                          _showNodeOptions(context, node, db, products);
                        } else {
                          _showAddNodeDialog(context, db, row, col);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: BoxDecoration(
                          color: cellColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: borderColor, width: 1.2),
                        ),
                        child: content,
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildNodeSidebar(
    List<Map<String, dynamic>> listNodos,
    DatabaseService db,
    List<Producto> products,
  ) {
    final total = listNodos.length;
    final occupied = listNodos.where((n) => (n['productosIds'] as List? ?? []).isNotEmpty).length;
    final free = total - occupied;
    final double occupancyPercent = total > 0 ? (occupied / total) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Ocupación General', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: occupancyPercent,
            color: AppTheme.accentColor,
            backgroundColor: Colors.white.withOpacity(0.04),
            minHeight: 12,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Libres: $free', style: const TextStyle(fontSize: 12, color: AppTheme.successColor, fontWeight: FontWeight.w500)),
            Text('Ocupados: $occupied', style: const TextStyle(fontSize: 12, color: AppTheme.accentColor, fontWeight: FontWeight.w500)),
            Text('Total: $total', style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 24),
        const Divider(color: Colors.white10, height: 1),
        const SizedBox(height: 20),
        const Text('Listado de Posiciones', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 12),
        Expanded(
          child: listNodos.isEmpty
              ? const Center(child: Text('No hay posiciones configuradas', style: TextStyle(color: AppTheme.textMuted, fontSize: 12)))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: listNodos.length,
                  itemBuilder: (context, idx) {
                    final n = listNodos[idx];
                    final listProds = n['productosIds'] as List? ?? [];
                    final isOccupied = listProds.isNotEmpty;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(n['nombre'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              Text(
                                '${(n['tipo'] as String).toUpperCase()} • Fila: ${n['x']} Col: ${n['y']}',
                                style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (isOccupied ? AppTheme.accentColor : AppTheme.successColor).withOpacity(0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isOccupied ? 'OCUPADO' : 'LIBRE',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                color: isOccupied ? AppTheme.accentColor : AppTheme.successColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  IconData _getNodeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'estantería':
        return Icons.grid_on_outlined;
      case 'zona picking':
        return Icons.shopping_basket_outlined;
      case 'recepción':
        return Icons.input_rounded;
      case 'despacho':
        return Icons.output_rounded;
      default:
        return Icons.crop_square;
    }
  }

  void _showAddNodeDialog(BuildContext context, DatabaseService db, int row, int col) {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();
    String type = 'estantería';

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Colocar Posición ($row , $col)', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Identificador del Nodo (ej. A-102)',
                    prefixIcon: Icon(Icons.tag, color: AppTheme.textSecondary),
                  ),
                  validator: (v) => v!.isEmpty ? 'Requerido' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: type,
                  dropdownColor: AppTheme.surfaceColor,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    labelText: 'Tipo de Ubicación',
                    prefixIcon: Icon(Icons.category, color: AppTheme.textSecondary),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'estantería', child: Text('Estantería / Racks')),
                    DropdownMenuItem(value: 'zona picking', child: Text('Zona de Picking')),
                    DropdownMenuItem(value: 'recepción', child: Text('Área de Recepción')),
                    DropdownMenuItem(value: 'despacho', child: Text('Área de Despacho')),
                  ],
                  onChanged: (val) {
                    type = val ?? 'estantería';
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
                  try {
                    await db.agregarNodo(
                      nameController.text.trim(),
                      type,
                      x: row.toDouble(),
                      y: col.toDouble(),
                    );
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al colocar nodo: $e'), backgroundColor: AppTheme.errorColor),
                      );
                    }
                  }
                }
              },
              child: const Text('Colocar Nodo'),
            ),
          ],
        );
      },
    );
  }

  void _showNodeOptions(
    BuildContext context,
    Map<String, dynamic> node,
    DatabaseService db,
    List<Producto> products,
  ) {
    final listProds = List<String>.from(node['productosIds'] as List? ?? []);
    final nodeId = node['id'] as String;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Ubicación: ${node['nombre']}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: AppTheme.errorColor),
                    onPressed: () async {
                      final bool confirm = await _showConfirmDeleteDialog(context);
                      if (confirm && context.mounted) {
                        await db.eliminarNodo(nodeId);
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Posición eliminada del mapa'), backgroundColor: AppTheme.errorColor),
                          );
                        }
                      }
                    },
                    tooltip: 'Eliminar posición',
                  ),
                ],
              ),
              content: SizedBox(
                width: 400,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Tipo: ${(node['tipo'] as String).toUpperCase()}', style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                    const SizedBox(height: 16),
                    const Text('Artículos almacenados aquí:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                    const SizedBox(height: 8),
                    if (listProds.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(child: Text('Esta posición está libre / vacía.', style: TextStyle(fontSize: 11, color: AppTheme.textMuted))),
                      )
                    else
                      Container(
                        constraints: const BoxConstraints(maxHeight: 180),
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: listProds.length,
                          itemBuilder: (context, idx) {
                            final pId = listProds[idx];
                            // Buscar producto
                            final prod = products.where((p) => p.id == pId || p.sku == pId);
                            final pName = prod.isNotEmpty ? prod.first.nombre : 'Producto ID: $pId';
                            final pSku = prod.isNotEmpty ? prod.first.sku : pId;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 6),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppTheme.backgroundColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(pName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                        Text('SKU: $pSku', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.remove_circle, color: AppTheme.errorColor, size: 18),
                                    onPressed: () async {
                                      listProds.removeAt(idx);
                                      await db.actualizarNodoProductos(nodeId, listProds);
                                      setModalState(() {});
                                    },
                                    tooltip: 'Retirar producto',
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Dropdown para agregar producto
                    DropdownButtonFormField<String>(
                      dropdownColor: AppTheme.surfaceColor,
                      decoration: const InputDecoration(
                        labelText: 'Asignar Producto',
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: products.where((p) => !listProds.contains(p.id)).map((p) {
                        return DropdownMenuItem(
                          value: p.id,
                          child: Text('${p.nombre} (${p.sku})', style: const TextStyle(fontSize: 11)),
                        );
                      }).toList(),
                      onChanged: (pId) async {
                        if (pId != null) {
                          listProds.add(pId);
                          await db.actualizarNodoProductos(nodeId, listProds);
                          setModalState(() {});
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cerrar'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<bool> _showConfirmDeleteDialog(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              backgroundColor: AppTheme.surfaceColor,
              title: const Text('¿Eliminar ubicación?', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              content: const Text('Se quitará este nodo del mapa del depósito de forma definitiva.', style: TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar', style: TextStyle(color: AppTheme.textSecondary))),
                ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(backgroundColor: AppTheme.errorColor),
                  child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        ) ??
        false;
  }

  void _showHelpDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: const Text('Ayuda WMS', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          content: const Text(
            'Este módulo te permite estructurar la distribución física de tu depósito en una cuadrícula.\n\n'
            '• Casilleros VERDES representan ubicaciones libres / vacías.\n'
            '• Casilleros VIOLETAS representan ubicaciones que actualmente almacenan uno o más productos.\n'
            '• Puedes hacer clic en cualquier casillero para colocar nuevas estanterías o racks de almacenamiento, o para registrar qué productos se guardan en cada posición.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary, height: 1.5),
          ),
          actions: [
            ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Entendido')),
          ],
        );
      },
    );
  }
}