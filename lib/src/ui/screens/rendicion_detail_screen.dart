import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';
import '../../providers/app_providers.dart';
import 'export_sheet.dart';
import 'firma_canvas_screen.dart';
import 'gasto_form_screen.dart';
import 'nueva_rendicion_sheet.dart';

class RendicionDetailScreen extends ConsumerWidget {
  final int rendicionId;

  const RendicionDetailScreen({
    super.key,
    required this.rendicionId,
  });

  Future<void> _abrirFormularioGasto(
    BuildContext context,
    Rendicion rendicion, {
    Gasto? existente,
  }) async {
    await Navigator.of(context).push(
      MaterialPageRoute<bool>(
        builder: (_) => GastoFormScreen(
          rendicion: rendicion,
          existente: existente,
        ),
      ),
    );
  }

  Future<void> _abrirExportacion(
    BuildContext context,
    WidgetRef ref,
    Rendicion rendicion,
    List<Gasto> gastos,
  ) async {
    final profile = ref.read(profileProvider).value;
    final responsable = profile?.nombreResponsable ?? 'Responsable';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => ExportSheet(
        rendicion: rendicion,
        gastos: gastos,
        nombreResponsable: responsable,
      ),
    );
  }

  Future<void> _abrirLienzoFirmaYCerrar(
    BuildContext context,
    WidgetRef ref,
    Rendicion rendicion,
  ) async {
    final profile = ref.read(profileProvider).value;
    final responsable = profile?.nombreResponsable ?? 'Responsable';

    final cerrada = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => FirmaCanvasScreen(
          rendicion: rendicion,
          nombreResponsable: responsable,
        ),
      ),
    );

    if (cerrada == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Rendición cerrada. Ya puedes exportar el Excel con tu firma.',
          ),
        ),
      );
    }
  }

  Future<void> _editarRendicion(
    BuildContext context,
    Rendicion rendicion,
  ) async {
    await showModalBottomSheet<Rendicion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => NuevaRendicionSheet(existente: rendicion),
    );
  }

  Future<void> _confirmarEliminarGasto(
    BuildContext context,
    WidgetRef ref,
    Gasto gasto,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar boleta'),
        content: Text(
          '¿Seguro que deseas eliminar "${gasto.descripcion}" por ${AppFormatters.formatClp(gasto.monto)}?',
          style: const TextStyle(fontSize: 17),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sí, eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    await ref.read(appDatabaseProvider).deleteGasto(gasto);
    ref.invalidate(gastosPorRendicionProvider(rendicionId));
    ref.invalidate(rendicionesProvider);
  }

  Future<void> _confirmarEliminarRendicion(
    BuildContext context,
    WidgetRef ref,
    Rendicion rendicion,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar rendición completa'),
        content: Text(
          'Se borrará la rendición de "${rendicion.empresaNombre}" y todas sus boletas guardadas. Esta acción no se puede deshacer.',
          style: const TextStyle(fontSize: 17),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar todo'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    await ref
        .read(rendicionesProvider.notifier)
        .eliminarRendicion(rendicion.id!);
    if (context.mounted) {
      Navigator.of(context).pop();
    }
  }

  void _verImagenCompleta(BuildContext context, Gasto gasto) {
    if (!gasto.tieneImagen || !File(gasto.imagenPath!).existsSync()) return;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.5,
                child: Image.file(File(gasto.imagenPath!)),
              ),
            ),
            Positioned(
              top: 16,
              left: 16,
              right: 16,
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${AppFormatters.formatDate(gasto.fecha)} • ${gasto.descripcion}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                      label: const Text('Cerrar'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rendicionesAsync = ref.watch(rendicionesProvider);
    final gastosAsync = ref.watch(gastosPorRendicionProvider(rendicionId));

    return rendicionesAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (err, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Error: $err')),
      ),
      data: (rendiciones) {
        final rendicion =
            rendiciones.where((r) => r.id == rendicionId).firstOrNull;
        if (rendicion == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const Center(child: Text('Rendición no encontrada.')),
          );
        }

        final gastos = gastosAsync.value ?? const <Gasto>[];

        return Scaffold(
          appBar: AppBar(
            title: Text(
              rendicion.empresaNombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
            children: [
              _SummaryAndActionsCard(
                rendicion: rendicion,
                onAddBoletaTap: rendicion.cerrada
                    ? null
                    : () => _abrirFormularioGasto(context, rendicion),
                onExportTap: () =>
                    _abrirExportacion(context, ref, rendicion, gastos),
                onFirmarYCerrarTap: () =>
                    _abrirLienzoFirmaYCerrar(context, ref, rendicion),
                onReabrirTap: () async {
                  await ref
                      .read(rendicionesProvider.notifier)
                      .reabrirRendicion(rendicion);
                },
                onEditarTap: () => _editarRendicion(context, rendicion),
                onEliminarTap: () =>
                    _confirmarEliminarRendicion(context, ref, rendicion),
              ),
              const SizedBox(height: 18),
              Text(
                'Boletas registradas (${gastos.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              gastosAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Text('Error cargando boletas: $err'),
                data: (items) {
                  if (items.isEmpty) {
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_outlined,
                              size: 56,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Aún no hay boletas en este período',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Toca el botón "Agregar boleta" para sacar una foto y anotar fecha, descripción y monto.',
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: List.generate(items.length, (index) {
                      final gasto = items[index];
                      final fueraDeFecha = AppFormatters.isOutOfRange(
                        gasto.fecha,
                        rendicion.fechaDesde,
                        rendicion.fechaHasta,
                      );
                      final tieneFoto = gasto.tieneImagen &&
                          File(gasto.imagenPath!).existsSync();

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: rendicion.cerrada
                              ? null
                              : () => _abrirFormularioGasto(
                                    context,
                                    rendicion,
                                    existente: gasto,
                                  ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    GestureDetector(
                                      onTap: tieneFoto
                                          ? () => _verImagenCompleta(
                                                context,
                                                gasto,
                                              )
                                          : null,
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surfaceContainerHighest,
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: tieneFoto
                                            ? Image.file(
                                                File(gasto.imagenPath!),
                                                fit: BoxFit.cover,
                                              )
                                            : Icon(
                                                Icons
                                                    .image_not_supported_outlined,
                                                size: 28,
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                'Boleta #${index + 1} • ${AppFormatters.formatDate(gasto.fecha)}',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium,
                                              ),
                                              if (fueraDeFecha)
                                                Icon(
                                                  Icons.warning_amber_rounded,
                                                  size: 18,
                                                  color: Colors.amber.shade800,
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            gasto.descripcion,
                                            style: const TextStyle(
                                              fontSize: 17.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            AppFormatters.formatClp(
                                              gasto.monto,
                                            ),
                                            style: TextStyle(
                                              fontSize: 18.5,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (!rendicion.cerrada) ...[
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(0, 48),
                                          ),
                                          onPressed: () =>
                                              _abrirFormularioGasto(
                                            context,
                                            rendicion,
                                            existente: gasto,
                                          ),
                                          icon: const Icon(Icons.edit_outlined),
                                          label: const Text('Editar'),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          style: OutlinedButton.styleFrom(
                                            minimumSize: const Size(0, 48),
                                            foregroundColor:
                                                Colors.red.shade700,
                                          ),
                                          onPressed: () =>
                                              _confirmarEliminarGasto(
                                            context,
                                            ref,
                                            gasto,
                                          ),
                                          icon: const Icon(
                                            Icons.delete_outline_rounded,
                                          ),
                                          label: const Text('Borrar'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ],
          ),
          floatingActionButton: rendicion.cerrada
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _abrirFormularioGasto(context, rendicion),
                  icon: const Icon(Icons.add_a_photo_rounded, size: 26),
                  label: const Text('Agregar boleta'),
                ),
        );
      },
    );
  }
}

class _SummaryAndActionsCard extends StatelessWidget {
  final Rendicion rendicion;
  final VoidCallback? onAddBoletaTap;
  final VoidCallback onExportTap;
  final VoidCallback onFirmarYCerrarTap;
  final VoidCallback onReabrirTap;
  final VoidCallback onEditarTap;
  final VoidCallback onEliminarTap;

  const _SummaryAndActionsCard({
    required this.rendicion,
    required this.onAddBoletaTap,
    required this.onExportTap,
    required this.onFirmarYCerrarTap,
    required this.onReabrirTap,
    required this.onEditarTap,
    required this.onEliminarTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final saldo = rendicion.saldoDisponible;
    final excedido = saldo < 0;
    final tieneFirma =
        rendicion.tieneFirma && File(rendicion.firmaPath!).existsSync();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  'Período: ${AppFormatters.formatDateRange(rendicion.fechaDesde, rendicion.fechaHasta)}',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: rendicion.cerrada
                        ? colorScheme.secondaryContainer
                        : colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    rendicion.cerrada
                        ? (tieneFirma
                            ? 'Cerrada y Firmada ✓'
                            : 'Cerrada (sin firma digital)')
                        : 'En curso',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: rendicion.cerrada
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.4,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  _AmountRow(
                    label: 'Monto entregado:',
                    value: AppFormatters.formatClp(rendicion.montoAsignado),
                  ),
                  const SizedBox(height: 8),
                  _AmountRow(
                    label: 'Total gastado:',
                    value: AppFormatters.formatClp(rendicion.totalGastado),
                    valueColor: colorScheme.primary,
                  ),
                  const Divider(height: 18),
                  _AmountRow(
                    label: excedido ? 'Monto excedido:' : 'Saldo disponible:',
                    value: AppFormatters.formatClp(saldo.abs()),
                    valueColor:
                        excedido ? Colors.red.shade700 : Colors.teal.shade800,
                    isTotal: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 10,
                value: rendicion.porcentajeUsado,
                color: excedido ? Colors.red.shade600 : colorScheme.primary,
              ),
            ),
            if (tieneFirma) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                ),
                child: Row(
                  children: [
                    Icon(Icons.draw_rounded, color: colorScheme.primary),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'Firma lista en el Excel',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    SizedBox(
                      height: 38,
                      width: 90,
                      child: Image.file(
                        File(rendicion.firmaPath!),
                        fit: BoxFit.contain,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),

            // Botones grandes y siempre visibles (sin menú oculto de 3 puntos)
            FilledButton.icon(
              onPressed: onExportTap,
              icon: const Icon(Icons.ios_share_rounded),
              label: const Text('Exportar Excel y Boletas'),
            ),
            const SizedBox(height: 10),

            if (!rendicion.cerrada)
              FilledButton.tonalIcon(
                onPressed: onFirmarYCerrarTap,
                icon: const Icon(Icons.draw_rounded),
                label: const Text('Firmar y Cerrar Rendición'),
              )
            else ...[
              FilledButton.tonalIcon(
                onPressed: onFirmarYCerrarTap,
                icon: const Icon(Icons.draw_rounded),
                label: Text(
                  tieneFirma ? 'Cambiar Firma Digital' : 'Agregar Firma Digital',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: onReabrirTap,
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Reabrir Rendición para Editar'),
              ),
            ],

            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onEditarTap,
              icon: const Icon(Icons.edit_calendar_rounded),
              label: const Text('Editar fechas o monto entregado'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade700,
                side: BorderSide(color: Colors.red.shade300),
              ),
              onPressed: onEliminarTap,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Eliminar esta rendición'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isTotal;

  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isTotal = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: isTotal ? 17 : 16,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w600,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isTotal ? 19.5 : 17.5,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
