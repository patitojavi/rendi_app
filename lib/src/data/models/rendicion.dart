class Rendicion {
  final int? id;
  final int empresaId;
  final String empresaNombre;
  final DateTime fechaDesde;
  final DateTime fechaHasta;
  final int montoAsignado;
  final bool cerrada;
  final String? firmaPath;
  final DateTime creadaEn;
  final int totalGastado;
  final int cantidadGastos;

  const Rendicion({
    this.id,
    required this.empresaId,
    this.empresaNombre = '',
    required this.fechaDesde,
    required this.fechaHasta,
    required this.montoAsignado,
    this.cerrada = false,
    this.firmaPath,
    required this.creadaEn,
    this.totalGastado = 0,
    this.cantidadGastos = 0,
  });

  /// Indica si tiene una firma digital guardada para insertar en el Excel
  bool get tieneFirma => firmaPath != null && firmaPath!.trim().isNotEmpty;

  /// Dinero restante de la caja chica (negativo si gastó más de lo asignado)
  int get saldoDisponible => montoAsignado - totalGastado;

  /// Progreso de uso del fondo entre 0.0 y 1.0
  double get porcentajeUsado {
    if (montoAsignado <= 0) return 0;
    final ratio = totalGastado / montoAsignado;
    if (ratio < 0) return 0;
    if (ratio > 1) return 1;
    return ratio;
  }

  Rendicion copyWith({
    int? id,
    int? empresaId,
    String? empresaNombre,
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    int? montoAsignado,
    bool? cerrada,
    String? firmaPath,
    bool clearFirma = false,
    DateTime? creadaEn,
    int? totalGastado,
    int? cantidadGastos,
  }) {
    return Rendicion(
      id: id ?? this.id,
      empresaId: empresaId ?? this.empresaId,
      empresaNombre: empresaNombre ?? this.empresaNombre,
      fechaDesde: fechaDesde ?? this.fechaDesde,
      fechaHasta: fechaHasta ?? this.fechaHasta,
      montoAsignado: montoAsignado ?? this.montoAsignado,
      cerrada: cerrada ?? this.cerrada,
      firmaPath: clearFirma ? null : (firmaPath ?? this.firmaPath),
      creadaEn: creadaEn ?? this.creadaEn,
      totalGastado: totalGastado ?? this.totalGastado,
      cantidadGastos: cantidadGastos ?? this.cantidadGastos,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'empresa_id': empresaId,
      'fecha_desde': fechaDesde.toIso8601String(),
      'fecha_hasta': fechaHasta.toIso8601String(),
      'monto_asignado': montoAsignado,
      'cerrada': cerrada ? 1 : 0,
      'firma_path': firmaPath,
      'creada_en': creadaEn.toIso8601String(),
    };
  }

  factory Rendicion.fromMap(Map<String, Object?> map) {
    return Rendicion(
      id: map['id'] as int?,
      empresaId: map['empresa_id'] as int,
      empresaNombre: (map['empresa_nombre'] as String?) ?? '',
      fechaDesde: DateTime.parse(map['fecha_desde'] as String),
      fechaHasta: DateTime.parse(map['fecha_hasta'] as String),
      montoAsignado: (map['monto_asignado'] as num).toInt(),
      cerrada: (map['cerrada'] as int? ?? 0) == 1,
      firmaPath: map['firma_path'] as String?,
      creadaEn: DateTime.parse(map['creada_en'] as String),
      totalGastado: (map['total_gastado'] as num?)?.toInt() ?? 0,
      cantidadGastos: (map['cantidad_gastos'] as num?)?.toInt() ?? 0,
    );
  }
}
