import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/logistics_service.dart';
import '../utils/theme.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _searchController = TextEditingController();
  String _selectedCategory = 'Todos';
  String _searchQuery = '';

  final List<String> _categories = ['Todos', 'Embalaje', 'Almacenaje', 'Seguridad', 'Herramientas', 'Equipos', 'Papelería'];

  List<Product> _filteredProducts(List<Product> products) {
    return products.where((p) {
      final matchSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchCategory = _selectedCategory == 'Todos' || p.category == _selectedCategory;
      return matchSearch && matchCategory;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showExcelImportDialog(BuildContext context, LogisticsService service) {
    bool isImporting = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: Row(
            children: [
              Icon(Icons.upload_file_rounded, color: AppTheme.accentColor, size: 26),
              const SizedBox(width: 10),
              const Text('Importar desde Excel'),
            ],
          ),
          content: isImporting
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 20),
                    CircularProgressIndicator(color: AppTheme.accentColor),
                    const SizedBox(height: 20),
                    const Text('Leyendo celdas y mapeando productos...', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                    const SizedBox(height: 10),
                  ],
                )
              : const Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sube tu archivo de Excel (.xlsx o .csv) para cargar tu catálogo de productos piloto de Zaiko masivamente.',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13, height: 1.4)),
                    SizedBox(height: 20),
                    Center(
                      child: Icon(Icons.cloud_upload_outlined, size: 64, color: AppTheme.textMuted),
                    ),
                    SizedBox(height: 10),
                    Center(
                      child: Text('Simular selección de: catalogo_zaiko_import.xlsx',
                          style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontStyle: FontStyle.italic)),
                    ),
                  ],
                ),
          actions: isImporting
              ? null
              : [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar'),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      setDialogState(() {
                        isImporting = true;
                      });
                      await service.importExcelCatalog();
                      if (context.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('¡Catálogo importado con éxito! Se añadieron 3 productos de Zaiko.'),
                          backgroundColor: AppTheme.successColor,
                          behavior: SnackBarBehavior.floating,
                        ));
                      }
                    },
                    child: const Text('Comenzar Importación'),
                  ),
                ],
        ),
      ),
    );
  }

  void _showProductDialog({Product? product}) {
    final nameController = TextEditingController(text: product?.name ?? '');
    final skuController = TextEditingController(text: product?.sku ?? '');
    final stockController = TextEditingController(text: product?.stock.toString() ?? '');
    final priceController = TextEditingController(text: product?.price.toString() ?? '');
    String selectedCat = product?.category ?? 'Embalaje';
    final formKey = GlobalKey<FormState>();
    final isEdit = product != null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppTheme.surfaceColor,
          title: Text(isEdit ? 'Editar Producto' : 'Nuevo Producto'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nombre del Producto'),
                    validator: (v) => v == null || v.isEmpty ? 'Campo requerido' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: skuController,
                          decoration: const InputDecoration(labelText: 'SKU / Código'),
                          validator: (v) => v == null || v.isEmpty ? 'Campo requerido' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: selectedCat,
                          dropdownColor: AppTheme.surfaceColor,
                          decoration: const InputDecoration(labelText: 'Categoría'),
                          items: _categories
                              .where((c) => c != 'Todos')
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) => setDialogState(() => selectedCat = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: stockController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock (Mostrador)', prefixIcon: Icon(Icons.storage_rounded, size: 18)),
                          validator: (v) => v == null || int.tryParse(v) == null ? 'Número válido' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: priceController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: 'Precio', prefixIcon: Icon(Icons.attach_money_rounded, size: 18)),
                          validator: (v) => v == null || double.tryParse(v) == null ? 'Número válido' : null,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
            ElevatedButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                
                final service = context.read<LogisticsService>();
                if (isEdit) {
                  final updated = product.copyWith(
                    name: nameController.text.trim(),
                    sku: skuController.text.trim(),
                    stockMostrador: int.parse(stockController.text),
                    price: double.parse(priceController.text),
                    category: selectedCat,
                  );
                  service.updateProduct(updated);
                } else {
                  final newProduct = Product(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    name: nameController.text.trim(),
                    sku: skuController.text.trim(),
                    stockMostrador: int.parse(stockController.text),
                    stockMercadoLibre: 0,
                    stockTiendanube: 0,
                    price: double.parse(priceController.text),
                    category: selectedCat,
                  );
                  service.addProduct(newProduct);
                }

                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(isEdit ? 'Producto actualizado' : 'Producto agregado correctamente'),
                  backgroundColor: const Color(0xFF10B981),
                  behavior: SnackBarBehavior.floating,
                ));
              },
              child: Text(isEdit ? 'Guardar Cambios' : 'Agregar Producto'),
            ),
          ],
        ),
      ),
    );
  }

  void _deleteProduct(Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Eliminar Producto'),
        content: Text('¿Seguro que deseas eliminar "${product.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFEF4444)),
            onPressed: () {
              context.read<LogisticsService>().deleteProduct(product.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('Producto eliminado'),
                backgroundColor: Color(0xFFEF4444),
                behavior: SnackBarBehavior.floating,
              ));
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final logisticsService = context.watch<LogisticsService>();
    final filtered = _filteredProducts(logisticsService.products);
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;
    final lowStockCount = logisticsService.lowStockCount;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Column(
        children: [
          // Header
          Container(
            padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 16, isDesktop ? 28 : 16, isDesktop ? 32 : 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isDesktop) ...[
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Inventario', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text('${logisticsService.products.length} productos registrados • $lowStockCount con stock bajo',
                                style: theme.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      // Botón Importar Excel estilo Zaiko
                      ElevatedButton.icon(
                        onPressed: () => _showExcelImportDialog(context, logisticsService),
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Importar Excel'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.surfaceColor,
                          foregroundColor: AppTheme.accentColor,
                          side: BorderSide(color: AppTheme.accentColor, width: 1.2),
                          minimumSize: const Size(0, 44),
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _showProductDialog(),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Nuevo Producto'),
                        style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
                // Barra de búsqueda y filtros
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) => setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText: 'Buscar por nombre o SKU...',
                          prefixIcon: const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear_rounded, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                          filled: true,
                          fillColor: AppTheme.surfaceColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                      ),
                    ),
                    if (!isDesktop) ...[
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => _showExcelImportDialog(context, logisticsService),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.surfaceColor,
                            foregroundColor: AppTheme.accentColor,
                            side: BorderSide(color: AppTheme.accentColor, width: 1.2),
                            minimumSize: const Size(48, 48), 
                            padding: EdgeInsets.zero),
                        child: const Icon(Icons.upload_file_rounded),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => _showProductDialog(),
                        style: ElevatedButton.styleFrom(
                            minimumSize: const Size(48, 48), padding: EdgeInsets.zero),
                        child: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                // Filtros de categoría
                SizedBox(
                  height: 36,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    itemBuilder: (context, i) {
                      final cat = _categories[i];
                      final isSelected = cat == _selectedCategory;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(cat, style: TextStyle(
                            fontSize: 12,
                            color: isSelected ? AppTheme.primaryColor : AppTheme.textMuted,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          )),
                          selected: isSelected,
                          onSelected: (_) => setState(() => _selectedCategory = cat),
                          backgroundColor: AppTheme.surfaceColor,
                          selectedColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                          checkmarkColor: AppTheme.primaryColor,
                          side: BorderSide(
                            color: isSelected
                                ? AppTheme.primaryColor.withValues(alpha: 0.4)
                                : Colors.transparent,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),

          // Lista de productos
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off_rounded, size: 48, color: AppTheme.textMuted),
                        const SizedBox(height: 12),
                        Text('Sin resultados para "$_searchQuery"',
                            style: const TextStyle(color: AppTheme.textMuted)),
                      ],
                    ),
                  )
                : LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 700) {
                        // Vista Desktop: Tabla
                        return SingleChildScrollView(
                          padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 16, 0, isDesktop ? 32 : 16, 20),
                          child: Card(
                            child: Column(
                              children: [
                                // Encabezado tabla
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  decoration: const BoxDecoration(
                                    border: Border(bottom: BorderSide(color: Color(0xFF0F172A), width: 1)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(flex: 3, child: Text('Producto', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.bold))),
                                      Expanded(flex: 2, child: Text('SKU', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.bold))),
                                      Expanded(flex: 1, child: Text('Categoría', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.bold))),
                                      Expanded(flex: 1, child: Text('Stock (Mos/ML/TN)', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.bold))),
                                      Expanded(flex: 1, child: Text('Precio', style: TextStyle(color: AppTheme.textMuted, fontSize: 12, fontWeight: FontWeight.bold))),
                                      SizedBox(width: 80),
                                    ],
                                  ),
                                ),
                                ...filtered.asMap().entries.map((entry) {
                                  final i = entry.key;
                                  final p = entry.value;
                                  return Column(
                                    children: [
                                      if (i > 0) const Divider(height: 1, color: Color(0xFF0F172A)),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: Row(
                                                children: [
                                                  if (p.isLowStock)
                                                    const Padding(
                                                      padding: EdgeInsets.only(right: 8),
                                                      child: Icon(Icons.warning_amber_rounded, size: 14, color: Color(0xFFEF4444)),
                                                    ),
                                                  Expanded(child: Text(p.name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                                                ],
                                              ),
                                            ),
                                            Expanded(flex: 2, child: Text(p.sku, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted, fontFamily: 'monospace'))),
                                            Expanded(flex: 1, child: _CategoryBadge(p.category)),
                                            Expanded(
                                              flex: 1,
                                              child: RichText(
                                                text: TextSpan(
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: p.isLowStock ? const Color(0xFFEF4444) : AppTheme.textPrimary,
                                                  ),
                                                  children: [
                                                    TextSpan(text: '${p.stock} '),
                                                    TextSpan(
                                                      text: '(${p.stockMostrador}/${p.stockMercadoLibre}/${p.stockTiendanube})',
                                                      style: const TextStyle(fontSize: 10, color: AppTheme.textMuted, fontWeight: FontWeight.normal),
                                                    )
                                                  ]
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              flex: 1,
                                              child: Text('\$${p.price.toStringAsFixed(2)}',
                                                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
                                            ),
                                            SizedBox(
                                              width: 80,
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.end,
                                                children: [
                                                  IconButton(
                                                    icon: const Icon(Icons.edit_outlined, size: 18),
                                                    color: AppTheme.textMuted,
                                                    onPressed: () => _showProductDialog(product: p),
                                                    tooltip: 'Editar',
                                                    padding: EdgeInsets.zero,
                                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                                  ),
                                                  IconButton(
                                                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                                                    color: const Color(0xFFEF4444),
                                                    onPressed: () => _deleteProduct(p),
                                                    tooltip: 'Eliminar',
                                                    padding: EdgeInsets.zero,
                                                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ),
                        );
                      } else {
                        // Vista Móvil: Cards
                        return ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                          itemCount: filtered.length,
                          itemBuilder: (context, i) {
                            final p = filtered[i];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(p.name,
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        ),
                                        if (p.isLowStock)
                                          const Icon(Icons.warning_amber_rounded, size: 16, color: Color(0xFFEF4444)),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Text(p.sku, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                                        const SizedBox(width: 12),
                                        _CategoryBadge(p.category),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('Stock (Total / Mos-ML-TN)', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                                            Text('${p.stock} ud. (${p.stockMostrador}/${p.stockMercadoLibre}/${p.stockTiendanube})',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: p.isLowStock ? const Color(0xFFEF4444) : AppTheme.textPrimary,
                                                )),
                                          ],
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Text('Precio', style: TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                                            Text('\$${p.price.toStringAsFixed(2)}',
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                          ],
                                        ),
                                        Row(
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.edit_outlined, size: 20),
                                              onPressed: () => _showProductDialog(product: p),
                                              color: AppTheme.textMuted,
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete_outline_rounded, size: 20),
                                              onPressed: () => _deleteProduct(p),
                                              color: const Color(0xFFEF4444),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      }
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String category;
  const _CategoryBadge(this.category);

  Color get _color {
    switch (category) {
      case 'Embalaje': return const Color(0xFF6366F1);
      case 'Almacenaje': return const Color(0xFF38BDF8);
      case 'Seguridad': return const Color(0xFFEF4444);
      case 'Herramientas': return const Color(0xFFF59E0B);
      case 'Equipos': return const Color(0xFF10B981);
      default: return const Color(0xFF94A3B8);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(category, style: TextStyle(color: _color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
