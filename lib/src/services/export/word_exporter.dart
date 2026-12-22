import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;

import '../../core/formatters.dart';
import '../../data/models/gasto.dart';
import '../../data/models/rendicion.dart';

class _EmbeddedDocxImage {
  final String relId;
  final String mediaFileName;
  final Uint8List bytes;
  final int widthEmu;
  final int heightEmu;

  const _EmbeddedDocxImage({
    required this.relId,
    required this.mediaFileName,
    required this.bytes,
    required this.widthEmu,
    required this.heightEmu,
  });
}

class WordExporter {
  static const int _emuPerInch = 914400;
  static const double _maxWidthInches = 5.8;
  static const double _maxHeightInches = 6.8;

  /// Genera un documento Microsoft Word (.docx) OpenXML editable:
  /// - Encabezado inicial con Responsable, Empresa, Período y Monto entregado
  /// - Por cada gasto:
  ///   Fecha: dd/MM/yyyy
  ///   Descripción: ...
  ///   (Monto opcional)
  ///   Imagen de la boleta escalada proporcionalmente
  ///   Salto de página hacia la siguiente boleta
  Future<File> generate({
    required Directory outputDir,
    required String baseFileName,
    required String nombreResponsable,
    required Rendicion rendicion,
    required List<Gasto> gastos,
    bool incluirMontoEnBoleta = true,
  }) async {
    final archive = Archive();
    final Map<int, _EmbeddedDocxImage> imagesByIndex = {};

    for (int i = 0; i < gastos.length; i++) {
      final gasto = gastos[i];
      if (!gasto.tieneImagen) continue;

      final file = File(gasto.imagenPath!);
      if (!await file.exists()) continue;

      final rawBytes = await file.readAsBytes();
      final decoded = img.decodeImage(rawBytes);
      Uint8List jpgBytes = rawBytes;
      int pxW = 800;
      int pxH = 1100;

      if (decoded != null) {
        pxW = decoded.width;
        pxH = decoded.height;
        final ext = p.extension(file.path).toLowerCase();
        if (ext != '.jpg' && ext != '.jpeg') {
          jpgBytes = Uint8List.fromList(img.encodeJpg(decoded, quality: 85));
        }
      }

      final dims = _calculateEmuDimensions(pxW, pxH);
      final idx = i + 1;
      imagesByIndex[i] = _EmbeddedDocxImage(
        relId: 'rIdImg$idx',
        mediaFileName: 'boleta_$idx.jpg',
        bytes: jpgBytes,
        widthEmu: dims.$1,
        heightEmu: dims.$2,
      );
    }

    _addTextFile(archive, '[Content_Types].xml', _buildContentTypesXml());
    _addTextFile(archive, '_rels/.rels', _buildRootRelsXml());
    _addTextFile(archive, 'word/styles.xml', _buildStylesXml());
    _addTextFile(
      archive,
      'word/_rels/document.xml.rels',
      _buildDocumentRelsXml(imagesByIndex.values.toList()),
    );
    _addTextFile(
      archive,
      'word/document.xml',
      _buildDocumentXml(
        nombreResponsable: nombreResponsable,
        rendicion: rendicion,
        gastos: gastos,
        imagesByIndex: imagesByIndex,
        incluirMontoEnBoleta: incluirMontoEnBoleta,
      ),
    );

    for (final embedded in imagesByIndex.values) {
      archive.addFile(
        ArchiveFile(
          'word/media/${embedded.mediaFileName}',
          embedded.bytes.length,
          embedded.bytes,
        ),
      );
    }

    final zipBytes = ZipEncoder().encode(archive);
    if (zipBytes == null) {
      throw StateError('No se pudo comprimir el archivo Word (.docx).');
    }

    final outFile =
        File(p.join(outputDir.path, '$baseFileName - Boletas.docx'));
    await outFile.writeAsBytes(zipBytes, flush: true);
    return outFile;
  }

  (int, int) _calculateEmuDimensions(int pxWidth, int pxHeight) {
    final safeW = pxWidth <= 0 ? 800 : pxWidth;
    final safeH = pxHeight <= 0 ? 1100 : pxHeight;

    final maxW = _maxWidthInches * _emuPerInch;
    final maxH = _maxHeightInches * _emuPerInch;

    double targetW = maxW;
    double targetH = targetW * (safeH / safeW);

    if (targetH > maxH) {
      targetH = maxH;
      targetW = targetH * (safeW / safeH);
    }

    return (targetW.round(), targetH.round());
  }

  void _addTextFile(Archive archive, String archivePath, String content) {
    final bytes = utf8.encode(content);
    archive.addFile(ArchiveFile(archivePath, bytes.length, bytes));
  }

