import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/models/rendicion.dart';
import '../../providers/app_providers.dart';

class FirmaCanvasScreen extends ConsumerStatefulWidget {
  final Rendicion rendicion;
  final String nombreResponsable;

  const FirmaCanvasScreen({
    super.key,
    required this.rendicion,
    required this.nombreResponsable,
  });

  @override
  ConsumerState<FirmaCanvasScreen> createState() => _FirmaCanvasScreenState();
}

class _FirmaCanvasScreenState extends ConsumerState<FirmaCanvasScreen> {
  final List<List<Offset>> _trazos = [];
  final GlobalKey _canvasKey = GlobalKey();
  String? _firmaGuardadaAnterior;
  bool _guardando = false;
  bool _giradoDerecha = false;

  @override
  void initState() {
    super.initState();
    // Ponemos la pantalla automáticamente en horizontal para que use todo el ancho del teléfono
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _cargarFirmaAnterior();
  }

  @override
  void dispose() {
    // Al salir, devolvemos la aplicación a modo vertical normal
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
    super.dispose();
  }

  Future<void> _cargarFirmaAnterior() async {
    final anterior =
        await ref.read(appDatabaseProvider).getFirmaGuardadaPath();
    if (mounted) {
      setState(() => _firmaGuardadaAnterior = anterior);
    }
  }

  void _invertirGiroHorizontal() {
    setState(() => _giradoDerecha = !_giradoDerecha);
    SystemChrome.setPreferredOrientations([
      _giradoDerecha
          ? DeviceOrientation.landscapeRight
          : DeviceOrientation.landscapeLeft,
    ]);
  }

  bool get _tieneTrazos => _trazos.any((t) => t.length > 1);

  void _limpiar() {
    setState(_trazos.clear);
  }

  Future<String> _exportarFirmaPng() async {
    double minX = double.infinity;
    double minY = double.infinity;
    double maxX = -double.infinity;
    double maxY = -double.infinity;

    for (final trazo in _trazos) {
      if (trazo.length < 2) continue;
      for (final pt in trazo) {
        if (pt.dx < minX) minX = pt.dx;
        if (pt.dy < minY) minY = pt.dy;
        if (pt.dx > maxX) maxX = pt.dx;
        if (pt.dy > maxY) maxY = pt.dy;
      }
    }

    if (!minX.isFinite || !minY.isFinite) {
      minX = 0;
      minY = 0;
      maxX = 400;
      maxY = 160;
    }

    const double pad = 16.0;
    final double logicalW = math.max(120.0, (maxX - minX) + pad * 2);
    final double logicalH = math.max(50.0, (maxY - minY) + pad * 2);

    const double scale = 2.5;
    final int outWidth = (logicalW * scale).round();
    final int outHeight = (logicalH * scale).round();

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(scale, scale);
    canvas.translate(-minX + pad, -minY + pad);

    final paint = Paint()
      ..color = const Color(0xFF0B2545)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.8
      ..style = PaintingStyle.stroke;

    for (final trazo in _trazos) {
      if (trazo.length < 2) continue;
      final path = Path()..moveTo(trazo.first.dx, trazo.first.dy);
      for (int i = 1; i < trazo.length; i++) {
        path.lineTo(trazo[i].dx, trazo[i].dy);
      }
      canvas.drawPath(path, paint);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(outWidth, outHeight);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (byteData == null) {
      throw StateError('No se pudo procesar la firma.');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final firmasDir = Directory(p.join(docsDir.path, 'firmas'));
    if (!await firmasDir.exists()) {
      await firmasDir.create(recursive: true);
    }

    final filePath = p.join(
      firmasDir.path,
      'firma_${DateTime.now().millisecondsSinceEpoch}.png',
    );
    await File(filePath).writeAsBytes(
      byteData.buffer.asUint8List(),
      flush: true,
    );
    return filePath;
  }

  Future<void> _guardarFirmaYCerrar() async {
    if (!_tieneTrazos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Dibuja tu firma en el espacio blanco antes de guardar.'),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      final firmaPath = await _exportarFirmaPng();
      await ref.read(rendicionesProvider.notifier).cerrarRendicion(
            rendicion: widget.rendicion,
            firmaPath: firmaPath,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  Future<void> _usarFirmaAnteriorYCerrar() async {
    if (_firmaGuardadaAnterior == null) return;
    setState(() => _guardando = true);
    try {
      await ref.read(rendicionesProvider.notifier).cerrarRendicion(
            rendicion: widget.rendicion,
            firmaPath: _firmaGuardadaAnterior,
          );
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  Future<void> _cerrarSinFirmaDigital() async {
    setState(() => _guardando = true);
    try {
      await ref.read(rendicionesProvider.notifier).cerrarRendicion(
            rendicion: widget.rendicion,
            limpiarFirma: true,
          );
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

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Área principal izquierda: Lienzo gigante a pantalla completa horizontal
              Expanded(
                flex: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton.filledTonal(
                          tooltip: 'Volver',
                          onPressed: _guardando
                              ? null
                              : () => Navigator.of(context).pop(false),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Firma con tu dedo (${widget.nombreResponsable})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: _invertirGiroHorizontal,
                          icon: const Icon(
                            Icons.screen_rotation_rounded,
                            size: 20,
                          ),
                          label: const Text('Girar'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: Container(
                        key: _canvasKey,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: colorScheme.primary,
                            width: 2.5,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          children: [
                            Positioned(
                              left: 40,
                              right: 40,
                              bottom: 36,
                              child: Column(
                                children: [
                                  Container(
                                    height: 1.5,
                                    color: Colors.grey.shade300,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.nombreResponsable,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade500,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!_tieneTrazos)
                              Center(
                                child: Text(
                                  'Dibuja tu firma aquí usando todo el ancho',
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: Colors.grey.shade400,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (details) {
                                setState(() {
                                  _trazos.add([details.localPosition]);
                                });
                              },
                              onPanUpdate: (details) {
                                setState(() {
                                  if (_trazos.isNotEmpty) {
                                    _trazos.last.add(details.localPosition);
                                  }
                                });
                              },
                              child: CustomPaint(
                                size: Size.infinite,
                                painter: _SignaturePainter(trazos: _trazos),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),

              // Panel derecho con botones grandes y claros
              SizedBox(
                width: 235,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 58),
                        ),
                        onPressed: _guardando ? null : _guardarFirmaYCerrar,
                        icon: const Icon(Icons.check_circle_rounded),
                        label: const Text('Guardar Firma'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 54),
                        ),
                        onPressed: _guardando ? null : _limpiar,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Borrar trazo'),
                      ),
                      if (_firmaGuardadaAnterior != null) ...[
                        const SizedBox(height: 10),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 54),
                          ),
                          onPressed:
                              _guardando ? null : _usarFirmaAnteriorYCerrar,
                          icon: const Icon(Icons.history_edu_rounded),
                          label: const Text('Usar anterior'),
                        ),
                      ],
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 54),
                        ),
                        onPressed: _guardando ? null : _cerrarSinFirmaDigital,
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('Cerrar sin firma'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  final List<List<Offset>> trazos;

  const _SignaturePainter({required this.trazos});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF0B2545)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.8
      ..style = PaintingStyle.stroke;

    for (final trazo in trazos) {
      if (trazo.length < 2) continue;
      final path = Path()..moveTo(trazo.first.dx, trazo.first.dy);
      for (int i = 1; i < trazo.length; i++) {
        path.lineTo(trazo[i].dx, trazo[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}
