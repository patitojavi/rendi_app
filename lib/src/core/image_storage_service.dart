import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class ImageStorageService {
  final ImagePicker _picker = ImagePicker();

  /// Captura una imagen desde cámara o galería, permite recortarla en móvil
  /// y la guarda comprimida permanentemente en la carpeta interna de la app.
  Future<String?> pickCropAndStore({
    required ImageSource source,
    required Color primaryColor,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 92,
    );
    if (picked == null) return null;

    String workingPath = picked.path;

    // En Android e iOS ofrecemos recorte manual para encuadrar la boleta
    if (Platform.isAndroid || Platform.isIOS) {
      final cropped = await ImageCropper().cropImage(
        sourcePath: workingPath,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Encuadrar boleta',
            toolbarColor: primaryColor,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: primaryColor,
            lockAspectRatio: false,
            freeStyleCropEnabled: true,
            initAspectRatio: CropAspectRatioPreset.original,
          ),
          IOSUiSettings(
            title: 'Encuadrar boleta',
            aspectRatioLockEnabled: false,
            doneButtonTitle: 'Listo',
            cancelButtonTitle: 'Cancelar',
          ),
        ],
      );
      if (cropped == null) {
        return null;
      }
      workingPath = cropped.path;
    }

    return compressAndSavePermanently(workingPath);
  }

  /// Redimensiona (máx. 1400px) y comprime la boleta en JPEG (calidad 82)
  /// para que los informes Word y PDF sean livianos al enviar por correo/WhatsApp.
  Future<String> compressAndSavePermanently(
    String sourcePath, {
    Directory? customTargetDir,
  }) async {
    final baseDir = customTargetDir ?? await getApplicationDocumentsDirectory();
    final boletasDir = Directory(p.join(baseDir.path, 'boletas'));
    if (!await boletasDir.exists()) {
      await boletasDir.create(recursive: true);
    }

    final fileName =
        'boleta_${DateTime.now().millisecondsSinceEpoch}_${sourcePath.hashCode.abs()}.jpg';
    final targetPath = p.join(boletasDir.path, fileName);

    final rawBytes = await File(sourcePath).readAsBytes();
    final decoded = img.decodeImage(rawBytes);

    if (decoded == null) {
      await File(sourcePath).copy(targetPath);
      return targetPath;
    }

    final oriented = img.bakeOrientation(decoded);
    const int maxDimension = 1400;
    img.Image processed = oriented;

    if (oriented.width > maxDimension || oriented.height > maxDimension) {
      if (oriented.width >= oriented.height) {
        processed = img.copyResize(oriented, width: maxDimension);
      } else {
        processed = img.copyResize(oriented, height: maxDimension);
      }
    }

    final jpgBytes = img.encodeJpg(processed, quality: 82);
    await File(targetPath).writeAsBytes(jpgBytes, flush: true);
    return targetPath;
  }
}
