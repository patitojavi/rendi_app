class Gasto {
  final int? id;
  final int rendicionId;
  final DateTime fecha;
  final String descripcion;
  final int monto;
  final String? imagenPath;
  final DateTime creadoEn;

  const Gasto({
    this.id,
    required this.rendicionId,
    required this.fecha,
    required this.descripcion,
    required this.monto,
    this.imagenPath,
    required this.creadoEn,
  });

  bool get tieneImagen => imagenPath != null && imagenPath!.trim().isNotEmpty;

  Gasto copyWith({
    int? id,
    int? rendicionId,
    DateTime? fecha,
    String? descripcion,
    int? monto,
    String? imagenPath,
    bool clearImagen = false,
    DateTime? creadoEn,
  }) {
    return Gasto(
      id: id ?? this.id,
      rendicionId: rendicionId ?? this.rendicionId,
      fecha: fecha ?? this.fecha,
      descripcion: descripcion ?? this.descripcion,
      monto: monto ?? this.monto,
      imagenPath: clearImagen ? null : (imagenPath ?? this.imagenPath),
      creadoEn: creadoEn ?? this.creadoEn,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'rendicion_id': rendicionId,
      'fecha': fecha.toIso8601String(),
      'descripcion': descripcion.trim(),
      'monto': monto,
      'imagen_path': imagenPath,
      'creado_en': creadoEn.toIso8601String(),
    };
  }

  factory Gasto.fromMap(Map<String, Object?> map) {
    return Gasto(
      id: map['id'] as int?,
      rendicionId: map['rendicion_id'] as int,
      fecha: DateTime.parse(map['fecha'] as String),
      descripcion: map['descripcion'] as String,
      monto: (map['monto'] as num).toInt(),
      imagenPath: map['imagen_path'] as String?,
      creadoEn: DateTime.parse(map['creado_en'] as String),
    );
  }
}
