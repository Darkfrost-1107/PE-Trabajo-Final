import 'package:flutter/material.dart';
import '../../models/cita.dart';
import '../../state/citas_controller.dart';
import '../../utils/date_formatters.dart';

/// Vista de resumen con el indicador de citas realizadas y pendientes en el período.
class ResumenView extends StatelessWidget {
  const ResumenView({super.key, required this.controller});

  final CitasController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final pendientes = controller.pendientesEnPeriodo;
    final realizadas = controller.realizadasEnPeriodo;
    final total = pendientes + realizadas;
    final progreso = total == 0 ? 0.0 : realizadas / total;

    final proximasPendientes = controller.citasEnPeriodo
        .where((c) => c.estado == EstadoCita.pendiente)
        .toList()
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Resumen de controles',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Indicador de citas realizadas y pendientes — ${controller.periodoResumen.etiqueta.toLowerCase()}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<PeriodoResumen>(
                segments: PeriodoResumen.values
                    .map(
                      (p) => ButtonSegment<PeriodoResumen>(
                        value: p,
                        label: Text(
                          p.etiquetaCorta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        tooltip: p.etiqueta,
                      ),
                    )
                    .toList(),
                selected: {controller.periodoResumen},
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    controller.setPeriodoResumen(selection.first);
                  }
                },
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final esAmplio = constraints.maxWidth >= 560;
                  final cards = [
                    _KpiCard(
                      titulo: 'Citas pendientes',
                      valor: pendientes.toString(),
                      icono: Icons.schedule,
                      colorFondo: colorScheme.tertiaryContainer,
                      colorTexto: colorScheme.onTertiaryContainer,
                    ),
                    _KpiCard(
                      titulo: 'Citas realizadas',
                      valor: realizadas.toString(),
                      icono: Icons.check_circle_outline,
                      colorFondo: colorScheme.secondaryContainer,
                      colorTexto: colorScheme.onSecondaryContainer,
                    ),
                    _KpiCard(
                      titulo: 'Citas atrasadas',
                      valor: controller.atrasadasEnPeriodo.toString(),
                      icono: Icons.warning_amber_rounded,
                      colorFondo: colorScheme.errorContainer,
                      colorTexto: colorScheme.onErrorContainer,
                    ),
                  ];

                  if (esAmplio) {
                    return Row(
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(width: 16),
                          Expanded(child: cards[i]),
                        ],
                      ],
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(height: 12),
                        cards[i],
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Cumplimiento del período',
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$realizadas de $total (${(progreso * 100).round()}%)',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: progreso,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Próximas citas pendientes en el período',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
              if (proximasPendientes.isEmpty)
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'No hay citas pendientes en el período seleccionado.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ...proximasPendientes.map(
                  (cita) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.event_note),
                      title: Text(cita.tipoAtencion),
                      subtitle: Text(
                        cita.profesional.isNotEmpty
                            ? '${DateFormatters.formatFechaHora(cita.fechaHora)}\n${cita.profesional}'
                            : DateFormatters.formatFechaHora(cita.fechaHora),
                      ),
                      isThreeLine: cita.profesional.isNotEmpty,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.titulo,
    required this.valor,
    required this.icono,
    required this.colorFondo,
    required this.colorTexto,
  });

  final String titulo;
  final String valor;
  final IconData icono;
  final Color colorFondo;
  final Color colorTexto;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      color: colorFondo,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icono, size: 32, color: colorTexto),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    valor,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colorTexto,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorTexto,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
