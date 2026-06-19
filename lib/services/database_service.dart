import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/producto.dart';
import '../models/venta.dart';
import '../models/movimiento_caja.dart';
import '../models/tarea.dart';

class DatabaseService {
  final String uid;
  DatabaseService({required this.uid});

  FirebaseFirestore get firestore => FirebaseFirestore.instance;

  CollectionReference get _productosRef =>
      firestore.collection('empresas').doc(uid).collection('productos');

  CollectionReference get _ventasRef =>
      firestore.collection('empresas').doc(uid).collection('ventas');

  CollectionReference get _cajaRef =>
      firestore.collection('empresas').doc(uid).collection('caja');

  CollectionReference get _tareasRef =>
      firestore.collection('empresas').doc(uid).collection('tareas');

  CollectionReference get _nodosRef =>
      firestore.collection('empresas').doc(uid).collection('nodos');

  // ============ PRODUCTOS ============
  Future<int> getTotalProductos() async {
    final snapshot = await _productosRef.get();
    return snapshot.docs.length;
  }

  Future<int> getProductosBajoStock() async {
    final snapshot = await _productosRef
        .where('stockActual', isLessThanOrEqualTo: 5)
        .get();
    return snapshot.docs.length;
  }

  Stream<List<Producto>> getProductosStream() {
    return _productosRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Producto.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> crearProducto(Producto producto) async {
    // Al crear un producto: Asignar SKU único (usamos su ID o SKU suministrado)
    // El stock inicial debe ser >= 0 (se controla en la UI y se valida aquí)
    if (producto.stockMostrador < 0 ||
        producto.stockMercadoLibre < 0 ||
        producto.stockTiendanube < 0) {
      throw Exception("El stock inicial no puede ser negativo");
    }
    
    final docRef = _productosRef.doc(producto.sku.isNotEmpty ? producto.sku : null);
    await docRef.set(producto.toMap());
  }

  Future<void> actualizarProducto(Producto producto) async {
    await _productosRef.doc(producto.id).update(producto.toMap());
  }

  Future<void> eliminarProducto(String id) async {
    await _productosRef.doc(id).delete();
  }

  Future<void> descontarStock(String productId, int cantidad, String canal) async {
    final docRef = _productosRef.doc(productId);
    await firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists) return;

      final data = snapshot.data() as Map<String, dynamic>;
      int stockMostrador = data['stockMostrador'] as int? ?? 0;
      int stockMercadoLibre = data['stockMercadoLibre'] as int? ?? 0;
      int stockTiendanube = data['stockTiendanube'] as int? ?? 0;

      if (canal.toLowerCase() == 'mercadolibre') {
        stockMercadoLibre = (stockMercadoLibre - cantidad).clamp(0, 999999);
      } else if (canal.toLowerCase() == 'tiendanube') {
        stockTiendanube = (stockTiendanube - cantidad).clamp(0, 999999);
      } else {
        // Mostrador / default
        stockMostrador = (stockMostrador - cantidad).clamp(0, 999999);
      }

      final stockActual = stockMostrador + stockMercadoLibre + stockTiendanube;

      transaction.update(docRef, {
        'stockMostrador': stockMostrador,
        'stockMercadoLibre': stockMercadoLibre,
        'stockTiendanube': stockTiendanube,
        'stockActual': stockActual,
      });
    });
  }

  // ============ VENTAS ============
  Future<Map<String, dynamic>> getVentasHoy() async {
    final hoyInicio = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
    final hoyFin = hoyInicio.add(const Duration(days: 1));

    final snapshot = await _ventasRef
        .where('fecha', isGreaterThanOrEqualTo: hoyInicio.toIso8601String())
        .where('fecha', isLessThan: hoyFin.toIso8601String())
        .get();

    double total = 0;
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      total += (data['total'] ?? 0).toDouble();
    }
    return {
      'total': total,
      'transacciones': snapshot.docs.length,
    };
  }

  Stream<List<Venta>> getVentasStream() {
    return _ventasRef.orderBy('fecha', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Venta.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> registrarVenta(Venta venta) async {
    // 1. Guardar documento de venta
    final docRef = _ventasRef.doc();
    await docRef.set(venta.toMap());

    // 2. Descontar stock para cada artículo de la venta
    for (var item in venta.items) {
      await descontarStock(item.productId, item.cantidad, venta.canal);
    }

    // 3. Registrar ingreso en caja
    final movimiento = MovimientoCaja(
      id: '',
      fecha: venta.fecha,
      concepto: 'Venta - Orden #${venta.id.isNotEmpty ? venta.id : docRef.id.substring(0, 6).toUpperCase()}',
      monto: venta.total,
      tipo: 'ingreso',
      categoria: 'Venta',
    );
    await guardarMovimientoCaja(movimiento);
  }

  // ============ CAJA ============
  Stream<List<MovimientoCaja>> getCajaStream() {
    return _cajaRef.orderBy('fecha', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return MovimientoCaja.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> guardarMovimientoCaja(MovimientoCaja movimiento) async {
    await _cajaRef.add(movimiento.toMap());
  }

  // ============ TAREAS ============
  Stream<List<Tarea>> getTareasStream() {
    return _tareasRef.orderBy('creadoEn', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return Tarea.fromMap(doc.id, doc.data() as Map<String, dynamic>);
      }).toList();
    });
  }

  Future<void> crearTarea(Tarea tarea) async {
    await _tareasRef.add(tarea.toMap());
  }

  Future<void> completarTarea(String id) async {
    // Al completar una tarea: Marcar estado como "completada" y guardar fecha de finalización
    await _tareasRef.doc(id).update({
      'estado': 'completada',
      'completadoEn': DateTime.now().toIso8601String(),
    });
  }

  // ============ NODOS (WMS) ============
  Future<int> getTotalNodos() async {
    final snapshot = await _nodosRef.get();
    return snapshot.docs.length;
  }

  Future<int> getNodosOcupados() async {
    final snapshot = await _nodosRef.get();
    int ocupados = 0;
    for (var doc in snapshot.docs) {
      final data = doc.data() as Map<String, dynamic>;
      final productosIds = data['productosIds'] as List? ?? [];
      if (productosIds.isNotEmpty) ocupados++;
    }
    return ocupados;
  }

  Stream<List<Map<String, dynamic>>> getNodosStream() {
    return _nodosRef.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    });
  }

  Future<void> agregarNodo(String nombre, String tipo, {double x = 0, double y = 0}) async {
    await _nodosRef.add({
      'nombre': nombre,
      'tipo': tipo,
      'productosIds': [],
      'x': x,
      'y': y,
      'estado': 'libre',
    });
  }

  Future<void> actualizarNodoProductos(String id, List<String> productosIds) async {
    await _nodosRef.doc(id).update({
      'productosIds': productosIds,
      'estado': productosIds.isNotEmpty ? 'ocupado' : 'libre',
    });
  }

  Future<void> eliminarNodo(String id) async {
    await _nodosRef.doc(id).delete();
  }
}