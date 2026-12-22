import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';
import 'excel_exporter.dart';
import 'pdf_exporter.dart';
import 'word_exporter.dart';

enum FormatoRespaldoBoletas {
  pdf,
  word,
  ambos;

  static FormatoRespaldoBoletas fromCode(String code) {
    switch (code) {
      case 'word':
        return FormatoRespaldoBoletas.word;
      case 'ambos':
        return FormatoRespaldoBoletas.ambos;
      case 'pdf':
      default:
        return FormatoRespaldoBoletas.pdf;
    }
  }

  String get code {
    switch (this) {
      case FormatoRespaldoBoletas.pdf:
        return 'pdf';
      case FormatoRespaldoBoletas.word:
        return 'word';
      case FormatoRespaldoBoletas.ambos:
        return 'ambos';
    }
  }
}

class GeneratedReportsResult {
  final File excelFile;
  final File? pdfFile;
  final File? wordFile;

  const GeneratedReportsResult({
    required this.excelFile,
    this.pdfFile,
    this.wordFile,
  });

  List<File> get allFiles => [
        excelFile,
        ?pdfFile,
        ?wordFile,
      ];
}

class ReportExportService {
  final ExcelExporter _excelExporter = ExcelExporter();
  final PdfExporter _pdfExporter = PdfExporter();
  final WordExporter _wordExporter = WordExporter();

  Future<GeneratedReportsResult> generateReports({
    required String nombreResponsable,
    required Rendicion rendicion,
    required List<Gasto> gastos,
    required FormatoRespaldoBoletas formatoRespaldo,
    bool incluirMontoEnBoleta = true,
    Directory? customOutputDir,
  }) async {
    final baseDir = customOutputDir ?? await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(baseDir.path, 'exportaciones'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }

    final baseName = AppFormatters.buildSafeFileName(
      empresa: rendicion.empresaNombre,
      desde: rendicion.fechaDesde,
      hasta: rendicion.fechaHasta,
    );

    final excelFile = await _excelExporter.generate(
      outputDir: exportDir,
      baseFileName: baseName,
      nombreResponsable: nombreResponsable,
      rendicion: rendicion,
      gastos: gastos,
    );

    File? pdfFile;
    File? wordFile;

    if (formatoRespaldo == FormatoRespaldoBoletas.pdf ||
        formatoRespaldo == FormatoRespaldoBoletas.ambos) {
      pdfFile = await _pdfExporter.generate(
        outputDir: exportDir,
        baseFileName: baseName,
        nombreResponsable: nombreResponsable,
        rendicion: rendicion,
        gastos: gastos,
        incluirMontoEnBoleta: incluirMontoEnBoleta,
      );
    }

    if (formatoRespaldo == FormatoRespaldoBoletas.word ||
        formatoRespaldo == FormatoRespaldoBoletas.ambos) {
      wordFile = await _wordExporter.generate(
        outputDir: exportDir,
        baseFileName: baseName,
        nombreResponsable: nombreResponsable,
        rendicion: rendicion,
        gastos: gastos,
        incluirMontoEnBoleta: incluirMontoEnBoleta,
      );
    }

    return GeneratedReportsResult(
      excelFile: excelFile,
      pdfFile: pdfFile,
      wordFile: wordFile,
    );
  }

  Future<void> shareReports({
    required GeneratedReportsResult reports,
    required Rendicion rendicion,
    required String nombreResponsable,
  }) async {
    final xFiles = reports.allFiles.map((f) => XFile(f.path)).toList();
    final periodo = AppFormatters.formatDateRange(
      rendicion.fechaDesde,
      rendicion.fechaHasta,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: xFiles,
        subject: 'Rendición ${rendicion.empresaNombre} ($periodo)',
        text:
            'Rendición de caja chica - ${rendicion.empresaNombre}\nResponsable: $nombreResponsable\nPeríodo: $periodo\nTotal rendido: ${AppFormatters.formatClp(rendicion.totalGastado)}',
      ),
    );
  }
}
