import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/logistics_service.dart';
import '../utils/theme.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final List<CartItem> _cart = [];
  final _searchController = TextEditingController();
  final _customerController = TextEditingController();
  String _searchQuery = '';
  
  // Opciones de configuración de la venta
  String _selectedPaymentMethod = 'Efectivo';
  String _selectedChannel = 'Mostrador';
  bool _applyDiscount = true; // 5% de descuento por defecto como Zaiko

  final List<String> _paymentMethods = ['Efectivo', 'Tarjeta', 'MercadoPago', 'Transferencia'];
  final List<String> _channels = ['Mostrador', 'MercadoLibre', 'Tiendanube'];

  double get _subtotal => _cart.fold(0.0, (sum, item) => sum + item.subtotal);
  double get _discount => _applyDiscount ? _subtotal * 0.05 : 0.0;
  double get _total => _subtotal - _discount;

  void _addToCart(Product product) {
    // Verificar stock del canal seleccionado
    int availableStock = 0;
    if (_selectedChannel == 'Mostrador') {
      availableStock = product.stockMostrador;
    } else if (_selectedChannel == 'MercadoLibre') {
      availableStock = product.stockMercadoLibre;
    } else {
      availableStock = product.stockTiendanube;
    }

    if (availableStock <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('No hay stock disponible en el canal $_selectedChannel para este producto'),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ));
      return;
    }

    final cartIndex = _cart.indexWhere((item) => item.product.id == product.id);
    
    setState(() {
      if (cartIndex != -1) {
        if (_cart[cartIndex].quantity < availableStock) {
          _cart[cartIndex].quantity++;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Límite de stock del canal alcanzado'),
            backgroundColor: AppTheme.warningColor,
            behavior: SnackBarBehavior.floating,
          ));
        }
      } else {
        _cart.add(CartItem(product: product, quantity: 1));
      }
    });
  }

  void _updateQuantity(CartItem item, int delta) {
    int availableStock = 0;
    if (_selectedChannel == 'Mostrador') {
      availableStock = item.product.stockMostrador;
    } else if (_selectedChannel == 'MercadoLibre') {
      availableStock = item.product.stockMercadoLibre;
    } else {
      availableStock = item.product.stockTiendanube;
    }

    setState(() {
      final newQty = item.quantity + delta;
      if (newQty <= 0) {
        _cart.removeWhere((i) => i.product.id == item.product.id);
      } else if (newQty <= availableStock) {
        item.quantity = newQty;
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Límite de stock del canal alcanzado'),
          backgroundColor: AppTheme.warningColor,
          behavior: SnackBarBehavior.floating,
        ));
      }
    });
  }

  void _clearCart() {
    setState(() => _cart.clear());
    _customerController.clear();
  }

  void _checkout(LogisticsService service) {
    if (_cart.isEmpty) return;

    service.addTransaction(
      _cart,
      _customerController.text.trim(),
      _discount,
      _selectedPaymentMethod,
      _selectedChannel,
    );

    _clearCart();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: AppTheme.successColor, size: 28),
            SizedBox(width: 10),
            Text('Cobro Procesado'),
          ],
        ),
        content: const Text('La venta fue registrada y el stock sincronizado en todos tus canales.'),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx); // Cierra dialogo
              Navigator.pop(context); // Regresa al Dashboard de Ventas
            },
            child: const Text('Volver a Ventas'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _customerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final service = context.watch<LogisticsService>();
    final isDesktop = MediaQuery.sizeOf(context).width >= 1024;

    final filteredProducts = service.products.where((p) {
      return p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          p.sku.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    Widget catalogPanel() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Búsqueda y Configuración de Canal
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Buscar por SKU, nombre o código de barras...',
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
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  value: _selectedChannel,
                  dropdownColor: AppTheme.surfaceColor,
                  decoration: const InputDecoration(
                    labelText: 'Canal de Venta',
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  items: _channels.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) {
                    setState(() {
                      _selectedChannel = v!;
                      // Vaciar el carrito si cambiamos de canal para recalcular con el stock correcto de ese canal
                      _cart.clear();
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Lista de catálogo
          Expanded(
            child: filteredProducts.isEmpty
                ? const Center(child: Text('Sin productos que coincidan', style: TextStyle(color: AppTheme.textMuted)))
                : ListView.builder(
                    itemCount: filteredProducts.length,
                    itemBuilder: (context, index) {
                      final p = filteredProducts[index];
                      
                      // Determinar stock según canal
                      int channelStock = 0;
                      if (_selectedChannel == 'Mostrador') {
                        channelStock = p.stockMostrador;
                      } else if (_selectedChannel == 'MercadoLibre') {
                        channelStock = p.stockMercadoLibre;
                      } else {
                        channelStock = p.stockTiendanube;
                      }

                      final isLow = channelStock <= 5;
                      final outOfStock = channelStock <= 0;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                          title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          subtitle: Row(
                            children: [
                              Text(p.sku, style: const TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: outOfStock
                                      ? AppTheme.errorColor.withValues(alpha: 0.12)
                                      : isLow
                                          ? AppTheme.warningColor.withValues(alpha: 0.12)
                                          : AppTheme.successColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  outOfStock ? 'SIN STOCK' : 'Stock canal: $channelStock',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: outOfStock
                                        ? AppTheme.errorColor
                                        : isLow
                                            ? AppTheme.warningColor
                                            : AppTheme.successColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('\$${p.price.toStringAsFixed(2)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.primaryColor)),
                              const SizedBox(width: 16),
                              ElevatedButton(
                                onPressed: outOfStock ? null : () => _addToCart(p),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.12),
                                  foregroundColor: AppTheme.primaryColor,
                                  minimumSize: const Size(40, 40),
                                  padding: EdgeInsets.zero,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                                child: const Icon(Icons.add_rounded, size: 20),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      );
    }

    Widget cartPanel() {
      return Card(
        color: AppTheme.surfaceColor,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Resumen de Venta', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  if (_cart.isNotEmpty)
                    TextButton.icon(
                      onPressed: _clearCart,
                      icon: const Icon(Icons.delete_outline_rounded, size: 16, color: AppTheme.errorColor),
                      label: const Text('Vaciar', style: TextStyle(color: AppTheme.errorColor, fontSize: 12)),
                    )
                ],
              ),
              const SizedBox(height: 12),
              
              // Nombre de Cliente
              TextFormField(
                controller: _customerController,
                decoration: const InputDecoration(
                  labelText: 'Cliente / Razón Social (Opcional)',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 18),
                  contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
              ),
              const Divider(height: 24, color: Color(0xFF0F172A)),

              // Lista de productos
              Expanded(
                child: _cart.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.shopping_basket_outlined, size: 44, color: AppTheme.textMuted),
                            SizedBox(height: 12),
                            Text('El carrito está vacío', style: TextStyle(color: AppTheme.textMuted)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: _cart.length,
                        itemBuilder: (context, index) {
                          final item = _cart[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.product.name,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis),
                                      const SizedBox(height: 2),
                                      Text('\$${item.product.price.toStringAsFixed(2)} c/u',
                                          style: const TextStyle(color: AppTheme.textMuted, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.remove_circle_outline_rounded, size: 18),
                                      onPressed: () => _updateQuantity(item, -1),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 10),
                                      child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                                      onPressed: () => _updateQuantity(item, 1),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 14),
                                Text('\$${item.subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              ],
                            ),
                          );
                        },
                      ),
              ),

              const Divider(height: 20, color: Color(0xFF0F172A)),

              // Calculador financiero estilo Zaiko
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                      Text('\$${_subtotal.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text('Descuento 5%', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 32,
                            height: 20,
                            child: Switch(
                              value: _applyDiscount,
                              onChanged: (v) => setState(() => _applyDiscount = v),
                              activeColor: AppTheme.accentColor,
                              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          )
                        ],
                      ),
                      Text('- \$${_discount.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.errorColor)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textPrimary)),
                      Text('\$${_total.toStringAsFixed(2)}',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: theme.colorScheme.secondary)),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Selector de Medio de Pago (Zaiko)
              const Text('MEDIO DE PAGO', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: AppTheme.textMuted, letterSpacing: 1.5)),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  return GridView.count(
                    crossAxisCount: 2,
                    childAspectRatio: 2.8,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: _paymentMethods.map((method) {
                      final isSelected = _selectedPaymentMethod == method;
                      return OutlinedButton(
                        onPressed: () => setState(() => _selectedPaymentMethod = method),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: isSelected ? AppTheme.primaryColor.withValues(alpha: 0.12) : Colors.transparent,
                          side: BorderSide(
                            color: isSelected ? AppTheme.primaryColor : AppTheme.textMuted.withValues(alpha: 0.3),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          padding: EdgeInsets.zero,
                        ),
                        child: Text(
                          method,
                          style: TextStyle(
                            fontSize: 12,
                            color: isSelected ? AppTheme.textPrimary : AppTheme.textMuted,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Botón Cobrar
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _cart.isEmpty ? null : () => _checkout(service),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.point_of_sale_rounded, size: 20),
                      const SizedBox(width: 10),
                      Text('Cobrar \$${_total.toStringAsFixed(2)}'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Nueva Venta / POS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(isDesktop ? 32 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: isDesktop
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: catalogPanel()),
                        const SizedBox(width: 24),
                        Expanded(flex: 4, child: cartPanel()),
                      ],
                    )
                  : Column(
                      children: [
                        Expanded(flex: 6, child: catalogPanel()),
                        const SizedBox(height: 16),
                        Expanded(flex: 4, child: cartPanel()),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
