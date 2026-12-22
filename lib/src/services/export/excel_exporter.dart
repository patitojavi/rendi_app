import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';

class ExcelExporter {
  /// Genera el archivo Excel (.xlsx) con el formato exacto de rendición:
  /// - Encabezado: Responsable, Empresa, Período (Desde - Hasta), Monto Asignado
  /// - Tabla de 3 columnas: Fecha | Detalle / Descripción | Monto
  /// - Pie con autosuma real de Excel (=SUM(...)) y Saldo
  /// - Bloque final con firma manuscrita incrustada (si existe) + línea y nombre de la responsable
  Future<File> generate({
    required Directory outputDir,
    required String baseFileName,
    required String nombreResponsable,
    required Rendicion rendicion,
    required List<Gasto> gastos,
  }) async {
    final excel = Excel.createExcel();
    const sheetName = 'Rendicion';
    final defaultSheet = excel.getDefaultSheet() ?? 'Sheet1';
    if (defaultSheet != sheetName) {
      excel.rename(defaultSheet, sheetName);
    }
    final sheet = excel[sheetName];

    sheet.setColumnWidth(0, 16);
    sheet.setColumnWidth(1, 48);
    sheet.setColumnWidth(2, 20);

    final thinBorder = Border(
      borderStyle: BorderStyle.Thin,
      borderColorHex: ExcelColor.fromHexString('#CBD5E1'),
    );

    final titleStyle = CellStyle(
      bold: true,
      fontSize: 14,
      fontColorHex: ExcelColor.fromHexString('#0F766E'),
    );

    final labelStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontColorHex: ExcelColor.fromHexString('#1E293B'),
    );

    final valueStyle = CellStyle(
      fontSize: 11,
      fontColorHex: ExcelColor.fromHexString('#0F172A'),
    );

