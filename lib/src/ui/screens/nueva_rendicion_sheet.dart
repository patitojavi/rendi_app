import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../data/models/empresa.dart';
import '../../data/models/rendicion.dart';
import '../../providers/app_providers.dart';
import '../widgets/empresa_name_dialog.dart';

class NuevaRendicionSheet extends ConsumerStatefulWidget {
  final Rendicion? existente;

  const NuevaRendicionSheet({super.key, this.existente});

  @override
  ConsumerState<NuevaRendicionSheet> createState() =>
      _NuevaRendicionSheetState();
}

class _NuevaRendicionSheetState extends ConsumerState<NuevaRendicionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _montoController = TextEditingController();

  int? _empresaSeleccionadaId;
  late DateTime _fechaDesde;
  late DateTime _fechaHasta;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    final existente = widget.existente;
    if (existente != null) {
      _empresaSeleccionadaId = existente.empresaId;
      _fechaDesde = AppFormatters.dateOnly(existente.fechaDesde);
      _fechaHasta = AppFormatters.dateOnly(existente.fechaHasta);
      _montoController.text =
          AppFormatters.formatThousands(existente.montoAsignado);
    } else {
      final now = DateTime.now();
      _fechaDesde = DateTime(now.year, now.month, 1);
      _fechaHasta = DateTime(now.year, now.month + 1, 0);
      _montoController.text = AppFormatters.formatThousands(200000);
    }
  }

  @override
  void dispose() {
    _montoController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha({required bool esDesde}) async {
    final initial = esDesde ? _fechaDesde : _fechaHasta;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('es', 'CL'),
    );
    if (picked == null) return;

    setState(() {
      if (esDesde) {
        _fechaDesde = AppFormatters.dateOnly(picked);
        if (_fechaHasta.isBefore(_fechaDesde)) {
          _fechaHasta = _fechaDesde;
        }
      } else {
        _fechaHasta = AppFormatters.dateOnly(picked);
        if (_fechaHasta.isBefore(_fechaDesde)) {
          _fechaDesde = _fechaHasta;
        }
      }
    });
  }

  Future<void> _crearNuevaEmpresaRapida() async {
    final nombre = await EmpresaNameDialog.show(
      context,
      titulo: 'Agregar nueva empresa',
      textoBoton: 'Agregar',
    );

    if (nombre == null || nombre.isEmpty) return;
    final nueva = await ref.read(profileProvider.notifier).crearEmpresa(nombre);
    if (mounted) {
      setState(() {
        _empresaSeleccionadaId = nueva.id;
      });
    }
  }

  Future<void> _guardar(List<Empresa> empresas) async {
    if (!_formKey.currentState!.validate()) return;

    final empresaId = _empresaSeleccionadaId ?? empresas.first.id!;
    final monto = AppFormatters.parseClp(_montoController.text) ?? 0;

    setState(() => _guardando = true);
    try {
      final notifier = ref.read(rendicionesProvider.notifier);
      Rendicion resultado;

      if (widget.existente == null) {
        resultado = await notifier.crearRendicion(
          empresaId: empresaId,
          fechaDesde: _fechaDesde,
          fechaHasta: _fechaHasta,
          montoAsignado: monto,
        );
      } else {
        resultado = await notifier.actualizarRendicion(
          widget.existente!.copyWith(
            empresaId: empresaId,
            fechaDesde: _fechaDesde,
            fechaHasta: _fechaHasta,
            montoAsignado: monto,
          ),
        );
      }

      if (mounted) {
        Navigator.of(context).pop(resultado);
      }
    } finally {
      if (mounted) {
        setState(() => _guardando = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 18,
        bottom: bottomInset + 24,
      ),
      child: profileAsync.when(
        loading: () => const SizedBox(
          height: 200,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (err, _) => Text('Error cargando empresas: $err'),
        data: (profile) {
          final empresas = profile.empresas;
          final validSelection = empresas
                  .any((e) => e.id == _empresaSeleccionadaId)
              ? _empresaSeleccionadaId
              : (empresas.isNotEmpty ? empresas.first.id : null);
          _empresaSeleccionadaId = validSelection;

          return SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.existente == null
                              ? 'Nueva rendición'
                              : 'Editar rendición',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      IconButton(
                        iconSize: 28,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Selector de empresa a ancho completo con isExpanded: true (sin overflow)
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    initialValue: _empresaSeleccionadaId,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Empresa',
                      prefixIcon: Icon(Icons.business_rounded),
                    ),
                    items: empresas
                        .map(
                          (emp) => DropdownMenuItem<int>(
                            value: emp.id,
                            child: Text(
                              emp.nombre,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      setState(() => _empresaSeleccionadaId = val);
                    },
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _crearNuevaEmpresaRapida,
                    icon: const Icon(Icons.add_business_rounded),
                    label: const Text('Agregar otra empresa nueva'),
                  ),
                  const SizedBox(height: 18),

                  Row(
                    children: [
                      Expanded(
                        child: _DateSelectorCard(
                          label: 'Fecha Desde',
                          dateText: AppFormatters.formatDate(_fechaDesde),
                          onTap: () => _seleccionarFecha(esDesde: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DateSelectorCard(
                          label: 'Fecha Hasta',
                          dateText: AppFormatters.formatDate(_fechaHasta),
                          onTap: () => _seleccionarFecha(esDesde: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _montoController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      ClpThousandsFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Monto entregado (Caja chica)',
                      prefixText: '\$ ',
                      prefixIcon: Icon(Icons.payments_outlined),
                      helperText: 'Ej: 200.000',
                    ),
                    validator: (value) {
                      final parsed = AppFormatters.parseClp(value ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Ingresa un monto válido mayor a 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [100000, 150000, 200000, 300000].map((preset) {
                      return ActionChip(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        label: Text(
                          AppFormatters.formatClp(preset),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _montoController.text =
                                AppFormatters.formatThousands(preset);
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    onPressed: _guardando ? null : () => _guardar(empresas),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(
                      widget.existente == null
                          ? 'Crear rendición'
                          : 'Guardar cambios',
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DateSelectorCard extends StatelessWidget {
  final String label;
  final String dateText;
  final VoidCallback onTap;

  const _DateSelectorCard({
    required this.label,
    required this.dateText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.calendar_today_rounded, size: 22),
        ),
        child: Text(
          dateText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
