class Tarea {
  final String id;
  final String titulo;
  final String descripcion;
  final String tipo; // 'picking' | 'reposicion' | 'traslado'
  final String prioridad; // 'alta' | 'media' | 'baja'
  final String asignadoA;
  final String estado; // 'pendiente' | 'completada'
  final DateTime creadoEn;
  final DateTime? completadoEn;

  Tarea({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.tipo,
    required this.prioridad,
    required this.asignadoA,
    required this.estado,
    required this.creadoEn,
    this.completadoEn,
  });

  factory Tarea.fromMap(String id, Map<String, dynamic> map) {
    DateTime parsedCreadoEn;
    DateTime? parsedCompletadoEn;

    try {
      if (map['creadoEn'] is String) {
        parsedCreadoEn = DateTime.tryParse(map['creadoEn']) ?? DateTime.now();
      } else if (map['creadoEn'] != null) {
        parsedCreadoEn = (map['creadoEn'] as dynamic).toDate();
      } else {
        parsedCreadoEn = DateTime.now();
      }
    } catch (_) {
      parsedCreadoEn = DateTime.now();
    }

    try {
      if (map['completadoEn'] is String) {
        parsedCompletadoEn = DateTime.tryParse(map['completadoEn']);
      } else if (map['completadoEn'] != null) {
        parsedCompletadoEn = (map['completadoEn'] as dynamic).toDate();
      }
    } catch (_) {
      parsedCompletadoEn = null;
    }

    return Tarea(
      id: id,
      titulo: map['titulo'] ?? '',
      descripcion: map['descripcion'] ?? '',
      tipo: map['tipo'] ?? 'picking',
      prioridad: map['prioridad'] ?? 'media',
      asignadoA: map['asignadoA'] ?? '',
      estado: map['estado'] ?? 'pendiente',
      creadoEn: parsedCreadoEn,
      completadoEn: parsedCompletadoEn,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'descripcion': descripcion,
      'tipo': tipo,
      'prioridad': prioridad,
      'asignadoA': asignadoA,
      'estado': estado,
      'creadoEn': creadoEn.toIso8601String(),
      'completadoEn': completadoEn?.toIso8601String(),
    };
  }
}
