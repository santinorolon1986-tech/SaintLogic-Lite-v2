import 'package:flutter/material.dart';

// ── Modelos de Datos ──

class Product {
  final String id;
  String name;
  String sku;
  double price;
  String category;
  int stockMostrador;
  int stockMercadoLibre;
  int stockTiendanube;

  int get stock => stockMostrador + stockMercadoLibre + stockTiendanube;
  bool get isLowStock => stock <= 10;

  Product({
    required this.id,
    required this.name,
    required this.sku,
    required this.price,
    required this.category,
    required this.stockMostrador,
    required this.stockMercadoLibre,
    required this.stockTiendanube,
  });

  Product copyWith({
    String? id,
    String? name,
    String? sku,
    double? price,
    String? category,
    int? stockMostrador,
    int? stockMercadoLibre,
    int? stockTiendanube,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      sku: sku ?? this.sku,
      price: price ?? this.price,
      category: category ?? this.category,
      stockMostrador: stockMostrador ?? this.stockMostrador,
      stockMercadoLibre: stockMercadoLibre ?? this.stockMercadoLibre,
      stockTiendanube: stockTiendanube ?? this.stockTiendanube,
    );
  }
}

class WarehousePosition {
  final String id; // E.g., "A-1-1"
  final String aisle; // E.g., "A"
  final int section; // E.g., 1
  final int level; // E.g., 1
  String? productId; // null si está libre
  int occupiedQty;
  final int maxCapacity;

  WarehousePosition({
    required this.id,
    required this.aisle,
    required this.section,
    required this.level,
    this.productId,
    this.occupiedQty = 0,
    this.maxCapacity = 100,
  });

  bool get isOccupied => productId != null;
  bool get isNearLimit => occupiedQty >= (maxCapacity * 0.9);
}

class CartItem {
  final Product product;
  int quantity;

  CartItem({
    required this.product,
    required this.quantity,
  });

  double get subtotal => product.price * quantity;
}

class SaleTransaction {
  final String id;
  final String customerName;
  final DateTime date;
  final List<CartItem> items;
  final double subtotal;
  final double discount;
  final double total;
  final String channel; // Mostrador, MercadoLibre, Tiendanube
  final String status; // Completada, Procesando, Pendiente, Enviada
  final String paymentMethod; // Efectivo, Tarjeta, MercadoPago, Transferencia

  SaleTransaction({
    required this.id,
    required this.customerName,
    required this.date,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.channel,
    required this.status,
    required this.paymentMethod,
  });
}

class ConsultingAudit {
  final String id;
  final String title;
  final String sector; // Operaciones, Sistemas, Marketing, Gerencia
  final String notes;
  final DateTime date;
  final String? videoName; // Nombre simulado del archivo de video
  final String status; // Pendiente, Analizado, En Progreso

  ConsultingAudit({
    required this.id,
    required this.title,
    required this.sector,
    required this.notes,
    required this.date,
    this.videoName,
    required this.status,
  });
}

// ── Servicio Coordinador de Estado ──

class LogisticsService extends ChangeNotifier {
  // Estado de Inventario con stock multicanal
  final List<Product> _products = [
    Product(id: '1', name: 'Taladro percutor Bosch 650W', sku: 'BOS-650-AT', price: 124900.00, category: 'Herramientas', stockMostrador: 20, stockMercadoLibre: 14, stockTiendanube: 8),
    Product(id: '2', name: 'Set puntas destornillador x32', sku: 'SET-PT32', price: 81800.00, category: 'Herramientas', stockMostrador: 15, stockMercadoLibre: 10, stockTiendanube: 5),
    Product(id: '3', name: 'Cable taller 2x1.5mm - 100m', sku: 'CAB-2015-100', price: 72000.00, category: 'Almacenaje', stockMostrador: 8, stockMercadoLibre: 12, stockTiendanube: 12),
    Product(id: '4', name: 'Guantes de nitrilo talle L', sku: 'GUA-004', price: 3200.00, category: 'Seguridad', stockMostrador: 2, stockMercadoLibre: 2, stockTiendanube: 1),
    Product(id: '5', name: 'Flejadora manual de pallets', sku: 'FLE-005', price: 120000.00, category: 'Herramientas', stockMostrador: 5, stockMercadoLibre: 6, stockTiendanube: 4),
    Product(id: '6', name: 'Cajas cartón 20x30 cm', sku: 'CAJ-001', price: 450.00, category: 'Embalaje', stockMostrador: 80, stockMercadoLibre: 50, stockTiendanube: 20),
    Product(id: '7', name: 'Cinta adhesiva transparente', sku: 'CIN-002', price: 1250.00, category: 'Embalaje', stockMostrador: 4, stockMercadoLibre: 2, stockTiendanube: 2),
    Product(id: '8', name: 'Etiquetas adhesivas A4', sku: 'ETQ-008', price: 750.00, category: 'Papelería', stockMostrador: 120, stockMercadoLibre: 60, stockTiendanube: 20),
  ];

