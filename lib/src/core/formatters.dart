import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

class AppFormatters {
  AppFormatters._();

  static final NumberFormat _clpNumber = NumberFormat.decimalPattern('es_CL');
  static final DateFormat _dateShort = DateFormat('dd/MM/yyyy');

  static const List<String> _mesesEs = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];

  /// Formatea un entero en pesos chilenos: 200000 -> "$200.000"
  static String formatClp(int amount) {
    final prefix = amount < 0 ? '-\$' : '\$';
    return '$prefix${_clpNumber.format(amount.abs())}';
  }

  /// Formatea solo con puntos de miles: 200000 -> "200.000"
  static String formatThousands(int amount) {
    return _clpNumber.format(amount);
  }

  /// Extrae un entero desde un texto con puntos o signos: "$200.000" -> 200000
  static int? parseClp(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  /// Formatea fecha corta como "dd/MM/yyyy"
  static String formatDate(DateTime date) {
    return _dateShort.format(date);
  }

  /// Formatea fecha legible en español: "20 diciembre 2026"
  static String formatDateLongEs(DateTime date) {
    final mes = _mesesEs[date.month - 1];
    return '${date.day} $mes ${date.year}';
  }

  /// Formatea rango corto "dd/MM/yyyy al dd/MM/yyyy"
  static String formatDateRange(DateTime from, DateTime to) {
    return '${formatDate(from)} al ${formatDate(to)}';
  }

  /// Normaliza una fecha quitando la hora (00:00:00)
  static DateTime dateOnly(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  /// Verifica si [target] está fuera del rango [from]..[to] (inclusivo por día)
  static bool isOutOfRange(DateTime target, DateTime from, DateTime to) {
    final t = dateOnly(target);
    final f = dateOnly(from);
    final end = dateOnly(to);
    return t.isBefore(f) || t.isAfter(end);
  }

  /// Genera un nombre legible y natural para tu mamá:
  /// Ej: "Rendicion Empresa Seguridad 20 diciembre 2026 al 20 enero 2027"
  static String buildSafeFileName({
    required String empresa,
    required DateTime desde,
    required DateTime hasta,
  }) {
    final cleanEmpresa = empresa
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final empPart = cleanEmpresa.isEmpty ? 'Empresa' : cleanEmpresa;
    final desdeStr = formatDateLongEs(desde);
    final hastaStr = formatDateLongEs(hasta);
    return 'Rendicion $empPart $desdeStr al $hastaStr';
  }
}

/// Formatea automáticamente montos con puntos de miles mientras se escribe (ej: 200.000)
class ClpThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(text: '');
    }
    final number = int.tryParse(digits);
    if (number == null) {
      return oldValue;
    }
    final formatted = AppFormatters.formatThousands(number);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
