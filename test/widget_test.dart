import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:rendi_app/src/app.dart';
import 'package:rendi_app/src/data/database/app_database.dart';
import 'package:rendi_app/src/providers/app_providers.dart';
import 'package:rendi_app/src/services/export/report_export_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
      'Base de datos, nombres en español y firma digital incrustada en Excel (.xlsx)',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('rendi_app_test_');
    final db = AppDatabase(overridePath: p.join(tempDir.path, 'test.db'));

    try {
      await db.setNombreResponsable('María Soto');
      final emp1 = await db.createEmpresa('Empresa Seguridad');

      // Crear imagen de boleta y firma PNG de prueba
      final sampleImg = img.Image(width: 400, height: 600);
      img.fill(sampleImg, color: img.ColorRgb8(245, 245, 245));
      final imgPath = p.join(tempDir.path, 'boleta_prueba.jpg');
      await File(imgPath).writeAsBytes(img.encodeJpg(sampleImg));

      final firmaImg = img.Image(width: 320, height: 120);
      img.fill(firmaImg, color: img.ColorRgb8(10, 35, 66));
      final firmaPath = p.join(tempDir.path, 'firma_prueba.png');
      await File(firmaPath).writeAsBytes(img.encodePng(firmaImg));

      final rendicionCreada = await db.createRendicion(
        empresaId: emp1.id!,
        fechaDesde: DateTime(2026, 12, 20),
        fechaHasta: DateTime(2027, 1, 20),
        montoAsignado: 200000,
      );

      await db.createGasto(
        rendicionId: rendicionCreada.id!,
        fecha: DateTime(2026, 12, 22),
        descripcion: 'Combustible camioneta',
        monto: 45000,
        imagenPath: imgPath,
      );
      await db.createGasto(
        rendicionId: rendicionCreada.id!,
        fecha: DateTime(2027, 1, 10),
        descripcion: 'Insumos de limpieza',
        monto: 18500,
        imagenPath: imgPath,
      );

      // Cerrar rendición con firma digital
      final cargada = (await db.getRendicionById(rendicionCreada.id!))!;
      final rendicion = await db.updateRendicion(
        cargada.copyWith(cerrada: true, firmaPath: firmaPath),
      );
      final gastos = await db.getGastosByRendicion(rendicion.id!);

      expect(rendicion.cerrada, isTrue);
      expect(rendicion.tieneFirma, isTrue);
      expect(rendicion.totalGastado, 63500);

      final exportService = ReportExportService();
      final result = await exportService.generateReports(
        nombreResponsable: 'María Soto',
        rendicion: rendicion,
        gastos: gastos,
        formatoRespaldo: FormatoRespaldoBoletas.ambos,
        customOutputDir: tempDir,
      );

      // 1. Verificar nombres legibles en español
      expect(
        p.basename(result.excelFile.path),
        'Rendicion Empresa Seguridad 20 diciembre 2026 al 20 enero 2027.xlsx',
      );
      expect(
        p.basename(result.pdfFile!.path),
        'Rendicion Empresa Seguridad 20 diciembre 2026 al 20 enero 2027 - Boletas.pdf',
      );
      expect(
        p.basename(result.wordFile!.path),
        'Rendicion Empresa Seguridad 20 diciembre 2026 al 20 enero 2027 - Boletas.docx',
      );

      // 2. Verificar Excel (.xlsx): autosuma, bloque de nombre para firma e imagen PNG incrustada
      final xlsxBytes = await result.excelFile.readAsBytes();
      final decodedExcel = Excel.decodeBytes(xlsxBytes);
      final sheet = decodedExcel['Rendicion'];
      final formulaTotal = sheet
          .cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 9))
          .value;
      expect(formulaTotal, isA<FormulaCellValue>());
      expect((formulaTotal as FormulaCellValue).formula, 'SUM(C8:C9)');

      // Nombre de la responsable debajo de la línea de firma (row 16 = saldoRow(10) + 2 + 3 + 1)
      expect(
        sheet
            .cell(CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: 16))
            .value
            .toString(),
        'María Soto',
      );

      final xlsxZip = ZipDecoder().decodeBytes(xlsxBytes);
      expect(xlsxZip.findFile('xl/media/firma.png'), isNotNull);
      expect(
        xlsxZip.findFile('xl/worksheets/_rels/sheet1.xml.rels'),
        isNotNull,
      );
      final sheet1Xml = utf8.decode(
        xlsxZip.findFile('xl/worksheets/sheet1.xml')!.content as List<int>,
      );
      expect(sheet1Xml, contains('<drawing r:id="rId1"/>'));

      final drawingXml = utf8.decode(
        xlsxZip.findFile('xl/drawings/drawing1.xml')!.content as List<int>,
      );
      expect(drawingXml, contains('twoCellAnchor'));
      expect(drawingXml, contains('rIdFirma1'));

      // 3. Verificar PDF y Word
      final pdfBytes = await result.pdfFile!.readAsBytes();
      expect(ascii.decode(pdfBytes.sublist(0, 5)), '%PDF-');

      final docxZip =
          ZipDecoder().decodeBytes(await result.wordFile!.readAsBytes());
      expect(docxZip.findFile('word/media/boleta_1.jpg'), isNotNull);
    } finally {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    }
  });

  testWidgets('Muestra pantalla de bienvenida la primera vez', (tester) async {
    late Directory tempDir;
    late AppDatabase db;

    await tester.runAsync(() async {
      tempDir = await Directory.systemTemp.createTemp('rendi_ui_test_');
      db = AppDatabase(overridePath: p.join(tempDir.path, 'ui_test.db'));
      await db.database;
    });

    addTearDown(() async {
      await tester.runAsync(() async {
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    });

    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
    addTearDown(container.dispose);

    await tester.runAsync(() async {
      await container.read(profileProvider.future);
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const RendiApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bienvenida a RendiApp'), findsOneWidget);
    expect(find.text('Guardar y comenzar'), findsOneWidget);
  });
}
