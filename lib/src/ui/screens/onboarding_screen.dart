import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../providers/app_providers.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreController = TextEditingController();
  final List<TextEditingController> _empresaControllers = [
    TextEditingController(),
  ];
  bool _guardando = false;

  @override
  void dispose() {
    _nombreController.dispose();
    for (final ctrl in _empresaControllers) {
      ctrl.dispose();
    }
    super.dispose();
  }

  void _agregarCampoEmpresa() {
    setState(() {
      _empresaControllers.add(TextEditingController());
    });
  }

  void _quitarCampoEmpresa(int index) {
    if (_empresaControllers.length <= 1) return;
    setState(() {
      final ctrl = _empresaControllers.removeAt(index);
      ctrl.dispose();
    });
  }

  Future<void> _guardarYComenzar() async {
    if (!_formKey.currentState!.validate()) return;

    final empresas = _empresaControllers
        .map((c) => c.text.trim())
        .where((name) => name.isNotEmpty)
        .toList();

    if (empresas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingresa al menos una empresa para continuar.'),
        ),
      );
      return;
    }

    setState(() => _guardando = true);
    try {
      await ref.read(profileProvider.notifier).completarOnboarding(
            nombreResponsable: _nombreController.text.trim(),
            nombresEmpresas: empresas,
          );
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.14),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Bienvenida a RendiApp',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Configura tu nombre y tus empresas una sola vez. Aparecerán automáticamente en tus informes Excel, Word y PDF.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Tus datos',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nombreController,
                      style: const TextStyle(fontSize: 18),
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Tu nombre y apellido',
                        hintText: 'Ej: María Soto',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Por favor escribe tu nombre';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Empresas a las que rindes caja chica',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Luego podrás elegirlas desde un menú desplegable o agregar más.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(_empresaControllers.length, (index) {
                      final hint = index == 0
                          ? 'Ej: Mantenciones del Sur'
                          : 'Ej: Empresa de Seguridad';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _empresaControllers[index],
                                textCapitalization: TextCapitalization.words,
                                decoration: InputDecoration(
                                  labelText: 'Empresa ${index + 1}',
                                  hintText: hint,
                                  prefixIcon: const Icon(
                                    Icons.business_rounded,
                                  ),
                                ),
                                validator: (value) {
                                  if (index == 0 &&
                                      (value == null || value.trim().isEmpty)) {
                                    return 'Ingresa al menos una empresa';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            if (_empresaControllers.length > 1) ...[
                              const SizedBox(width: 8),
                              IconButton(
                                tooltip: 'Quitar campo',
                                onPressed: () => _quitarCampoEmpresa(index),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                    OutlinedButton.icon(
                      onPressed: _agregarCampoEmpresa,
                      icon: const Icon(Icons.add_business_rounded),
                      label: const Text('Agregar otra empresa'),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      onPressed: _guardando ? null : _guardarYComenzar,
                      icon: _guardando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        _guardando ? 'Guardando...' : 'Guardar y comenzar',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