  String _escapeXml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');
  }

  String _buildContentTypesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Default Extension="jpg" ContentType="image/jpeg"/>
  <Default Extension="jpeg" ContentType="image/jpeg"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''';
  }

  String _buildRootRelsXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';
  }

  String _buildDocumentRelsXml(List<_EmbeddedDocxImage> images) {
    final sb = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..writeln(
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
      )
      ..writeln(
        '  <Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>',
      );

    for (final image in images) {
      sb.writeln(
        '  <Relationship Id="${image.relId}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/${image.mediaFileName}"/>',
      );
    }

    sb.write('</Relationships>');
    return sb.toString();
  }

  String _buildStylesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>
        <w:sz w:val="22"/>
        <w:szCs w:val="22"/>
        <w:lang w:val="es-CL"/>
      </w:rPr>
    </w:rPrDefault>
  </w:docDefaults>
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
    <w:qFormat/>
  </w:style>
</w:styles>''';
  }

  String _paragraphLabelValue(String label, String value, {int sizeHalfPt = 22}) {
    return '''
    <w:p>
      <w:pPr><w:spacing w:after="80"/></w:pPr>
      <w:r>
        <w:rPr><w:b/><w:sz w:val="$sizeHalfPt"/></w:rPr>
        <w:t xml:space="preserve">${_escapeXml(label)} </w:t>
      </w:r>
      <w:r>
        <w:rPr><w:sz w:val="$sizeHalfPt"/></w:rPr>
        <w:t>${_escapeXml(value)}</w:t>
      </w:r>
    </w:p>''';
  }

  String _paragraphTitle(String title) {
    return '''
    <w:p>
      <w:pPr><w:spacing w:after="160"/></w:pPr>
      <w:r>
        <w:rPr><w:b/><w:color w:val="0F766E"/><w:sz w:val="28"/></w:rPr>
        <w:t>${_escapeXml(title)}</w:t>
      </w:r>
    </w:p>''';
  }

  String _paragraphImage(_EmbeddedDocxImage image, int docPrId) {
    return '''
    <w:p>
      <w:pPr>
        <w:jc w:val="center"/>
        <w:spacing w:before="120" w:after="120"/>
      </w:pPr>
      <w:r>
        <w:drawing>
          <wp:inline distT="0" distB="0" distL="0" distR="0">
            <wp:extent cx="${image.widthEmu}" cy="${image.heightEmu}"/>
            <wp:docPr id="$docPrId" name="Boleta $docPrId"/>
            <wp:cNvGraphicFramePr>
              <a:graphicFrameLocks noChangeAspect="1"/>
            </wp:cNvGraphicFramePr>
            <a:graphic>
              <a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">
                <pic:pic>
                  <pic:nvPicPr>
                    <pic:cNvPr id="$docPrId" name="${image.mediaFileName}"/>
                    <pic:cNvPicPr/>
                  </pic:nvPicPr>
                  <pic:blipFill>
                    <a:blip r:embed="${image.relId}"/>
                    <a:stretch><a:fillRect/></a:stretch>
                  </pic:blipFill>
                  <pic:spPr>
                    <a:xfrm>
                      <a:off x="0" y="0"/>
                      <a:ext cx="${image.widthEmu}" cy="${image.heightEmu}"/>
                    </a:xfrm>
                    <a:prstGeom prst="rect"><a:avLst/></a:prstGeom>
                  </pic:spPr>
                </pic:pic>
              </a:graphicData>
            </a:graphic>
          </wp:inline>
        </w:drawing>
      </w:r>
    </w:p>''';
  }

  String _pageBreakParagraph() {
    return '''
    <w:p>
      <w:r><w:br w:type="page"/></w:r>
    </w:p>''';
  }

  String _buildDocumentXml({
    required String nombreResponsable,
    required Rendicion rendicion,
    required List<Gasto> gastos,
    required Map<int, _EmbeddedDocxImage> imagesByIndex,
    required bool incluirMontoEnBoleta,
  }) {
    final body = StringBuffer();

    body.writeln(
      _paragraphTitle('RESPALDO DE BOLETAS - ${rendicion.empresaNombre}'),
    );
    body.writeln(_paragraphLabelValue('Responsable:', nombreResponsable));
    body.writeln(
      _paragraphLabelValue(
        'Período:',
        AppFormatters.formatDateRange(
          rendicion.fechaDesde,
          rendicion.fechaHasta,
        ),
      ),
    );
    body.writeln(
      _paragraphLabelValue(
        'Monto entregado:',
        '${AppFormatters.formatClp(rendicion.montoAsignado)}   |   Total rendido: ${AppFormatters.formatClp(rendicion.totalGastado)}',
      ),
    );
    body.writeln('<w:p><w:pPr><w:spacing w:after="160"/></w:pPr></w:p>');

    if (gastos.isEmpty) {
      body.writeln(
        _paragraphLabelValue('Estado:', 'No hay boletas registradas.'),
      );
    } else {
      for (int i = 0; i < gastos.length; i++) {
        final gasto = gastos[i];
        body.writeln(
          _paragraphLabelValue(
            'Fecha:',
            AppFormatters.formatDate(gasto.fecha),
            sizeHalfPt: 24,
          ),
        );
        body.writeln(
          _paragraphLabelValue(
            'Descripción:',
            gasto.descripcion,
            sizeHalfPt: 22,
          ),
        );
        if (incluirMontoEnBoleta) {
          body.writeln(
            _paragraphLabelValue(
              'Monto:',
              AppFormatters.formatClp(gasto.monto),
              sizeHalfPt: 22,
            ),
          );
        }

        final embedded = imagesByIndex[i];
        if (embedded != null) {
          body.writeln(_paragraphImage(embedded, i + 1));
        } else {
          body.writeln(
            _paragraphLabelValue('Imagen:', '(Sin foto adjunta)'),
          );
        }

        // Salto de página hacia la siguiente boleta
        if (i < gastos.length - 1) {
          body.writeln(_pageBreakParagraph());
        }
      }
    }

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document
  xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"
  xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"
  xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing"
  xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"
  xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">
  <w:body>
$body
    <w:sectPr>
      <w:pgSz w:w="11906" w:h="16838"/>
      <w:pgMar w:top="1000" w:right="1000" w:bottom="1000" w:left="1000"/>
    </w:sectPr>
  </w:body>
</w:document>''';
  }
}
