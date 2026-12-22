import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';
import '../../providers/app_providers.dart';
import '../../services/export/report_export_service.dart';

class ExportSheet extends ConsumerStatefulWidget {
  final Rendicion rendicion;
  final List<Gasto> gastos;
  final String nombreResponsable;

  const ExportSheet({
    super.key,
    required this.rendicion,
    required this.gastos,
    required this.nombreResponsable,
  });

  @override
  ConsumerState<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends ConsumerState<ExportSheet> {
  final ReportExportService _exportService = ReportExportService();
  FormatoRespaldoBoletas _formato = FormatoRespaldoBoletas.pdf;
  bool _incluirMontoEnBoleta = true;
  bool _exportando = false;
  GeneratedReportsResult? _ultimoResultado;

  @override
  void initState() {
    super.initState();
    _cargarPreferencia();
  }

  Future<void> _cargarPreferencia() async {
    final db = ref.read(appDatabaseProvider);
    final code = await db.getFormatoRespaldoPreferido();
    if (mounted) {
      setState(() {
        _formato = FormatoRespaldoBoletas.fromCode(code);
      });
    }
  }

  Future<void> _cambiarFormato(FormatoRespaldoBoletas nuevo) async {
    setState(() => _formato = nuevo);
    await ref
        .read(appDatabaseProvider)
        .setFormatoRespaldoPreferido(nuevo.code);
  }

  Future<void> _generarYCompartir() async {
    setState(() => _exportando = true);
    try {
      final result = await _exportService.generateReports(
        nombreResponsable: widget.nombreResponsable,
        rendicion: widget.rendicion,
        gastos: widget.gastos,
        formatoRespaldo: _formato,
        incluirMontoEnBoleta: _incluirMontoEnBoleta,
      );

      if (mounted) {
        setState(() => _ultimoResultado = result);
      }

      await _exportService.shareReports(
        reports: result,
        rendicion: widget.rendicion,
        nombreResponsable: widget.nombreResponsable,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al generar informe: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _exportando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Exportar informe',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  iconSize: 28,
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Se generará la planilla Excel (.xlsx) con tus 3 columnas y autosuma, junto con el documento de respaldo de boletas.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
            ),
            const SizedBox(height: 18),
            Text(
              '¿En qué formato prefieres el respaldo de boletas?',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            _FormatOptionCard(
              selected: _formato == FormatoRespaldoBoletas.pdf,
              icon: Icons.picture_as_pdf_rounded,
              title: 'Excel + PDF (.pdf)',
              subtitle:
                  'Ideal para enviar listo sin que se muevan las imágenes.',
              onTap: () => _cambiarFormato(FormatoRespaldoBoletas.pdf),
            ),
            const SizedBox(height: 8),
            _FormatOptionCard(
              selected: _formato == FormatoRespaldoBoletas.word,
              icon: Icons.description_rounded,
              title: 'Excel + Word (.docx)',
              subtitle:
                  'Editable en Microsoft Word, con fecha, descripción y salto de hoja.',
              onTap: () => _cambiarFormato(FormatoRespaldoBoletas.word),
            ),
            const SizedBox(height: 8),
            _FormatOptionCard(
              selected: _formato == FormatoRespaldoBoletas.ambos,
              icon: Icons.folder_copy_rounded,
              title: 'Todos (Excel + PDF + Word)',
              subtitle: 'Genera ambos respaldos junto a la planilla Excel.',
              onTap: () => _cambiarFormato(FormatoRespaldoBoletas.ambos),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mostrar el monto junto a cada boleta'),
              subtitle: const Text(
                'Además de la fecha y la descripción encima de la imagen',
              ),
              value: _incluirMontoEnBoleta,
              onChanged: (val) {
                setState(() => _incluirMontoEnBoleta = val);
              },
            ),
            if (_ultimoResultado != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.check_circle_rounded,
                          size: 18,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'Archivos generados correctamente:',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final file in _ultimoResultado!.allFiles)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '• ${file.uri.pathSegments.last}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _exportando ? null : _generarYCompartir,
              icon: _exportando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.ios_share_rounded),
              label: Text(
                _exportando
                    ? 'Generando archivos...'
                    : 'Generar y compartir (${AppFormatters.formatClp(widget.rendicion.totalGastado)})',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormatOptionCard extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _FormatOptionCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: selected
              ? colorScheme.primaryContainer.withValues(alpha: 0.45)
              : colorScheme.surface,
          border: Border.all(
            color: selected ? colorScheme.primary : colorScheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
