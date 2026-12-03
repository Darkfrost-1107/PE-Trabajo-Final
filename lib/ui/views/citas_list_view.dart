import 'package:flutter/material.dart';
import '../../models/cita.dart';
import '../../state/citas_controller.dart';
import '../../utils/date_formatters.dart';
import '../widgets/cita_detail_panel.dart';

/// Vista de listado con búsqueda, filtros, estado vacío y distribución adaptable:
/// - Pantalla estrecha (< 720 px): lista de ancho completo.
/// - Pantalla amplia (>= 720 px): vista maestro-detalle (lista + panel de detalle).
class CitasListView extends StatelessWidget {
  const CitasListView({
    super.key,
    required this.controller,
    required this.onCrearCita,
    required this.onEditarCita,
    required this.onReprogramarCita,
    required this.onEliminarCita,
    required this.onToggleEstado,
  });

  final CitasController controller;
  final VoidCallback onCrearCita;
  final ValueChanged<Cita> onEditarCita;
  final ValueChanged<Cita> onReprogramarCita;
  final ValueChanged<Cita> onEliminarCita;
  final ValueChanged<Cita> onToggleEstado;

  @override
  Widget build(BuildContext context) {
    final citas = controller.citasFiltradas;

    return Column(
      children: [
        _FilterHeader(
          busqueda: controller.busqueda,
          filtroEstado: controller.filtroEstado,
          soloProximas: controller.soloProximas,
          onBusquedaChanged: controller.setBusqueda,
          onFiltroEstadoChanged: controller.setFiltroEstado,
          onSoloProximasChanged: controller.setSoloProximas,
        ),
        Expanded(
          child: citas.isEmpty
              ? _EmptyState(
                  hayFiltrosActivos: controller.filtroEstado != null ||
                      controller.soloProximas ||
                      controller.busqueda.trim().isNotEmpty,
                  onLimpiarFiltros: () {
                    controller.setFiltroEstado(null);
                    controller.setBusqueda('');
                  },
                  onCrearCita: onCrearCita,
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final esPantallaAmplia = constraints.maxWidth >= 720;
                    if (!esPantallaAmplia) {
                      return _buildList(
                        context: context,
                        citas: citas,
                        esPantallaAmplia: false,
                      );
                    }

                    final seleccionada = controller.selectedCita != null &&
                            citas.any((c) => c.id == controller.selectedCita!.id)
                        ? controller.selectedCita!
                        : citas.first;

                    return Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            flex: 5,
                            child: _buildList(
                              context: context,
                              citas: citas,
                              esPantallaAmplia: true,
                              selectedId: seleccionada.id,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            flex: 6,
                            child: CitaDetailPanel(
                              cita: seleccionada,
                              onToggleEstado: () =>
                                  onToggleEstado(seleccionada),
                              onReprogramar: () =>
                                  onReprogramarCita(seleccionada),
                              onEditar: () => onEditarCita(seleccionada),
                              onEliminar: () => onEliminarCita(seleccionada),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildList({
    required BuildContext context,
    required List<Cita> citas,
    required bool esPantallaAmplia,
    String? selectedId,
  }) {
    return ListView.separated(
      padding: esPantallaAmplia
          ? const EdgeInsets.only(bottom: 16)
          : const EdgeInsets.fromLTRB(16, 0, 16, 88),
      itemCount: citas.length,
      separatorBuilder: (context, index) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final cita = citas[index];
        final isSelected = esPantallaAmplia && cita.id == selectedId;
        return _CitaCard(
          cita: cita,
          isSelected: isSelected,
          onTap: () {
            controller.selectCita(cita.id);
            if (!esPantallaAmplia) {
              _mostrarDetalleModal(context, cita);
            }
          },
          onToggleEstado: () => onToggleEstado(cita),
        );
      },
    );
  }

  void _mostrarDetalleModal(BuildContext context, Cita cita) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: CitaDetailPanel(
            cita: cita,
            onToggleEstado: () {
              Navigator.of(sheetContext).pop();
              onToggleEstado(cita);
            },
            onReprogramar: () {
              Navigator.of(sheetContext).pop();
              onReprogramarCita(cita);
            },
            onEditar: () {
              Navigator.of(sheetContext).pop();
              onEditarCita(cita);
            },
            onEliminar: () {
              Navigator.of(sheetContext).pop();
              onEliminarCita(cita);
            },
          ),
        );
      },
    );
  }
}

class _FilterHeader extends StatefulWidget {
  const _FilterHeader({
    required this.busqueda,
    required this.filtroEstado,
    required this.soloProximas,
    required this.onBusquedaChanged,
    required this.onFiltroEstadoChanged,
    required this.onSoloProximasChanged,
  });

  final String busqueda;
  final EstadoCita? filtroEstado;
  final bool soloProximas;
  final ValueChanged<String> onBusquedaChanged;
  final ValueChanged<EstadoCita?> onFiltroEstadoChanged;
  final ValueChanged<bool> onSoloProximasChanged;

  @override
  State<_FilterHeader> createState() => _FilterHeaderState();
}

class _FilterHeaderState extends State<_FilterHeader> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.busqueda);
  }

  @override
  void didUpdateWidget(covariant _FilterHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.busqueda != _searchController.text) {
      _searchController.value = TextEditingValue(
        text: widget.busqueda,
        selection: TextSelection.collapsed(offset: widget.busqueda.length),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SearchBar(
            controller: _searchController,
            hintText: 'Buscar por tipo de atención, profesional o notas...',
            leading: const Icon(Icons.search),
            trailing: widget.busqueda.isNotEmpty
                ? [
                    IconButton(
                      tooltip: 'Limpiar búsqueda',
                      onPressed: () {
                        _searchController.clear();
                        widget.onBusquedaChanged('');
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ]
                : null,
            onChanged: widget.onBusquedaChanged,
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(
              Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('Todas'),
                selected: widget.filtroEstado == null && !widget.soloProximas,
                onSelected: (_) => widget.onFiltroEstadoChanged(null),
              ),
              FilterChip(
                key: const Key('filtro_proximas'),
                label: const Text('Próximas'),
                selected: widget.soloProximas,
                onSelected: (_) => widget.onSoloProximasChanged(true),
              ),
              FilterChip(
                label: const Text('Pendientes'),
                selected: widget.filtroEstado == EstadoCita.pendiente,
                onSelected: (_) =>
                    widget.onFiltroEstadoChanged(EstadoCita.pendiente),
              ),
              FilterChip(
                label: const Text('Realizadas'),
                selected: widget.filtroEstado == EstadoCita.realizada,
                onSelected: (_) =>
                    widget.onFiltroEstadoChanged(EstadoCita.realizada),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CitaCard extends StatelessWidget {
  const _CitaCard({
    required this.cita,
    required this.isSelected,
    required this.onTap,
    required this.onToggleEstado,
  });

  final Cita cita;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onToggleEstado;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final esRealizada = cita.estado == EstadoCita.realizada;
    final atrasada = cita.estaAtrasada();

    return Card(
      margin: EdgeInsets.zero,
      color: isSelected ? colorScheme.primaryContainer.withValues(alpha: 0.45) : null,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isSelected
            ? BorderSide(color: colorScheme.primary, width: 1.5)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconButton(
                tooltip: esRealizada
                    ? 'Marcar como pendiente'
                    : 'Marcar como realizada',
                onPressed: onToggleEstado,
                icon: Icon(
                  esRealizada
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: esRealizada
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cita.tipoAtencion,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            esRealizada ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      DateFormatters.formatFechaHora(cita.fechaHora),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (cita.profesional.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        cita.profesional,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Chip(
                label: Text(atrasada ? 'Atrasada' : cita.estado.etiqueta),
                visualDensity: VisualDensity.compact,
                backgroundColor: atrasada
                    ? colorScheme.errorContainer
                    : esRealizada
                        ? colorScheme.secondaryContainer
                        : colorScheme.tertiaryContainer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.hayFiltrosActivos,
    required this.onLimpiarFiltros,
    required this.onCrearCita,
  });

  final bool hayFiltrosActivos;
  final VoidCallback onLimpiarFiltros;
  final VoidCallback onCrearCita;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              hayFiltrosActivos
                  ? Icons.filter_list_off
                  : Icons.event_available_outlined,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.6),
            ),
            const SizedBox(height: 16),
            Text(
              hayFiltrosActivos
                  ? 'No hay citas que coincidan con tu filtro'
                  : 'Aún no tienes citas registradas',
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              hayFiltrosActivos
                  ? 'Prueba limpiar los filtros o buscar con otros términos.'
                  : 'Registra tu próxima cita médica o control preventivo para comenzar.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (hayFiltrosActivos)
              OutlinedButton.icon(
                onPressed: onLimpiarFiltros,
                icon: const Icon(Icons.clear_all),
                label: const Text('Limpiar filtros'),
              )
            else
              FilledButton.icon(
                onPressed: onCrearCita,
                icon: const Icon(Icons.add),
                label: const Text('Registrar primera cita'),
              ),
          ],
        ),
      ),
    );
  }
}