  // Estado de Ubicaciones (WMS)
  final List<WarehousePosition> _positions = [];

  // Transacciones precargadas para que el Dashboard de Ventas se vea idéntico al de Zaiko
  final List<SaleTransaction> _transactions = [
    SaleTransaction(
      id: '#18457',
      customerName: 'Lucia Fernández',
      date: DateTime.now().subtract(const Duration(minutes: 15)),
      items: [],
      subtotal: 147684.21,
      discount: 7384.21,
      total: 140300.00,
      channel: 'Mostrador',
      status: 'Completada',
      paymentMethod: 'Tarjeta',
    ),
    SaleTransaction(
      id: '#18456',
      customerName: 'Distribuidora Norte SRL',
      date: DateTime.now().subtract(const Duration(hours: 1)),
      items: [],
      subtotal: 312800.00,
      discount: 0.0,
      total: 312800.00,
      channel: 'Mostrador',
      status: 'Procesando',
      paymentMethod: 'Transferencia',
    ),
    SaleTransaction(
      id: '#18455',
      customerName: 'usuario_8421',
      date: DateTime.now().subtract(const Duration(hours: 3)),
      items: [],
      subtotal: 94210.53,
      discount: 4710.53,
      total: 89500.00,
      channel: 'MercadoLibre',
      status: 'Pendiente',
      paymentMethod: 'MercadoPago',
    ),
    SaleTransaction(
      id: '#18454',
      customerName: 'Carolina Méndez',
      date: DateTime.now().subtract(const Duration(hours: 5)),
      items: [],
      subtotal: 42300.00,
      discount: 0.0,
      total: 42300.00,
      channel: 'Mostrador',
      status: 'Enviada',
      paymentMethod: 'Efectivo',
    ),
    SaleTransaction(
      id: '#18453',
      customerName: 'Estudio Contable Pérez',
      date: DateTime.now().subtract(const Duration(days: 1)),
      items: [],
      subtotal: 125000.00,
      discount: 6250.0,
      total: 118750.00,
      channel: 'Tiendanube',
      status: 'Completada',
      paymentMethod: 'Transferencia',
    ),
  ];

  // Estado de Consultorías
  final List<ConsultingAudit> _audits = [
    ConsultingAudit(
      id: 'aud-1',
      title: 'Desorden en pasillo de embalaje',
      sector: 'Operaciones',
      notes: 'Se observa acumulación de cajas vacías obstruyendo el paso de la transpaleta.',
      date: DateTime.now().subtract(const Duration(days: 2)),
      videoName: 'operaciones_pasillo_A.mp4',
      status: 'Analizado',
    ),
    ConsultingAudit(
      id: 'aud-2',
      title: 'Lentitud en lectura de códigos QR',
      sector: 'Sistemas',
      notes: 'La cámara web del scanner tiene retardo al enfocar en condiciones de poca luz.',
      date: DateTime.now().subtract(const Duration(hours: 4)),
      videoName: 'sistemas_qr_check.mp4',
      status: 'En Progreso',
    ),
  ];

  // Marcador de última sincronización
  DateTime _lastSyncTime = DateTime.now().subtract(const Duration(seconds: 45));
  String? _syncNotificationMessage;

  LogisticsService() {
    _initializeWarehouse();
  }

  // Getters
  List<Product> get products => _products;
  List<WarehousePosition> get positions => _positions;
  List<SaleTransaction> get transactions => _transactions;
  List<ConsultingAudit> get audits => _audits;
  DateTime get lastSyncTime => _lastSyncTime;
  String? get syncNotificationMessage => _syncNotificationMessage;

  // KPIs Calculados Financieros (Zaiko)
  double get totalFacturadoHistorico => _transactions.fold(0.0, (sum, t) => sum + t.total);
  int get totalSalesCount => _transactions.length;
  double get averageTicket => totalSalesCount > 0 ? totalFacturadoHistorico / totalSalesCount : 0.0;
  int get pendingShipmentCount => _transactions.where((t) => t.status == 'Pendiente' || t.status == 'Procesando').length;

  int get totalProductsCount => _products.length;
  int get lowStockCount => _products.where((p) => p.isLowStock).length;
  
  double get warehouseOccupationPercentage {
    if (_positions.isEmpty) return 0.0;
    final occupied = _positions.where((p) => p.isOccupied).length;
    return (occupied / _positions.length) * 100.0;
  }

  // ── Sincronización de canales (Zaiko) ──
  Future<void> syncChannels() async {
    _syncNotificationMessage = "Sincronizando stock con MercadoLibre y Tiendanube...";
    notifyListeners();

    await Future.delayed(const Duration(seconds: 2));

    _lastSyncTime = DateTime.now();
    _syncNotificationMessage = "Stock sincronizado: 3 productos actualizados en MercadoLibre";
    notifyListeners();

    // Limpiar mensaje flotante después de 4 segundos
    await Future.delayed(const Duration(seconds: 4));
    _syncNotificationMessage = null;
    notifyListeners();
  }

