class MovimientoCaja {
  final String id;
  final DateTime fecha;
  final String concepto;
  final double monto;
  final String tipo; // 'ingreso' | 'egreso'
  final String categoria; // 'Venta' | 'Gasto' | 'Insumo' | 'Sueldo' etc.

  MovimientoCaja({
    required this.id,
    required this.fecha,
    required this.concepto,
    required this.monto,
    required this.tipo,
    required this.categoria,
  });

  factory MovimientoCaja.fromMap(String id, Map<String, dynamic> map) {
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

    return MovimientoCaja(
      id: id,
      fecha: parsedFecha,
      concepto: map['concepto'] ?? '',
      monto: (map['monto'] ?? 0.0).toDouble(),
      tipo: map['tipo'] ?? 'ingreso',
      categoria: map['categoria'] ?? 'Venta',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fecha': fecha.toIso8601String(),
      'concepto': concepto,
      'monto': monto,
      'tipo': tipo,
      'categoria': categoria,
    };
  }
}
