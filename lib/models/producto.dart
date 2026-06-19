class Producto {
  final String id;
  final String sku;
  final String nombre;
  final double precio;
  final String categoria;
  final int stockMostrador;
  final int stockMercadoLibre;
  final int stockTiendanube;
  final int stockActual;

  Producto({
    required this.id,
    required this.sku,
    required this.nombre,
    required this.precio,
    required this.categoria,
    required this.stockMostrador,
    required this.stockMercadoLibre,
    required this.stockTiendanube,
    required this.stockActual,
  });

  factory Producto.fromMap(String id, Map<String, dynamic> map) {
    final mostrador = map['stockMostrador'] as int? ?? 0;
    final ml = map['stockMercadoLibre'] as int? ?? 0;
    final tn = map['stockTiendanube'] as int? ?? 0;
    final actual = map['stockActual'] as int? ?? (mostrador + ml + tn);
    
    return Producto(
      id: id,
      sku: map['sku'] ?? '',
      nombre: map['nombre'] ?? '',
      precio: (map['precio'] ?? 0.0).toDouble(),
      categoria: map['categoria'] ?? '',
      stockMostrador: mostrador,
      stockMercadoLibre: ml,
      stockTiendanube: tn,
      stockActual: actual,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sku': sku,
      'nombre': nombre,
      'precio': precio,
      'categoria': categoria,
      'stockMostrador': stockMostrador,
      'stockMercadoLibre': stockMercadoLibre,
      'stockTiendanube': stockTiendanube,
      'stockActual': stockActual,
    };
  }

  Producto copyWith({
    String? id,
    String? sku,
    String? nombre,
    double? precio,
    String? categoria,
    int? stockMostrador,
    int? stockMercadoLibre,
    int? stockTiendanube,
    int? stockActual,
  }) {
    return Producto(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      nombre: nombre ?? this.nombre,
      precio: precio ?? this.precio,
      categoria: categoria ?? this.categoria,
      stockMostrador: stockMostrador ?? this.stockMostrador,
      stockMercadoLibre: stockMercadoLibre ?? this.stockMercadoLibre,
      stockTiendanube: stockTiendanube ?? this.stockTiendanube,
      stockActual: stockActual ?? this.stockActual,
    );
  }
}
