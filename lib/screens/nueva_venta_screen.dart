import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/producto.dart';
import '../models/venta.dart';
import '../utils/theme.dart';

class NuevaVentaScreen extends StatefulWidget {
  const NuevaVentaScreen({super.key});

  @override
  State<NuevaVentaScreen> createState() => _NuevaVentaScreenState();
}

class _NuevaVentaScreenState extends State<NuevaVentaScreen> {
  final _searchController = TextEditingController();
  final _clientNameController = TextEditingController();
  String _searchQuery = '';

  // Carrito: productId -> cantidad
  final Map<String, int> _cart = {};
  
  // Productos cargados (para buscar rápido en el carrito)
  List<Producto> _availableProducts = [];

  double _discountPercent = 0.0;
  String _paymentMethod = 'Efectivo';
  bool _isProcessing = false;

  @override
  void dispose() {
    _searchController.dispose();
    _clientNameController.dispose();
    super.dispose();
  }

  void _addToCart(Producto p) {
    setState(() {
      final currentQty = _cart[p.id] ?? 0;
      if (currentQty < p.stockMostrador) {
        _cart[p.id] = currentQty + 1;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('No hay suficiente stock en Mostrador para ${p.nombre}'),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 1),
          ),
        );
      }
    });
  }

  void _removeFromCart(Producto p) {
    setState(() {
      final currentQty = _cart[p.id] ?? 0;
      if (currentQty > 1) {
        _cart[p.id] = currentQty - 1;
      } else {
        _cart.remove(p.id);
      }
    });
  }

  void _clearCart() {
    setState(() {
      _cart.clear();
      _discountPercent = 0.0;
      _clientNameController.clear();
      _searchController.clear();
      _searchQuery = '';
    });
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
        title: const Text('Punto de Venta (POS)', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_outlined, color: AppTheme.errorColor),
            onPressed: _cart.isEmpty ? null : _clearCart,
            tooltip: 'Vaciar Carrito',
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: StreamBuilder<List<Producto>>(
        stream: db.getProductosStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          _availableProducts = snapshot.data ?? [];

          // Filtrar productos disponibles por búsqueda
          final searchResults = _availableProducts.where((p) {
            final matchesQuery = p.nombre.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
            return matchesQuery && p.stockMostrador > 0; // Solo mostrar si tiene stock en mostrador
          }).toList();

          // Cálculos de montos
          double subtotal = 0.0;
          _cart.forEach((productId, qty) {
            final prod = _availableProducts.firstWhere((p) => p.id == productId);
            subtotal += prod.precio * qty;
          });
          final discountAmount = subtotal * (_discountPercent / 100);
          final total = subtotal - discountAmount;

          return isDesktop
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // panel izquierdo: Catalogo / Busqueda
                    Expanded(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildSearchAndFilters(),
                            const SizedBox(height: 20),
                            Expanded(
                              child: _buildProductsGrid(searchResults),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const VerticalDivider(color: Colors.white10, width: 1),
                    // panel derecho: Detalle del Carrito y Cobro
                    Expanded(
                      flex: 4,
                      child: Container(
                        color: AppTheme.surfaceColor,
                        padding: const EdgeInsets.all(24.0),
                        child: _buildCartSummary(subtotal, discountAmount, total, db),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    // Buscador
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: _buildSearchAndFilters(),
                    ),
                    // Productos en lista vertical
                    Expanded(
                      child: _buildProductsGrid(searchResults),
                    ),
                    // Botón para desplegar carrito (vista móvil)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceColor,
                        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.05))),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('ITEMS: ${_cart.values.fold(0, (sum, q) => sum + q)}', style: const TextStyle(fontSize: 11, color: AppTheme.textSecondary)),
                                Text('\$${NumberFormat('#,###', 'es').format(total)}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppTheme.successColor)),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _cart.isEmpty 
                                ? null 
                                : () => _showMobileCartModal(context, subtotal, discountAmount, total, db),
                            icon: const Icon(Icons.shopping_cart_checkout),
                            label: const Text('Ver Carrito / Cobrar'),
                            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
        },
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return TextField(
      controller: _searchController,
      onChanged: (val) {
        setState(() {
          _searchQuery = val;
        });
      },
      style: const TextStyle(color: Colors.white, fontSize: 14),
      decoration: InputDecoration(
        hintText: 'Buscar producto por SKU, nombre o categoría...',
        prefixIcon: const Icon(Icons.search, color: AppTheme.textSecondary),
        fillColor: AppTheme.surfaceColor,
        filled: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildProductsGrid(List<Producto> searchResults) {
    if (searchResults.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_outlined, size: 48, color: AppTheme.textMuted),
            SizedBox(height: 12),
            Text('No hay productos con stock en Mostrador', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth > 800 ? 3 : (constraints.maxWidth > 500 ? 2 : 1);
        return GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.35,
          ),
          itemCount: searchResults.length,
          itemBuilder: (context, index) {
            final p = searchResults[index];
            final cartQty = _cart[p.id] ?? 0;
            final remainingStock = p.stockMostrador - cartQty;

            return Card(
              color: AppTheme.surfaceColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cartQty > 0 ? AppTheme.primaryColor.withOpacity(0.5) : Colors.white.withOpacity(0.02)),
              ),
              child: InkWell(
                onTap: remainingStock > 0 ? () => _addToCart(p) : null,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.nombre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.sku,
                            style: const TextStyle(fontFamily: 'monospace', fontSize: 10, color: AppTheme.textSecondary),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '\$${NumberFormat('#,###', 'es').format(p.precio)}',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.primaryColor),
                              ),
                              Text(
                                'Disponibles: $remainingStock',
                                style: TextStyle(fontSize: 10, color: remainingStock <= 5 ? AppTheme.warningColor : AppTheme.textMuted),
                              ),
                            ],
                          ),
                          if (cartQty > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                'x$cartQty',
                                style: const TextStyle(color: AppTheme.primaryColor, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            )
                          else
                            const Icon(Icons.add_circle_outline, color: AppTheme.primaryColor, size: 20),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCartSummary(double subtotal, double discountAmount, double total, DatabaseService db) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Resumen de Compra', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        const SizedBox(height: 16),
        
        // Campo cliente opcional
        TextFormField(
          controller: _clientNameController,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            labelText: 'Nombre del Cliente (Opcional)',
            labelStyle: const TextStyle(fontSize: 12),
            prefixIcon: const Icon(Icons.person_outline, size: 18),
            fillColor: AppTheme.backgroundColor,
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 16),

        // Lista de items seleccionados
        Expanded(
          child: _cart.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 48, color: AppTheme.textMuted),
                      SizedBox(height: 12),
                      Text('El carrito está vacío', style: TextStyle(color: AppTheme.textMuted, fontSize: 13)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _cart.length,
                  itemBuilder: (context, idx) {
                    final pId = _cart.keys.elementAt(idx);
                    final qty = _cart[pId]!;
                    final p = _availableProducts.firstWhere((prod) => prod.id == pId);

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.backgroundColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text('\$${NumberFormat('#,###', 'es').format(p.precio)} c/u', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline, size: 18, color: AppTheme.errorColor),
                                onPressed: () => _removeFromCart(p),
                              ),
                              Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline, size: 18, color: AppTheme.successColor),
                                onPressed: () => _addToCart(p),
                              ),
                            ],
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '\$${NumberFormat('#,###', 'es').format(p.precio * qty)}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        const SizedBox(height: 16),
        const Divider(color: Colors.white10, height: 1),
        const SizedBox(height: 16),

        // Cuentas
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Subtotal', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            Text('\$${NumberFormat('#,###', 'es').format(subtotal)}', style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 8),

        // Descuento Slider
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Descuento', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
            Text('${_discountPercent.round()}% (-\$${NumberFormat('#,###', 'es').format(discountAmount)})', style: const TextStyle(fontSize: 13, color: AppTheme.errorColor, fontWeight: FontWeight.w500)),
          ],
        ),
        Slider(
          value: _discountPercent,
          min: 0,
          max: 30,
          divisions: 6,
          label: '${_discountPercent.round()}%',
          onChanged: _cart.isEmpty
              ? null
              : (val) {
                  setState(() {
                    _discountPercent = val;
                  });
                },
        ),

        // Total
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Total a Cobrar', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
            Text('\$${NumberFormat('#,###', 'es').format(total)}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.successColor)),
          ],
        ),
        const SizedBox(height: 20),

        // Medio de Pago (Efectivo, Tarjeta, MercadoPago, Transferencia)
        const Text('Medio de Pago', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
        const SizedBox(height: 8),
        _buildPaymentMethodSelector(),
        const SizedBox(height: 24),

        // Botón Cobrar
        SizedBox(
          height: 50,
          child: ElevatedButton(
            onPressed: (_cart.isEmpty || _isProcessing) ? null : () => _ejecutarCobro(total, subtotal, discountAmount, db),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.successColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isProcessing
                ? const CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(Colors.white))
                : Text('Confirmar y Cobrar \$${NumberFormat('#,###', 'es').format(total)}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodSelector() {
    final methods = ['Efectivo', 'Tarjeta', 'MercadoPago', 'Transferencia'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: methods.map((m) {
        final isSelected = _paymentMethod == m;
        return InkWell(
          onTap: _cart.isEmpty
              ? null
              : () {
                  setState(() {
                    _paymentMethod = m;
                  });
                },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primaryColor : AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isSelected ? AppTheme.primaryColor : Colors.white.withOpacity(0.02)),
            ),
            child: Text(
              m,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _ejecutarCobro(double total, double subtotal, double discountAmount, DatabaseService db) async {
    setState(() => _isProcessing = true);
    try {
      final items = _cart.entries.map((e) {
        final prod = _availableProducts.firstWhere((p) => p.id == e.key);
        return VentaItem(
          productId: prod.id,
          sku: prod.sku,
          nombre: prod.nombre,
          cantidad: e.value,
          precio: prod.precio,
        );
      }).toList();

      final randomId = DateFormat('yyMMddHHmmss').format(DateTime.now()).substring(2);
      final venta = Venta(
        id: randomId,
        cliente: _clientNameController.text.trim().isNotEmpty ? _clientNameController.text.trim() : 'Consumidor Final',
        canal: 'Mostrador',
        estado: 'Completada',
        total: total,
        subtotal: subtotal,
        descuento: discountAmount,
        fecha: DateTime.now(),
        metodoPago: _paymentMethod,
        items: items,
      );

      await db.registrarVenta(venta);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Venta registrada con éxito y stock descontado'), backgroundColor: AppTheme.successColor),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al realizar la venta: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  void _showMobileCartModal(BuildContext context, double subtotal, double discountAmount, double total, DatabaseService db) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            // Re-calcular dentro del modal
            double mSubtotal = 0.0;
            _cart.forEach((productId, qty) {
              final prod = _availableProducts.firstWhere((p) => p.id == productId);
              mSubtotal += prod.precio * qty;
            });
            final mDiscountAmount = mSubtotal * (_discountPercent / 100);
            final mTotal = mSubtotal - mDiscountAmount;

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                top: 24,
                left: 20,
                right: 20,
              ),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.75,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Detalle de Venta', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _clientNameController,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        labelText: 'Nombre del Cliente (Opcional)',
                        prefixIcon: const Icon(Icons.person_outline, size: 18),
                        fillColor: AppTheme.backgroundColor,
                        filled: true,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _cart.length,
                        itemBuilder: (context, idx) {
                          final pId = _cart.keys.elementAt(idx);
                          final qty = _cart[pId]!;
                          final p = _availableProducts.firstWhere((prod) => prod.id == pId);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.backgroundColor,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(p.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                      Text('\$${NumberFormat('#,###', 'es').format(p.precio)} c/u', style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary)),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline, size: 18, color: AppTheme.errorColor),
                                      onPressed: () {
                                        _removeFromCart(p);
                                        setModalState(() {});
                                        setState(() {});
                                      },
                                    ),
                                    Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline, size: 18, color: AppTheme.successColor),
                                      onPressed: () {
                                        _addToCart(p);
                                        setModalState(() {});
                                        setState(() {});
                                      },
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                Text('\$${NumberFormat('#,###', 'es').format(p.precio * qty)}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 8),
                    // Descuento
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Descuento', style: TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
                        Text('${_discountPercent.round()}% (-\$${NumberFormat('#,###', 'es').format(mDiscountAmount)})', style: const TextStyle(fontSize: 12, color: AppTheme.errorColor)),
                      ],
                    ),
                    Slider(
                      value: _discountPercent,
                      min: 0,
                      max: 30,
                      divisions: 6,
                      label: '${_discountPercent.round()}%',
                      onChanged: (val) {
                        setModalState(() {
                          _discountPercent = val;
                        });
                        setState(() {});
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total a Cobrar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        Text('\$${NumberFormat('#,###', 'es').format(mTotal)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppTheme.successColor)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Medio de Pago', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textSecondary)),
                    const SizedBox(height: 6),
                    _buildPaymentMethodSelectorModal(setModalState),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isProcessing 
                            ? null 
                            : () async {
                                Navigator.pop(context);
                                await _ejecutarCobro(mTotal, mSubtotal, mDiscountAmount, db);
                              },
                        style: ElevatedButton.styleFrom(backgroundColor: AppTheme.successColor),
                        child: const Text('Confirmar y Registrar Cobro', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPaymentMethodSelectorModal(StateSetter setModalState) {
    final methods = ['Efectivo', 'Tarjeta', 'MercadoPago', 'Transferencia'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: methods.map((m) {
        final isSelected = _paymentMethod == m;
        return InkWell(
          onTap: () {
            setModalState(() {
              _paymentMethod = m;
            });
            setState(() {});
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? AppTheme.primaryColor : AppTheme.backgroundColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isSelected ? AppTheme.primaryColor : Colors.white.withOpacity(0.02)),
            ),
            child: Text(
              m,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
