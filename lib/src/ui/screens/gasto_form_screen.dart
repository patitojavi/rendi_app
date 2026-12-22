import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';
import '../../providers/app_providers.dart';

class GastoFormScreen extends ConsumerStatefulWidget {
  final Rendicion rendicion;
  final Gasto? existente;

  const GastoFormScreen({
    super.key,
    required this.rendicion,
    this.existente,
  });

  @override
  ConsumerState<GastoFormScreen> createState() => _GastoFormScreenState();
}

class _GastoFormScreenState extends ConsumerState<GastoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _descripcionController = TextEditingController();
  final _montoController = TextEditingController();

  late DateTime _fecha;
  String? _imagenPath;
  bool _procesandoImagen = false;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final existente = widget.existente;
    if (existente != null) {
      _fecha = AppFormatters.dateOnly(existente.fecha);
      _descripcionController.text = existente.descripcion;
      _montoController.text = AppFormatters.formatThousands(existente.monto);
      _imagenPath = existente.imagenPath;
    } else {
      final today = AppFormatters.dateOnly(DateTime.now());
      if (AppFormatters.isOutOfRange(
        today,
        widget.rendicion.fechaDesde,
        widget.rendicion.fechaHasta,
      )) {
        _fecha = AppFormatters.dateOnly(widget.rendicion.fechaDesde);
      } else {
        _fecha = today;
      }
    }
  }

  @override
  void dispose() {
    _descripcionController.dispose();
    _montoController.dispose();
    super.dispose();
  }

  Future<void> _capturarImagen(ImageSource source) async {
    final primaryColor = Theme.of(context).colorScheme.primary;
    setState(() => _procesandoImagen = true);
    try {
      final savedPath = await ref
          .read(imageStorageServiceProvider)
          .pickCropAndStore(source: source, primaryColor: primaryColor);
      if (savedPath != null && mounted) {
        setState(() => _imagenPath = savedPath);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo obtener la imagen: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _procesandoImagen = false);
      }
    }
  }

  Future<void> _elegirFecha() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _fecha,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'CL'),
    );
    if (picked != null) {
      setState(() => _fecha = AppFormatters.dateOnly(picked));
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final monto = AppFormatters.parseClp(_montoController.text) ?? 0;
    final descripcion = _descripcionController.text.trim();

    setState(() => _guardando = true);
    try {
      final db = ref.read(appDatabaseProvider);
      if (widget.existente == null) {
        await db.createGasto(
          rendicionId: widget.rendicion.id!,
          fecha: _fecha,
          descripcion: descripcion,
          monto: monto,
          imagenPath: _imagenPath,
        );
      } else {
        await db.updateGasto(
          widget.existente!.copyWith(
            fecha: _fecha,
            descripcion: descripcion,
            monto: monto,
            imagenPath: _imagenPath,
            clearImagen: _imagenPath == null,
          ),
        );
      }

      ref.invalidate(gastosPorRendicionProvider(widget.rendicion.id!));
      ref.invalidate(rendicionesProvider);

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final fueraDeRango = AppFormatters.isOutOfRange(
      _fecha,
      widget.rendicion.fechaDesde,
      widget.rendicion.fechaHasta,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.existente == null ? 'Agregar boleta' : 'Editar boleta',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tarjeta de foto de respaldo
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Foto de la boleta (respaldo)',
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        if (_procesandoImagen)
                          const SizedBox(
                            height: 180,
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_imagenPath != null &&
                            File(_imagenPath!).existsSync())
                          Stack(
                            alignment: Alignment.topRight,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.file(
                                  File(_imagenPath!),
                                  height: 240,
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: IconButton.filledTonal(
                                  tooltip: 'Quitar foto',
                                  onPressed: () {
                                    setState(() => _imagenPath = null);
                                  },
                                  icon: const Icon(Icons.delete_outline_rounded),
                                ),
                              ),
                            ],
                          )
                        else
                          Container(
                            height: 150,
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: colorScheme.outlineVariant,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 40,
                                  color: colorScheme.primary,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Toma una foto o súbela desde la galería',
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: _procesandoImagen
                                    ? null
                                    : () => _capturarImagen(ImageSource.camera),
                                icon: const Icon(Icons.camera_alt_rounded),
                                label: const Text('Cámara'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _procesandoImagen
                                    ? null
                                    : () =>
                                        _capturarImagen(ImageSource.gallery),
                                icon: const Icon(Icons.photo_library_outlined),
                                label: const Text('Galería'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Selector de fecha
                InkWell(
                  onTap: _elegirFecha,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      labelText: 'Fecha de compra',
                      prefixIcon: Icon(Icons.calendar_today_rounded),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          AppFormatters.formatDate(_fecha),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Text(
                          'Cambiar fecha',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (fueraDeRango) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.amber.shade400),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.amber.shade900,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Esta fecha está fuera del período de la rendición (${AppFormatters.formatDateRange(widget.rendicion.fechaDesde, widget.rendicion.fechaHasta)}).',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Descripción
                TextFormField(
                  controller: _descripcionController,
                  style: const TextStyle(fontSize: 17.5),
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  minLines: 1,
                  decoration: const InputDecoration(
                    labelText: 'Detalle / Descripción',
                    hintText: 'Ej: Combustible camioneta / Artículos de aseo',
                    prefixIcon: Icon(Icons.notes_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Escribe una breve descripción de la compra';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Monto
                TextFormField(
                  controller: _montoController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    ClpThousandsFormatter(),
                  ],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Monto gastado',
                    prefixText: '\$ ',
                    prefixIcon: Icon(Icons.attach_money_rounded),
                    hintText: 'Ej: 15.990',
                  ),
                  validator: (value) {
                    final parsed = AppFormatters.parseClp(value ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Ingresa el monto de la boleta';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                FilledButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(
                    widget.existente == null
                        ? 'Guardar boleta'
                        : 'Actualizar boleta',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
