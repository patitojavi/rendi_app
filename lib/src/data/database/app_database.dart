import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/empresa.dart';
import '../models/gasto.dart';
import '../models/rendicion.dart';

class AppDatabase {
  static const String _dbFileName = 'rendi_app.db';
  static const int _dbVersion = 2;

  static const String _keyNombreResponsable = 'nombre_responsable';
  static const String _keyFormatoRespaldo = 'formato_respaldo';
  static const String _keyFirmaGuardada = 'firma_guardada_path';

  final String? overridePath;
  Database? _db;

  AppDatabase({this.overridePath});

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final String dbPath;
    if (overridePath != null) {
      dbPath = overridePath!;
    } else {
      final docsDir = await getApplicationDocumentsDirectory();
      dbPath = p.join(docsDir.path, _dbFileName);
    }

    return openDatabase(
      dbPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE configuracion (
            clave TEXT PRIMARY KEY,
            valor TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE empresas (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nombre TEXT NOT NULL UNIQUE,
            creada_en TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE rendiciones (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            empresa_id INTEGER NOT NULL,
            fecha_desde TEXT NOT NULL,
            fecha_hasta TEXT NOT NULL,
            monto_asignado INTEGER NOT NULL,
            cerrada INTEGER NOT NULL DEFAULT 0,
            firma_path TEXT,
            creada_en TEXT NOT NULL,
            FOREIGN KEY (empresa_id) REFERENCES empresas (id) ON DELETE RESTRICT
          )
        ''');

        await db.execute('''
          CREATE TABLE gastos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            rendicion_id INTEGER NOT NULL,
            fecha TEXT NOT NULL,
            descripcion TEXT NOT NULL,
            monto INTEGER NOT NULL,
            imagen_path TEXT,
            creado_en TEXT NOT NULL,
            FOREIGN KEY (rendicion_id) REFERENCES rendiciones (id) ON DELETE CASCADE
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_gastos_rendicion ON gastos(rendicion_id, fecha)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE rendiciones ADD COLUMN firma_path TEXT',
          );
        }
      },
    );
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    await db?.close();
  }

  // ---------------------------------------------------------------------------
  // Perfil y Preferencias
  // ---------------------------------------------------------------------------

  Future<String?> getNombreResponsable() async {
    final db = await database;
    final rows = await db.query(
      'configuracion',
      where: 'clave = ?',
      whereArgs: [_keyNombreResponsable],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final value = (rows.first['valor'] as String).trim();
    return value.isEmpty ? null : value;
  }

  Future<void> setNombreResponsable(String nombre) async {
    final db = await database;
    await db.insert(
      'configuracion',
      {'clave': _keyNombreResponsable, 'valor': nombre.trim()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String> getFormatoRespaldoPreferido() async {
    final db = await database;
    final rows = await db.query(
      'configuracion',
      where: 'clave = ?',
      whereArgs: [_keyFormatoRespaldo],
      limit: 1,
    );
    if (rows.isEmpty) return 'pdf';
    return (rows.first['valor'] as String?) ?? 'pdf';
  }

  Future<void> setFormatoRespaldoPreferido(String formato) async {
    final db = await database;
    await db.insert(
      'configuracion',
      {'clave': _keyFormatoRespaldo, 'valor': formato},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getFirmaGuardadaPath() async {
    final db = await database;
    final rows = await db.query(
      'configuracion',
      where: 'clave = ?',
      whereArgs: [_keyFirmaGuardada],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final path = (rows.first['valor'] as String?)?.trim();
    if (path == null || path.isEmpty) return null;
    if (!await File(path).exists()) return null;
    return path;
  }

  Future<void> setFirmaGuardadaPath(String path) async {
    final db = await database;
    await db.insert(
      'configuracion',
      {'clave': _keyFirmaGuardada, 'valor': path.trim()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Empresas
  // ---------------------------------------------------------------------------

  Future<List<Empresa>> getEmpresas() async {
    final db = await database;
    final rows =
        await db.query('empresas', orderBy: 'nombre COLLATE NOCASE ASC');
    return rows.map(Empresa.fromMap).toList();
  }

  Future<Empresa> createEmpresa(String nombre) async {
    final db = await database;
    final cleanName = nombre.trim();
    final existing = await db.query(
      'empresas',
      where: 'LOWER(nombre) = LOWER(?)',
      whereArgs: [cleanName],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      return Empresa.fromMap(existing.first);
    }

    final empresa = Empresa(nombre: cleanName, creadaEn: DateTime.now());
    final id = await db.insert('empresas', empresa.toMap());
    return empresa.copyWith(id: id);
  }

  Future<void> updateEmpresa(Empresa empresa) async {
    final db = await database;
    await db.update(
      'empresas',
      {'nombre': empresa.nombre.trim()},
      where: 'id = ?',
      whereArgs: [empresa.id],
    );
  }

  Future<bool> canDeleteEmpresa(int empresaId) async {
    final db = await database;
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS total FROM rendiciones WHERE empresa_id = ?',
      [empresaId],
    );
    final count = (rows.first['total'] as num?)?.toInt() ?? 0;
    return count == 0;
  }

  Future<void> deleteEmpresa(int empresaId) async {
    final db = await database;
    await db.delete('empresas', where: 'id = ?', whereArgs: [empresaId]);
  }

  // ---------------------------------------------------------------------------
  // Rendiciones
  // ---------------------------------------------------------------------------

  static const String _rendicionesSelectSql = '''
    SELECT
      r.id,
      r.empresa_id,
      e.nombre AS empresa_nombre,
      r.fecha_desde,
      r.fecha_hasta,
      r.monto_asignado,
      r.cerrada,
      r.firma_path,
      r.creada_en,
      COALESCE(SUM(g.monto), 0) AS total_gastado,
      COUNT(g.id) AS cantidad_gastos
    FROM rendiciones r
    INNER JOIN empresas e ON e.id = r.empresa_id
    LEFT JOIN gastos g ON g.rendicion_id = r.id
  ''';

  Future<List<Rendicion>> getRendiciones() async {
    final db = await database;
    final rows = await db.rawQuery('''
      $_rendicionesSelectSql
      GROUP BY r.id
      ORDER BY r.cerrada ASC, r.fecha_desde DESC, r.id DESC
    ''');
    return rows.map(Rendicion.fromMap).toList();
  }

  Future<Rendicion?> getRendicionById(int id) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      $_rendicionesSelectSql
      WHERE r.id = ?
      GROUP BY r.id
      LIMIT 1
      ''',
      [id],
    );
    if (rows.isEmpty) return null;
    return Rendicion.fromMap(rows.first);
  }

  Future<Rendicion> createRendicion({
    required int empresaId,
    required DateTime fechaDesde,
    required DateTime fechaHasta,
    required int montoAsignado,
  }) async {
    final db = await database;
    final draft = Rendicion(
      empresaId: empresaId,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      montoAsignado: montoAsignado,
      creadaEn: DateTime.now(),
    );
    final id = await db.insert('rendiciones', draft.toMap());
    return (await getRendicionById(id))!;
  }

  Future<Rendicion> updateRendicion(Rendicion rendicion) async {
    final db = await database;
    await db.update(
      'rendiciones',
      rendicion.toMap(),
      where: 'id = ?',
      whereArgs: [rendicion.id],
    );
    return (await getRendicionById(rendicion.id!))!;
  }

  Future<void> deleteRendicion(int rendicionId) async {
    final db = await database;
    final gastos = await getGastosByRendicion(rendicionId);
    await db.delete('rendiciones', where: 'id = ?', whereArgs: [rendicionId]);
    for (final gasto in gastos) {
      if (gasto.tieneImagen) {
        final file = File(gasto.imagenPath!);
        if (await file.exists()) {
          await file.delete();
        }
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Gastos (Boletas)
  // ---------------------------------------------------------------------------

  Future<List<Gasto>> getGastosByRendicion(int rendicionId) async {
    final db = await database;
    final rows = await db.query(
      'gastos',
      where: 'rendicion_id = ?',
      whereArgs: [rendicionId],
      orderBy: 'fecha ASC, id ASC',
    );
    return rows.map(Gasto.fromMap).toList();
  }

  Future<Gasto> createGasto({
    required int rendicionId,
    required DateTime fecha,
    required String descripcion,
    required int monto,
    String? imagenPath,
  }) async {
    final db = await database;
    final gasto = Gasto(
      rendicionId: rendicionId,
      fecha: fecha,
      descripcion: descripcion.trim(),
      monto: monto,
      imagenPath: imagenPath,
      creadoEn: DateTime.now(),
    );
    final id = await db.insert('gastos', gasto.toMap());
    return gasto.copyWith(id: id);
  }

  Future<void> updateGasto(Gasto gasto) async {
    final db = await database;
    await db.update(
      'gastos',
      gasto.toMap(),
      where: 'id = ?',
      whereArgs: [gasto.id],
    );
  }

  Future<void> deleteGasto(Gasto gasto) async {
    final db = await database;
    await db.delete('gastos', where: 'id = ?', whereArgs: [gasto.id]);
    if (gasto.tieneImagen) {
      final file = File(gasto.imagenPath!);
      if (await file.exists()) {
        await file.delete();
      }
    }
  }
}
