import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/producto.dart';
import '../utils/theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedCategory = 'Todas';
  String? _expandedProductId;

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
        title: const Text('Inventario', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_box_outlined, color: AppTheme.primaryColor),
            onPressed: () => _showAddProductDialog(context, db),
            tooltip: 'Nuevo Producto',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(isDesktop ? 32.0 : 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // BARRA DE BÚSQUEDA Y FILTRO
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val;
                      });
                    },
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Buscar por SKU o Nombre...',
                      prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary),
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      fillColor: AppTheme.surfaceColor,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: StreamBuilder<List<Producto>>(
                    stream: db.getProductosStream(),
                    builder: (context, snapshot) {
                      final products = snapshot.data ?? [];
                      final categories = {'Todas', ...products.map((p) => p.categoria).where((c) => c.isNotEmpty)};

                      return DropdownButtonFormField<String>(
                        value: _selectedCategory,
                        dropdownColor: AppTheme.surfaceColor,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          fillColor: AppTheme.surfaceColor,
                          filled: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: categories.map((cat) {
                          return DropdownMenuItem(
                            value: cat,
                            child: Text(cat),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setState(() {
                            _selectedCategory = val ?? 'Todas';
                          });
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // LISTA DE PRODUCTOS CON STREAM
            Expanded(
              child: StreamBuilder<List<Producto>>(
                stream: db.getProductosStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final products = snapshot.data ?? [];

                  // Filtrado
                  final filteredProducts = products.where((p) {
                    final matchesSearch = p.nombre.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                        p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
                    final matchesCategory = _selectedCategory == 'Todas' || p.categoria == _selectedCategory;
                    return matchesSearch && matchesCategory;
                  }).toList();

                  if (filteredProducts.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.inventory_2_outlined, size: 64, color: AppTheme.textMuted),
                          const SizedBox(height: 16),
                          const Text(
                            'No se encontraron productos',
                            style: TextStyle(fontSize: 16, color: AppTheme.textSecondary, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            onPressed: () => _showAddProductDialog(context, db),
                            child: const Text('Agregar nuevo producto'),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final p = filteredProducts[index];
                      final isCritical = p.stockActual <= 5;
                      final isExpanded = _expandedProductId == p.id;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isCritical 
                                ? AppTheme.errorColor.withOpacity(0.5) 
                                : Colors.white.withOpacity(0.04),
                            width: isCritical ? 1.5 : 1.0,
                          ),
                        ),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              _expandedProductId = isExpanded ? null : p.id;
                            });
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    // Info principal
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                p.nombre,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              if (isCritical) ...[
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: AppTheme.errorColor.withOpacity(0.1),
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: const Row(
                                                    children: [
                                                      Icon(Icons.warning_amber_rounded, size: 10, color: AppTheme.errorColor),
                                                      SizedBox(width: 2),
                                                      Text('Crítico', style: TextStyle(color: AppTheme.errorColor, fontSize: 9, fontWeight: FontWeight.bold)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Text(
                                                p.sku,
                                                style: const TextStyle(
                                                  fontFamily: 'monospace',
                                                  fontSize: 11,
                                                  color: AppTheme.textSecondary,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '•  ${p.categoria}',
                                                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Precio y Stock
                                    Column(
                                      crossAxisAlignment: CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '\$${NumberFormat('#,###', 'es').format(p.precio)}',
                                          style: const TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.primaryColor,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${p.stockActual} u.',
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: isCritical ? AppTheme.errorColor : AppTheme.successColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      isExpanded ? Icons.expand_less : Icons.expand_more,
                                      color: AppTheme.textSecondary,
                                      size: 18,
                                    ),
                                  ],
                                ),

                                // STOCK UNIFICADO POR CANALES (ZAiko visual style)
                                if (isExpanded) ...[
                                  const SizedBox(height: 16),
                                  const Divider(color: Colors.white10, height: 1),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Desglose de Stock Unificado',
                                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                                  ),
                                  const SizedBox(height: 14),
                                  _buildChannelStockBar(
                                    channel: 'Mostrador',
                                    stock: p.stockMostrador,
                                    totalStock: p.stockActual,
                                    color: const Color(0xFF3B82F6),
                                  ),
                                  const SizedBox(height: 12),
                                  _buildChannelStockBar(
                                    channel: 'MercadoLibre',
                                    stock: p.stockMercadoLibre,
                                    totalStock: p.stockActual,
                                    color: const Color(0xFFF59E0B),
                                  ),
                                  const SizedBox(height: 12),
                                  _buildChannelStockBar(
                                    channel: 'Tiendanube',
                                    stock: p.stockTiendanube,
                                    totalStock: p.stockActual,
                                    color: const Color(0xFF8B5CF6),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChannelStockBar({
    required String channel,
    required int stock,
    required int totalStock,
    required Color color,
  }) {
    final double percent = totalStock > 0 ? (stock / totalStock).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(channel, style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500)),
              ],
            ),
            Text('$stock unidades', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percent,
            color: color,
            backgroundColor: Colors.white.withOpacity(0.04),
            minHeight: 6,
          ),
        ),
      ],
    );
  }

  void _showAddProductDialog(BuildContext context, DatabaseService db) {
    final formKey = GlobalKey<FormState>();
    final skuController = TextEditingController();
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final catController = TextEditingController();
    final mostradorStockController = TextEditingController(text: '0');
    final mlStockController = TextEditingController(text: '0');
    final tnStockController = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Nuevo Producto', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // SKU
                    TextFormField(
                      controller: skuController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'SKU / Código Único',
                        prefixIcon: Icon(Icons.qr_code, color: AppTheme.textSecondary),
                      ),
                      validator: (v) => v!.isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    // Nombre
                    TextFormField(
                      controller: nameController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Nombre del Producto',
                        prefixIcon: Icon(Icons.label, color: AppTheme.textSecondary),
                      ),
                      validator: (v) => v!.isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    // Precio y Categoría
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: priceController,
                            style: const TextStyle(color: Colors.white),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Precio (\$)',
                              prefixIcon: Icon(Icons.attach_money, color: AppTheme.textSecondary),
                            ),
                            validator: (v) {
                              if (v!.isEmpty) return 'Requerido';
                              if (double.tryParse(v) == null) return 'Inválido';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: catController,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              labelText: 'Categoría',
                              prefixIcon: Icon(Icons.category, color: AppTheme.textSecondary),
                            ),
                            validator: (v) => v!.isEmpty ? 'Requerido' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white10, height: 1),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Stock Inicial por Canal (mínimo 0)',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary),
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Stocks
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: mostradorStockController,
                            style: const TextStyle(color: Colors.white),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'Mostrador'),
                            validator: (v) {
                              if (v!.isEmpty) return 'Requerido';
                              final val = int.tryParse(v);
                              if (val == null || val < 0) return 'Inválido';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: mlStockController,
                            style: const TextStyle(color: Colors.white),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'M. Libre'),
                            validator: (v) {
                              if (v!.isEmpty) return 'Requerido';
                              final val = int.tryParse(v);
                              if (val == null || val < 0) return 'Inválido';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: tnStockController,
                            style: const TextStyle(color: Colors.white),
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(labelText: 'T. Nube'),
                            validator: (v) {
                              if (v!.isEmpty) return 'Requerido';
                              final val = int.tryParse(v);
                              if (val == null || val < 0) return 'Inválido';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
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
                  final mostrador = int.parse(mostradorStockController.text);
                  final ml = int.parse(mlStockController.text);
                  final tn = int.parse(tnStockController.text);
                  final total = mostrador + ml + tn;

                  final p = Producto(
                    id: skuController.text.trim(),
                    sku: skuController.text.trim(),
                    nombre: nameController.text.trim(),
                    precio: double.parse(priceController.text),
                    categoria: catController.text.trim(),
                    stockMostrador: mostrador,
                    stockMercadoLibre: ml,
                    stockTiendanube: tn,
                    stockActual: total,
                  );

                  try {
                    await db.crearProducto(p);
                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al crear producto: $e'), backgroundColor: AppTheme.errorColor),
                      );
                    }
                  }
                }
              },
              child: const Text('Crear Producto'),
            ),
          ],
        );
      },
    );
  }
}