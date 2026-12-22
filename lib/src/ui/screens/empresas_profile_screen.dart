import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models/empresa.dart';
import '../../providers/app_providers.dart';
import '../widgets/empresa_name_dialog.dart';

class EmpresasProfileScreen extends ConsumerStatefulWidget {
  const EmpresasProfileScreen({super.key});

  @override
  ConsumerState<EmpresasProfileScreen> createState() =>
      _EmpresasProfileScreenState();
}

class _EmpresasProfileScreenState extends ConsumerState<EmpresasProfileScreen> {
  final _nombreController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nombreController.dispose();
    super.dispose();
  }

  Future<void> _guardarNombre() async {
    final text = _nombreController.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El nombre no puede quedar vacío.')),
      );
      return;
    }
    await ref.read(profileProvider.notifier).actualizarNombre(text);
    if (mounted) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nombre actualizado correctamente.')),
      );
    }
  }

  Future<void> _mostrarDialogoEmpresa({Empresa? existente}) async {
    final resultado = await EmpresaNameDialog.show(
      context,
      titulo:
          existente == null ? 'Agregar nueva empresa' : 'Editar nombre de empresa',
      textoBoton: existente == null ? 'Agregar' : 'Guardar',
      valorInicial: existente?.nombre ?? '',
    );

    if (resultado == null || resultado.isEmpty) return;

    if (existente == null) {
      await ref.read(profileProvider.notifier).crearEmpresa(resultado);
    } else {
      await ref
          .read(profileProvider.notifier)
          .renombrarEmpresa(existente, resultado);
    }
  }

  Future<void> _eliminarEmpresa(Empresa empresa, int totalEmpresas) async {
    if (totalEmpresas <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes mantener al menos una empresa registrada.'),
        ),
      );
      return;
    }

    final ok = await ref
        .read(profileProvider.notifier)
        .eliminarEmpresa(empresa.id!);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se puede eliminar porque ya tiene rendiciones asociadas. Puedes cambiarle el nombre si lo necesitas.',
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Empresa "${empresa.nombre}" eliminada.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil y Empresas'),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (profile) {
          if (!_initialized) {
            _nombreController.text = profile.nombreResponsable ?? '';
            _initialized = true;
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Responsable de las rendiciones',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _nombreController,
                        style: const TextStyle(fontSize: 18),
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Tu nombre completo',
                          prefixIcon: Icon(Icons.person_outline_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.tonalIcon(
                        onPressed: _guardarNombre,
                        icon: const Icon(Icons.save_outlined),
                        label: const Text('Guardar mi nombre'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Mis Empresas (${profile.empresas.length})',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => _mostrarDialogoEmpresa(),
                icon: const Icon(Icons.add_business_rounded),
                label: const Text('Agregar nueva empresa'),
              ),
              const SizedBox(height: 14),
              ...profile.empresas.map(
                (emp) => Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const CircleAvatar(
                              radius: 22,
                              child: Icon(Icons.business_rounded),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                emp.nombre,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () =>
                                    _mostrarDialogoEmpresa(existente: emp),
                                icon: const Icon(Icons.edit_outlined),
                                label: const Text('Editar'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red.shade700,
                                ),
                                onPressed: () => _eliminarEmpresa(
                                  emp,
                                  profile.empresas.length,
                                ),
                                icon: const Icon(Icons.delete_outline_rounded),
                                label: const Text('Eliminar'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
