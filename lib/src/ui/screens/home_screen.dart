import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formatters.dart';
import '../../data/models/rendicion.dart';
import '../../providers/app_providers.dart';
import 'empresas_profile_screen.dart';
import 'nueva_rendicion_sheet.dart';
import 'rendicion_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int? _filtroEmpresaId;

  Future<void> _crearRendicion() async {
    final creada = await showModalBottomSheet<Rendicion>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const NuevaRendicionSheet(),
    );

    if (creada != null && creada.id != null && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => RendicionDetailScreen(rendicionId: creada.id!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final rendicionesAsync = ref.watch(rendicionesProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final profile = profileAsync.value;
    final empresas = profile?.empresas ?? const [];

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mis Rendiciones'),
            if (profile?.nombreResponsable != null)
              Text(
                profile!.nombreResponsable!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 46),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EmpresasProfileScreen(),
                  ),
                );
              },
              icon: const Icon(Icons.business_rounded, size: 20),
              label: const Text('Empresas'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (empresas.length > 1)
            SizedBox(
              height: 58,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text(
                        'Todas',
                        style: TextStyle(fontSize: 15.5),
                      ),
                      selected: _filtroEmpresaId == null,
                      onSelected: (_) {
                        setState(() => _filtroEmpresaId = null);
                      },
                    ),
                  ),
                  ...empresas.map(
                    (emp) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(
                          emp.nombre,
                          style: const TextStyle(fontSize: 15.5),
                        ),
                        selected: _filtroEmpresaId == emp.id,
                        onSelected: (_) {
                          setState(() => _filtroEmpresaId = emp.id);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: rendicionesAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, _) => Center(child: Text('Error: $err')),
              data: (rendiciones) {
                final filtradas = _filtroEmpresaId == null
                    ? rendiciones
                    : rendiciones
                        .where((r) => r.empresaId == _filtroEmpresaId)
                        .toList();

                if (filtradas.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 68,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Comienza tu primera rendición',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Elige la empresa, las fechas desde-hasta y el monto entregado para empezar a guardar tus boletas.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 22),
                          FilledButton.icon(
                            onPressed: _crearRendicion,
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('Crear nueva rendición'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: filtradas.length,
                  itemBuilder: (context, index) {
                    final item = filtradas[index];
                    final saldo = item.saldoDisponible;
                    final excedido = saldo < 0;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RendicionDetailScreen(rendicionId: item.id!),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      item.empresaNombre,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: item.cerrada
                                          ? colorScheme.surfaceContainerHighest
                                          : colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      item.cerrada
                                          ? (item.tieneFirma
                                              ? 'Firmada ✓'
                                              : 'Cerrada')
                                          : 'En curso',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: item.cerrada
                                            ? colorScheme.onSurfaceVariant
                                            : colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppFormatters.formatDateRange(
                                  item.fechaDesde,
                                  item.fechaHasta,
                                ),
                                style: TextStyle(
                                  fontSize: 16,
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 14),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  minHeight: 9,
                                  value: item.porcentajeUsado,
                                  color: excedido
                                      ? Colors.red.shade600
                                      : colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    'Gastado: ${AppFormatters.formatClp(item.totalGastado)} / ${AppFormatters.formatClp(item.montoAsignado)}',
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${item.cantidadGastos} boletas',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _crearRendicion,
        icon: const Icon(Icons.add_rounded, size: 26),
        label: const Text('Nueva rendición'),
      ),
    );
  }
}
