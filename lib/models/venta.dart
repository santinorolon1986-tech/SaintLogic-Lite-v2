class VentaItem {
  final String productId;
  final String sku;
  final String nombre;
  final int cantidad;
  final double precio;

  VentaItem({
    required this.productId,
    required this.sku,
    required this.nombre,
    required this.cantidad,
    required this.precio,
  });

  factory VentaItem.fromMap(Map<String, dynamic> map) {
    return VentaItem(
      productId: map['productId'] ?? '',
      sku: map['sku'] ?? '',
      nombre: map['nombre'] ?? '',
      cantidad: map['cantidad'] ?? 1,
      precio: (map['precio'] ?? 0.0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'sku': sku,
      'nombre': nombre,
      'cantidad': cantidad,
      'precio': precio,
    };
  }
}

class Venta {
  final String id;
  final String cliente;
  final String canal;
  final String estado;
  final double total;
  final double subtotal;
  final double descuento;
  final DateTime fecha;
  final String metodoPago;
  final List<VentaItem> items;

  Venta({
    required this.id,
    required this.cliente,
    required this.canal,
    required this.estado,
    required this.total,
    required this.subtotal,
    required this.descuento,
    required this.fecha,
    required this.metodoPago,
    required this.items,
  });

  factory Venta.fromMap(String id, Map<String, dynamic> map) {
    DateTime parsedFecha;
    try {
      if (map['fecha'] is String) {
        parsedFecha = DateTime.tryParse(map['fecha']) ?? DateTime.now();
      } else if (map['fecha'] != null) {
        parsedFecha = (map['fecha'] as dynamic).toDate();
      } else {
        parsedFecha = DateTime.now();
      }
    } catch (_) {
      parsedFecha = DateTime.now();
    }

    final rawItems = map['items'] as List? ?? [];
    final itemsList = rawItems.map((i) => VentaItem.fromMap(Map<String, dynamic>.from(i))).toList();

    return Venta(
      id: id,
      cliente: map['cliente'] ?? '',
      canal: map['canal'] ?? 'Mostrador',
      estado: map['estado'] ?? 'Completada',
      total: (map['total'] ?? 0.0).toDouble(),
      subtotal: (map['subtotal'] ?? 0.0).toDouble(),
      descuento: (map['descuento'] ?? 0.0).toDouble(),
      fecha: parsedFecha,
      metodoPago: map['metodoPago'] ?? 'Efectivo',
      items: itemsList,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'cliente': cliente,
      'canal': canal,
      'estado': estado,
      'total': total,
      'subtotal': subtotal,
      'descuento': descuento,
      'fecha': fecha.toIso8601String(),
      'metodoPago': metodoPago,
      'items': items.map((i) => i.toMap()).toList(),
    };
  }
}
