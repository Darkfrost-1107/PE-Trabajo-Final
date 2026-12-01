import 'package:flutter/material.dart';
import '../../models/cita.dart';
import '../../utils/date_formatters.dart';

/// Panel reutilizable que muestra el detalle de una cita y sus acciones rápidas.
/// Se utiliza en el panel derecho en pantallas amplias y en una hoja modal en móvil.
class CitaDetailPanel extends StatelessWidget {
  const CitaDetailPanel({
    super.key,
    required this.cita,
    required this.onToggleEstado,
    required this.onReprogramar,
    required this.onEditar,
    required this.onEliminar,
  });

  final Cita cita;
  final VoidCallback onToggleEstado;
  final VoidCallback onReprogramar;
  final VoidCallback onEditar;
  final VoidCallback onEliminar;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final esRealizada = cita.estado == EstadoCita.realizada;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      cita.tipoAtencion,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Chip(
                    avatar: Icon(
                      esRealizada ? Icons.check_circle : Icons.schedule,
                      size: 18,
                      color: esRealizada
                          ? colorScheme.onSecondaryContainer
                          : colorScheme.onTertiaryContainer,
                    ),
                    label: Text(cita.estado.etiqueta),
                    backgroundColor: esRealizada
                        ? colorScheme.secondaryContainer
                        : colorScheme.tertiaryContainer,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _InfoRow(
                icon: Icons.calendar_today,
                label: 'Fecha y hora',
                value: DateFormatters.formatFechaHora(cita.fechaHora),
              ),
              if (cita.profesional.isNotEmpty) ...[
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.medical_services_outlined,
                  label: 'Profesional / Centro',
                  value: cita.profesional,
                ),
              ],
              if (cita.notas.isNotEmpty) ...[
                const SizedBox(height: 12),
                _InfoRow(
                  icon: Icons.notes_outlined,
                  label: 'Notas',
                  value: cita.notas,
                ),
              ],
              const Divider(height: 32),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton.icon(
                    onPressed: onToggleEstado,
                    icon: Icon(
                      esRealizada ? Icons.undo : Icons.check_circle_outline,
                    ),
                    label: Text(
                      esRealizada
                          ? 'Marcar como pendiente'
                          : 'Marcar como realizada',
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: onReprogramar,
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: const Text('Reprogramar'),
                  ),
                  OutlinedButton.icon(
                    onPressed: onEditar,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar'),
                  ),
                  TextButton.icon(
                    onPressed: onEliminar,
                    icon: Icon(Icons.delete_outline, color: colorScheme.error),
                    label: Text(
                      'Eliminar',
                      style: TextStyle(color: colorScheme.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(value, style: theme.textTheme.bodyLarge),
            ],
          ),
        ),
      ],
    );
  }
}
