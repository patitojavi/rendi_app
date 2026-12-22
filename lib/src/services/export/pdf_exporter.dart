import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';

class PdfExporter {
  /// Normaliza signos de puntuación fuera de Latin-1 para evitar glifos faltantes
  /// con las fuentes estándar integradas en PDF (Helvetica WinAnsi).
  String _pdfSafe(String text) {
    return text
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('•', '-')
        .replaceAll(RegExp(r'[^\x09\x0A\x0D\x20-\xFF]'), '');
  }
  /// Genera un PDF con respaldo de boletas:
  /// - Encabezado de la rendición en la primera página
  /// - Una boleta por página (Fecha, Descripción, Monto opcional e Imagen)
  ///   con salto automático hacia la siguiente boleta.
  Future<File> generate({
    required Directory outputDir,
    required String baseFileName,
    required String nombreResponsable,
    required Rendicion rendicion,
    required List<Gasto> gastos,
    bool incluirMontoEnBoleta = true,
  }) async {
    final doc = pw.Document(
      title: 'Respaldo Boletas - ${rendicion.empresaNombre}',
      author: nombreResponsable,
    );

    final tealDark = PdfColor.fromHex('#0F766E');
    final slateBorder = PdfColor.fromHex('#CBD5E1');
    final slateBg = PdfColor.fromHex('#F8FAFC');
    final textDark = PdfColor.fromHex('#0F172A');
    final textMuted = PdfColor.fromHex('#475569');

    pw.Widget buildSummaryBanner() {
      return pw.Container(
        padding: const pw.EdgeInsets.all(12),
        margin: const pw.EdgeInsets.only(bottom: 12),
        decoration: pw.BoxDecoration(
          color: slateBg,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          border: pw.Border.all(color: slateBorder, width: 0.8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              _pdfSafe(
                'RESPALDO DE BOLETAS - ${rendicion.empresaNombre.toUpperCase()}',
              ),
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: tealDark,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  _pdfSafe('Responsable: $nombreResponsable'),
                  style: pw.TextStyle(fontSize: 10, color: textDark),
                ),
                pw.Text(
                  'Período: ${AppFormatters.formatDateRange(rendicion.fechaDesde, rendicion.fechaHasta)}',
                  style: pw.TextStyle(fontSize: 10, color: textDark),
                ),
              ],
            ),
            pw.SizedBox(height: 3),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Monto entregado: ${AppFormatters.formatClp(rendicion.montoAsignado)}',
                  style: pw.TextStyle(fontSize: 10, color: textMuted),
                ),
                pw.Text(
                  'Total rendido: ${AppFormatters.formatClp(rendicion.totalGastado)} (${gastos.length} boletas)',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: textDark,
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (gastos.isEmpty) {
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              buildSummaryBanner(),
              pw.SizedBox(height: 40),
              pw.Center(
                child: pw.Text(
                  'No hay boletas registradas en esta rendición.',
                  style: pw.TextStyle(fontSize: 12, color: textMuted),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      for (int i = 0; i < gastos.length; i++) {
        final gasto = gastos[i];
        pw.MemoryImage? receiptImage;

        if (gasto.tieneImagen) {
          final imgFile = File(gasto.imagenPath!);
          if (await imgFile.exists()) {
            final bytes = await imgFile.readAsBytes();
            receiptImage = pw.MemoryImage(bytes);
          }
        }

        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(28),
            build: (context) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                if (i == 0) buildSummaryBanner(),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: slateBorder, width: 0.8),
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(6),
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            'Fecha: ${AppFormatters.formatDate(gasto.fecha)}',
                            style: pw.TextStyle(
                              fontSize: 12,
                              fontWeight: pw.FontWeight.bold,
                              color: textDark,
                            ),
                          ),
                          pw.Text(
                            'Comprobante #${i + 1} de ${gastos.length}',
                            style: pw.TextStyle(fontSize: 10, color: textMuted),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        _pdfSafe('Descripción: ${gasto.descripcion}'),
                        style: pw.TextStyle(fontSize: 11, color: textDark),
                      ),
                      if (incluirMontoEnBoleta) ...[
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Monto: ${AppFormatters.formatClp(gasto.monto)}',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: tealDark,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),
                pw.Expanded(
                  child: pw.Container(
                    alignment: pw.Alignment.center,
                    padding: const pw.EdgeInsets.all(8),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: slateBorder, width: 0.6),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(6),
                      ),
                    ),
                    child: receiptImage != null
                        ? pw.Image(receiptImage, fit: pw.BoxFit.contain)
                        : pw.Text(
                            'Sin imagen adjunta para este gasto',
                            style: pw.TextStyle(fontSize: 11, color: textMuted),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }

    final file = File(p.join(outputDir.path, '$baseFileName - Boletas.pdf'));
    await file.writeAsBytes(await doc.save(), flush: true);
    return file;
  }
}
