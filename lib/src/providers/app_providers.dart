import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/image_storage_service.dart';
import '../data/database/app_database.dart';
import '../data/models/empresa.dart';
import '../data/models/gasto.dart';
import '../data/models/rendicion.dart';

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final imageStorageServiceProvider = Provider<ImageStorageService>((ref) {
  return ImageStorageService();
});

class AppBootstrapData {
  final String? nombreResponsable;
  final List<Empresa> empresas;

  const AppBootstrapData({
    required this.nombreResponsable,
    required this.empresas,
  });

  bool get requiereOnboarding =>
      nombreResponsable == null ||
      nombreResponsable!.trim().isEmpty ||
      empresas.isEmpty;
}

class ProfileNotifier extends AsyncNotifier<AppBootstrapData> {
  @override
  Future<AppBootstrapData> build() async {
    final db = ref.watch(appDatabaseProvider);
    final nombre = await db.getNombreResponsable();
    final empresas = await db.getEmpresas();
    return AppBootstrapData(
      nombreResponsable: nombre,
      empresas: empresas,
    );
  }

  Future<void> completarOnboarding({
    required String nombreResponsable,
    required List<String> nombresEmpresas,
  }) async {
    final db = ref.read(appDatabaseProvider);
    await db.setNombreResponsable(nombreResponsable);
    for (final emp in nombresEmpresas) {
      if (emp.trim().isNotEmpty) {
        await db.createEmpresa(emp);
      }
    }
    ref.invalidateSelf();
    await future;
  }

  Future<void> actualizarNombre(String nuevoNombre) async {
    final db = ref.read(appDatabaseProvider);
    await db.setNombreResponsable(nuevoNombre);
    ref.invalidateSelf();
    await future;
  }

  Future<Empresa> crearEmpresa(String nombre) async {
    final db = ref.read(appDatabaseProvider);
    final creada = await db.createEmpresa(nombre);
    ref.invalidateSelf();
    await future;
    return creada;
  }

  Future<void> renombrarEmpresa(Empresa empresa, String nuevoNombre) async {
    final db = ref.read(appDatabaseProvider);
    await db.updateEmpresa(empresa.copyWith(nombre: nuevoNombre));
    ref.invalidateSelf();
    ref.invalidate(rendicionesProvider);
    await future;
  }

  Future<bool> eliminarEmpresa(int empresaId) async {
    final db = ref.read(appDatabaseProvider);
    final puedeEliminar = await db.canDeleteEmpresa(empresaId);
    if (!puedeEliminar) return false;
    await db.deleteEmpresa(empresaId);
    ref.invalidateSelf();
    await future;
    return true;
  }
}

final profileProvider =
    AsyncNotifierProvider<ProfileNotifier, AppBootstrapData>(
  ProfileNotifier.new,
);

class RendicionesNotifier extends AsyncNotifier<List<Rendicion>> {
  @override
  Future<List<Rendicion>> build() async {
    final db = ref.watch(appDatabaseProvider);
    return db.getRendiciones();
  }

  Future<Rendicion> crearRendicion({
    required int empresaId,
    required DateTime fechaDesde,
    required DateTime fechaHasta,
    required int montoAsignado,
  }) async {
    final db = ref.read(appDatabaseProvider);
    final creada = await db.createRendicion(
      empresaId: empresaId,
      fechaDesde: fechaDesde,
      fechaHasta: fechaHasta,
      montoAsignado: montoAsignado,
    );
    ref.invalidateSelf();
    await future;
    return creada;
  }

  Future<Rendicion> actualizarRendicion(Rendicion rendicion) async {
    final db = ref.read(appDatabaseProvider);
    final actualizada = await db.updateRendicion(rendicion);
    ref.invalidateSelf();
    await future;
    return actualizada;
  }

  Future<void> cerrarRendicion({
    required Rendicion rendicion,
    String? firmaPath,
    bool limpiarFirma = false,
  }) async {
    final db = ref.read(appDatabaseProvider);
    if (firmaPath != null && firmaPath.trim().isNotEmpty) {
      await db.setFirmaGuardadaPath(firmaPath);
    }
    await db.updateRendicion(
      rendicion.copyWith(
        cerrada: true,
        firmaPath: firmaPath,
        clearFirma: limpiarFirma,
      ),
    );
    ref.invalidateSelf();
    await future;
  }

  Future<void> reabrirRendicion(Rendicion rendicion) async {
    final db = ref.read(appDatabaseProvider);
    await db.updateRendicion(rendicion.copyWith(cerrada: false));
    ref.invalidateSelf();
    await future;
  }

  Future<void> eliminarRendicion(int rendicionId) async {
    final db = ref.read(appDatabaseProvider);
    await db.deleteRendicion(rendicionId);
    ref.invalidateSelf();
    await future;
  }
}

final rendicionesProvider =
    AsyncNotifierProvider<RendicionesNotifier, List<Rendicion>>(
  RendicionesNotifier.new,
);

final gastosPorRendicionProvider =
    FutureProvider.family<List<Gasto>, int>((ref, rendicionId) async {
  final db = ref.watch(appDatabaseProvider);
  return db.getGastosByRendicion(rendicionId);
});