  // ── Simular Carga de Excel ──
  Future<void> importExcelCatalog() async {
    // Agrega una lista de productos piloto simulando la lectura del excel
    final newExcelProducts = [
      Product(id: 'ex-1', name: 'Amoladora angular DeWalt 800W', sku: 'DEW-800-AM', price: 98000.00, category: 'Herramientas', stockMostrador: 5, stockMercadoLibre: 4, stockTiendanube: 2),
      Product(id: 'ex-2', name: 'Caja organizadora plástica 30L', sku: 'ORG-30L-PL', price: 14500.00, category: 'Almacenaje', stockMostrador: 30, stockMercadoLibre: 20, stockTiendanube: 10),
      Product(id: 'ex-3', name: 'Zapato de seguridad cuero Flex', sku: 'ZAP-FLEX-S', price: 42000.00, category: 'Seguridad', stockMostrador: 8, stockMercadoLibre: 12, stockTiendanube: 6),
    ];

    await Future.delayed(const Duration(milliseconds: 1500));

    for (var prod in newExcelProducts) {
      if (!_products.any((p) => p.sku == prod.sku)) {
        _products.add(prod);
      }
    }
    notifyListeners();
  }

  // ── Inicialización WMS ──
  void _initializeWarehouse() {
    final aisles = ['A', 'B', 'C', 'D'];
    for (var aisle in aisles) {
      for (var sec = 1; sec <= 5; sec++) {
        for (var lvl = 1; lvl <= 3; lvl++) {
          final id = '$aisle-$sec-$lvl';
          
          String? prodId;
          int qty = 0;
          if ((aisle == 'A' && sec == 1 && lvl == 1)) {
            prodId = '6'; // Cajas
            qty = 80;
          } else if ((aisle == 'A' && sec == 2 && lvl == 2)) {
            prodId = '3'; // Cable taller
            qty = 12;
          } else if ((aisle == 'B' && sec == 4 && lvl == 1)) {
            prodId = '1'; // Taladro
            qty = 4;
          }

          _positions.add(WarehousePosition(
            id: id,
            aisle: aisle,
            section: sec,
            level: lvl,
            productId: prodId,
            occupiedQty: qty,
            maxCapacity: (prodId == '1') ? 10 : 100,
          ));
        }
      }
    }
  }

  // ── Métodos de Inventario ──
  void addProduct(Product product) {
    _products.add(product);
    notifyListeners();
  }

  void updateProduct(Product product) {
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = product;
      notifyListeners();
    }
  }

  void deleteProduct(String id) {
    _products.removeWhere((p) => p.id == id);
    for (var pos in _positions) {
      if (pos.productId == id) {
        pos.productId = null;
        pos.occupiedQty = 0;
      }
    }
    notifyListeners();
  }

  // ── Métodos WMS ──
  void assignProductToPosition(String positionId, String? productId, int qty) {
    final index = _positions.indexWhere((pos) => pos.id == positionId);
    if (index != -1) {
      _positions[index].productId = productId;
      _positions[index].occupiedQty = productId == null ? 0 : qty;
      notifyListeners();
    }
  }

  // ── Métodos de Ventas ──
  void addTransaction(List<CartItem> cartItems, String customerName, double discount, String paymentMethod, String channel) {
    double subtotal = 0.0;
    for (var item in cartItems) {
      subtotal += item.subtotal;
      
      // Descontamos stock del canal correspondiente
      final productIndex = _products.indexWhere((p) => p.id == item.product.id);
      if (productIndex != -1) {
        final p = _products[productIndex];
        if (channel == 'Mostrador') {
          p.stockMostrador = (p.stockMostrador - item.quantity).clamp(0, 999999);
        } else if (channel == 'MercadoLibre') {
          p.stockMercadoLibre = (p.stockMercadoLibre - item.quantity).clamp(0, 999999);
        } else {
          p.stockTiendanube = (p.stockTiendanube - item.quantity).clamp(0, 999999);
        }
      }
    }

    final total = subtotal - discount;

    _transactions.insert(0, SaleTransaction(
      id: '#${18458 + _transactions.length}',
      customerName: customerName.isEmpty ? 'Cliente de Mostrador' : customerName,
      date: DateTime.now(),
      items: List.from(cartItems),
      subtotal: subtotal,
      discount: discount,
      total: total,
      channel: channel,
      status: 'Completada',
      paymentMethod: paymentMethod,
    ));

    notifyListeners();
  }

  // ── Métodos de Consultoría ──
  void addConsultingAudit(String title, String sector, String notes, String? videoName) {
    _audits.insert(0, ConsultingAudit(
      id: 'aud-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      sector: sector,
      notes: notes,
      date: DateTime.now(),
      videoName: videoName,
      status: 'Pendiente',
    ));
    notifyListeners();
  }
}