    final headerMoneyStyle = CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Right,
      numberFormat: NumFormat.standard_3,
      fontColorHex: ExcelColor.fromHexString('#0F172A'),
    );

    final tableHeaderStyle = CellStyle(
      bold: true,
      fontSize: 11,
      fontColorHex: ExcelColor.white,
      backgroundColorHex: ExcelColor.fromHexString('#0F766E'),
      horizontalAlign: HorizontalAlign.Center,
      verticalAlign: VerticalAlign.Center,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
    );

    final dateCellStyle = CellStyle(
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Center,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
    );

    final descCellStyle = CellStyle(
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Left,
      textWrapping: TextWrapping.WrapText,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
    );

    final moneyCellStyle = CellStyle(
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Right,
      numberFormat: NumFormat.standard_3,
      topBorder: thinBorder,
      bottomBorder: thinBorder,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
    );

    final totalLabelStyle = CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Right,
      backgroundColorHex: ExcelColor.fromHexString('#F1F5F9'),
      topBorder: thinBorder,
      bottomBorder: thinBorder,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
    );

    final totalMoneyStyle = CellStyle(
      bold: true,
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Right,
      numberFormat: NumFormat.standard_3,
      backgroundColorHex: ExcelColor.fromHexString('#F1F5F9'),
      topBorder: thinBorder,
      bottomBorder: thinBorder,
      leftBorder: thinBorder,
      rightBorder: thinBorder,
    );

    final signatureLineStyle = CellStyle(
      fontSize: 11,
      horizontalAlign: HorizontalAlign.Center,
      fontColorHex: ExcelColor.fromHexString('#334155'),
    );

    final signatureNameStyle = CellStyle(
      bold: true,
      fontSize: 12,
      horizontalAlign: HorizontalAlign.Center,
      fontColorHex: ExcelColor.fromHexString('#0F172A'),
    );

    final signatureRoleStyle = CellStyle(
      fontSize: 10,
      horizontalAlign: HorizontalAlign.Center,
      fontColorHex: ExcelColor.fromHexString('#475569'),
    );

    void setCell(
      int col,
      int row,
      CellValue value, {
      CellStyle? style,
    }) {
      final cell = sheet.cell(
        CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
      );
      cell.value = value;
      if (style != null) {
        cell.cellStyle = style;
      }
    }

    // Fila 1 (row 0): Título general
    setCell(
      0,
      0,
      TextCellValue('RENDICIÓN DE CAJA CHICA - $nombreResponsable'),
      style: titleStyle,
    );
    sheet.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 0),
      CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 0),
    );

    // Fila 2 (row 1): Responsable
    setCell(0, 1, TextCellValue('Responsable:'), style: labelStyle);
    setCell(1, 1, TextCellValue(nombreResponsable), style: valueStyle);

    // Fila 3 (row 2): Empresa
    setCell(0, 2, TextCellValue('Empresa:'), style: labelStyle);
    setCell(1, 2, TextCellValue(rendicion.empresaNombre), style: valueStyle);

    // Fila 4 (row 3): Período desde - hasta
    setCell(0, 3, TextCellValue('Período:'), style: labelStyle);
    setCell(
      1,
      3,
      TextCellValue(
        'Desde ${AppFormatters.formatDate(rendicion.fechaDesde)} hasta ${AppFormatters.formatDate(rendicion.fechaHasta)}',
      ),
      style: valueStyle,
    );

    // Fila 5 (row 4): Monto entregado
    setCell(0, 4, TextCellValue('Monto entregado:'), style: labelStyle);
    setCell(
      1,
      4,
      TextCellValue(AppFormatters.formatClp(rendicion.montoAsignado)),
      style: valueStyle,
    );
    setCell(
      2,
      4,
      IntCellValue(rendicion.montoAsignado),
      style: headerMoneyStyle,
    );

    // Fila 7 (row 6): Encabezado de las 3 columnas
    const int headerRow = 6;
    setCell(0, headerRow, TextCellValue('Fecha'), style: tableHeaderStyle);
    setCell(
      1,
      headerRow,
      TextCellValue('Detalle / Descripción'),
      style: tableHeaderStyle,
    );
    setCell(2, headerRow, TextCellValue('Monto'), style: tableHeaderStyle);

    // Filas de datos desde fila Excel 8 (row 7)
    const int firstDataRow = 7;
    int currentRow = firstDataRow;

    if (gastos.isEmpty) {
      setCell(0, currentRow, TextCellValue('-'), style: dateCellStyle);
      setCell(
        1,
        currentRow,
        TextCellValue('Sin gastos registrados'),
        style: descCellStyle,
      );
      setCell(2, currentRow, const IntCellValue(0), style: moneyCellStyle);
      currentRow++;
    } else {
      for (final gasto in gastos) {
        setCell(
          0,
          currentRow,
          TextCellValue(AppFormatters.formatDate(gasto.fecha)),
          style: dateCellStyle,
        );
        setCell(
          1,
          currentRow,
          TextCellValue(gasto.descripcion),
          style: descCellStyle,
        );
        setCell(
          2,
          currentRow,
          IntCellValue(gasto.monto),
          style: moneyCellStyle,
        );
        currentRow++;
      }
    }

    final int firstExcelRow = firstDataRow + 1; // 8
    final int lastExcelRow = currentRow; // fila 1-based del último ítem
    final int totalExcelRow = currentRow + 1; // fila 1-based del total

    // Fila Autosuma: TOTAL GASTADO
    setCell(
      1,
      currentRow,
      TextCellValue('TOTAL GASTADO'),
      style: totalLabelStyle,
    );
    setCell(
      2,
      currentRow,
      FormulaCellValue('SUM(C$firstExcelRow:C$lastExcelRow)'),
      style: totalMoneyStyle,
    );

    // Fila Saldo: Monto entregado (C5) - Total gastado
    final int saldoRow = currentRow + 1;
    setCell(
      1,
      saldoRow,
      TextCellValue('SALDO DISPONIBLE'),
      style: totalLabelStyle,
    );
    setCell(
      2,
      saldoRow,
      FormulaCellValue('C5-C$totalExcelRow'),
      style: totalMoneyStyle,
    );

    // Reservamos 3 filas explícitas (con celdas inicializadas para que Excel respete la altura)
    final int signatureAnchorRow = saldoRow + 2;
    for (int r = 0; r < 3; r++) {
      setCell(1, signatureAnchorRow + r, TextCellValue(' '));
      sheet.setRowHeight(signatureAnchorRow + r, 24);
    }

    final int signatureLineRow = signatureAnchorRow + 3;
    setCell(
      1,
      signatureLineRow,
      TextCellValue('___________________________________'),
      style: signatureLineStyle,
    );
    setCell(
      1,
      signatureLineRow + 1,
      TextCellValue(nombreResponsable),
      style: signatureNameStyle,
    );
    setCell(
      1,
      signatureLineRow + 2,
      TextCellValue('Firma Responsable'),
      style: signatureRoleStyle,
    );

    final rawSaved = excel.save();
    if (rawSaved == null) {
      throw StateError('No se pudo generar el archivo Excel.');
    }

    List<int> finalBytes = rawSaved;

    // Si la rendición tiene firma digital dibujada, la incrustamos sobre la línea de firma
    if (rendicion.tieneFirma) {
      final sigFile = File(rendicion.firmaPath!);
      if (await sigFile.exists()) {
        final sigPngBytes = await sigFile.readAsBytes();
        finalBytes = _embedSignaturePngInXlsx(
          xlsxBytes: rawSaved,
          pngBytes: sigPngBytes,
          anchorStartRow: signatureAnchorRow,
          anchorEndRow: signatureLineRow,
        );
      }
    }

    final file = File(p.join(outputDir.path, '$baseFileName.xlsx'));
    await file.writeAsBytes(finalBytes, flush: true);
    return file;
  }

  /// Inserta una imagen PNG (firma manuscrita) en la hoja principal del .xlsx
  /// asegurando la referencia `<drawing r:id="rId1"/>` en `xl/worksheets/sheet1.xml`,
  /// su relación en sheet1.xml.rels y un twoCellAnchor compatible con Excel móvil/escritorio y Google Sheets.
  List<int> _embedSignaturePngInXlsx({
    required List<int> xlsxBytes,
    required Uint8List pngBytes,
    required int anchorStartRow,
    required int anchorEndRow,
  }) {
    final inArchive = ZipDecoder().decodeBytes(xlsxBytes);
    final outArchive = Archive();

    const sheetPath = 'xl/worksheets/sheet1.xml';
    const sheetRelsPath = 'xl/worksheets/_rels/sheet1.xml.rels';
    const drawingPath = 'xl/drawings/drawing1.xml';
    const drawingRelsPath = 'xl/drawings/_rels/drawing1.xml.rels';
    const mediaPath = 'xl/media/firma.png';
    const contentTypesPath = '[Content_Types].xml';

    for (final entry in inArchive.files) {
      if (entry.name == drawingPath ||
          entry.name == drawingRelsPath ||
          entry.name == mediaPath ||
          entry.name == sheetRelsPath) {
        continue;
      }

      if (entry.name == contentTypesPath) {
        var xmlStr = utf8.decode(entry.content as List<int>);
        if (!xmlStr.contains('Extension="png"')) {
          xmlStr = xmlStr.replaceFirst(
            '</Types>',
            '<Default ContentType="image/png" Extension="png"/></Types>',
          );
        }
        if (!xmlStr.contains('/xl/drawings/drawing1.xml')) {
          xmlStr = xmlStr.replaceFirst(
            '</Types>',
            '<Override ContentType="application/vnd.openxmlformats-officedocument.drawing+xml" PartName="/xl/drawings/drawing1.xml"/></Types>',
          );
        }
        final updatedBytes = utf8.encode(xmlStr);
        outArchive.addFile(
          ArchiveFile(contentTypesPath, updatedBytes.length, updatedBytes),
        );
        continue;
      }

      if (entry.name == sheetPath) {
        var sheetXml = utf8.decode(entry.content as List<int>);
        // excel.rename() regenera sheet1.xml sin la etiqueta <drawing r:id="rId1"/>,
        // por lo que la volvemos a insertar justo antes de </worksheet>.
        if (!sheetXml.contains('<drawing ')) {
          sheetXml = sheetXml.replaceFirst(
            '</worksheet>',
            '<drawing r:id="rId1"/></worksheet>',
          );
        }
        final updatedSheetBytes = utf8.encode(sheetXml);
        outArchive.addFile(
          ArchiveFile(sheetPath, updatedSheetBytes.length, updatedSheetBytes),
        );
        continue;
      }

      final contentBytes = entry.content as List<int>;
      outArchive.addFile(
        ArchiveFile(entry.name, contentBytes.length, contentBytes),
      );
    }

    // 1. Relación de sheet1.xml -> ../drawings/drawing1.xml
    const sheetRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" Target="../drawings/drawing1.xml"/>
</Relationships>''';
    final sheetRelsBytes = utf8.encode(sheetRelsXml);
    outArchive.addFile(
      ArchiveFile(sheetRelsPath, sheetRelsBytes.length, sheetRelsBytes),
    );

    // 2. Imagen PNG de la firma
    outArchive.addFile(ArchiveFile(mediaPath, pngBytes.length, pngBytes));

    // 3. Relación drawing1.xml -> ../media/firma.png
    const drawingRelsXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rIdFirma1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/firma.png"/>
</Relationships>''';
    final drawingRelsBytes = utf8.encode(drawingRelsXml);
    outArchive.addFile(
      ArchiveFile(drawingRelsPath, drawingRelsBytes.length, drawingRelsBytes),
    );

    // 4. Calculamos proporción real de la firma para centrarla en la columna B sin deformarla
    final decodedSig = img.decodeImage(pngBytes);
    final int pxW = (decodedSig?.width ?? 400) <= 0 ? 400 : decodedSig!.width;
    final int pxH = (decodedSig?.height ?? 160) <= 0 ? 160 : decodedSig!.height;

    const int colBWidthEmu = 3238500;
    const double maxWidthEmu = 2500000;
    const double maxHeightEmu = 840000;

    double targetW = maxWidthEmu;
    double targetH = targetW * (pxH / pxW);
    if (targetH > maxHeightEmu) {
      targetH = maxHeightEmu;
      targetW = targetH * (pxW / pxH);
    }

    final int extCx = targetW.round();
    final int extCy = targetH.round();
    final int startColOff =
        ((colBWidthEmu - extCx) / 2).round().clamp(60000, 1400000);
    final int endColOff = startColOff + extCx;

    final drawingXml = '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<xdr:wsDr
  xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing"
  xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
  xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <xdr:twoCellAnchor editAs="oneCell">
    <xdr:from>
      <xdr:col>1</xdr:col>
      <xdr:colOff>$startColOff</xdr:colOff>
      <xdr:row>$anchorStartRow</xdr:row>
      <xdr:rowOff>20000</xdr:rowOff>
    </xdr:from>
    <xdr:to>
      <xdr:col>1</xdr:col>
      <xdr:colOff>$endColOff</xdr:colOff>
      <xdr:row>$anchorEndRow</xdr:row>
      <xdr:rowOff>0</xdr:rowOff>
    </xdr:to>
    <xdr:pic>
      <xdr:nvPicPr>
        <xdr:cNvPr id="2" name="Firma Responsable"/>
        <xdr:cNvPicPr>
          <a:picLocks noChangeAspect="1"/>
        </xdr:cNvPicPr>
      </xdr:nvPicPr>
      <xdr:blipFill>
        <a:blip r:embed="rIdFirma1"/>
        <a:stretch><a:fillRect/></a:stretch>
      </xdr:blipFill>
      <xdr:spPr>
        <a:xfrm>
          <a:off x="0" y="0"/>
          <a:ext cx="$extCx" cy="$extCy"/>
        </a:xfrm>
        <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
      </xdr:spPr>
    </xdr:pic>
    <xdr:clientData/>
  </xdr:twoCellAnchor>
</xdr:wsDr>''';
    final drawingBytes = utf8.encode(drawingXml);
    outArchive.addFile(
      ArchiveFile(drawingPath, drawingBytes.length, drawingBytes),
    );

    return ZipEncoder().encode(outArchive) ?? xlsxBytes;
  }
}
