import 'package:material_ui/material_ui.dart';

/// Diálogo con su propio ciclo de vida para el TextEditingController,
/// evitando el error '_dependents.isEmpty' durante la animación de cierre.
class EmpresaNameDialog extends StatefulWidget {
  final String titulo;
  final String textoBoton;
  final String valorInicial;

  const EmpresaNameDialog({
    super.key,
    required this.titulo,
    this.textoBoton = 'Guardar',
    this.valorInicial = '',
  });

  static Future<String?> show(
    BuildContext context, {
    required String titulo,
    String textoBoton = 'Guardar',
    String valorInicial = '',
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => EmpresaNameDialog(
        titulo: titulo,
        textoBoton: textoBoton,
        valorInicial: valorInicial,
      ),
    );
  }

  @override
  State<EmpresaNameDialog> createState() => _EmpresaNameDialogState();
}

class _EmpresaNameDialogState extends State<EmpresaNameDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.valorInicial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _confirmar() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      setState(() => _error = 'Escribe el nombre de la empresa');
      return;
    }
    Navigator.of(context).pop(text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.titulo,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        style: const TextStyle(fontSize: 17),
        decoration: InputDecoration(
          labelText: 'Nombre de la empresa',
          hintText: 'Ej: Mantenciones del Sur',
          errorText: _error,
        ),
        onSubmitted: (_) => _confirmar(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _confirmar,
          child: Text(widget.textoBoton),
        ),
      ],
    );
  }
}
