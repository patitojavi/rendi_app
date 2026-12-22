class Empresa {
  final int? id;
  final String nombre;
  final DateTime creadaEn;

  const Empresa({
    this.id,
    required this.nombre,
    required this.creadaEn,
  });

  Empresa copyWith({
    int? id,
    String? nombre,
    DateTime? creadaEn,
  }) {
    return Empresa(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      creadaEn: creadaEn ?? this.creadaEn,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'nombre': nombre.trim(),
      'creada_en': creadaEn.toIso8601String(),
    };
  }

  factory Empresa.fromMap(Map<String, Object?> map) {
    return Empresa(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      creadaEn: DateTime.parse(map['creada_en'] as String),
    );
  }
}
