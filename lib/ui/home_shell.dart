import 'package:flutter/material.dart';
import '../../models/cita.dart';
import '../../repositories/cita_repository.dart';
import '../../state/citas_controller.dart';
import 'widgets/citas_skeleton.dart';
import 'views/cita_form_screen.dart';
import 'views/citas_list_view.dart';
import 'views/resumen_view.dart';

/// Contenedor principal adaptable:
/// - Pantalla estrecha: NavigationBar inferior + FAB.
/// - Pantalla amplia: NavigationRail lateral + botón de nueva cita.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller});

  final CitasController controller;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _mostrarMensaje(String texto, {bool esError = false}) {
    if (!mounted) return;
    final colorScheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: esError ? colorScheme.error : null,
      ),
    );
  }

  Future<void> _ejecutarAccion(
    Future<void> Function() accion, {
    required String exitoMensaje,
  }) async {
    try {
      await accion();
      _mostrarMensaje(exitoMensaje);
    } on CitaRepositoryException catch (e) {
      _mostrarMensaje(e.mensaje, esError: true);
    } catch (_) {
      _mostrarMensaje(
        'Ocurrió un error inesperado al procesar la cita.',
        esError: true,
      );
    }
  }

  Future<void> _abrirFormularioNuevo() async {
    final result = await Navigator.of(context).push<CitaFormResult>(
      MaterialPageRoute(builder: (_) => const CitaFormScreen()),
    );
    if (result != null) {
      await _ejecutarAccion(
        () => widget.controller.agregarCita(
          tipoAtencion: result.tipoAtencion,
          fechaHora: result.fechaHora,
          profesional: result.profesional,
          notas: result.notas,
        ),
        exitoMensaje: 'Cita registrada correctamente.',
      );
    }
  }

  Future<void> _abrirFormularioEdicion(Cita cita) async {
    final result = await Navigator.of(context).push<CitaFormResult>(
      MaterialPageRoute(
        builder: (_) => CitaFormScreen(citaExistente: cita),
      ),
    );
    if (result != null) {
      await _ejecutarAccion(
        () => widget.controller.actualizarCita(
          cita.copyWith(
            tipoAtencion: result.tipoAtencion,
            fechaHora: result.fechaHora,
            profesional: result.profesional,
            notas: result.notas,
          ),
        ),
        exitoMensaje: 'Cita actualizada.',
      );
    }
  }

  Future<void> _reprogramarCita(Cita cita) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final citaDate = DateTime(
      cita.fechaHora.year,
      cita.fechaHora.month,
      cita.fechaHora.day,
    );
    final initial = citaDate.isAfter(today) ? citaDate : today;
    final firstDate = DateTime(now.year - 1);
    final baseLastDate = DateTime(now.year + 3);
    final lastDate = initial.isAfter(baseLastDate) ? initial : baseLastDate;

    final nuevaFecha = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (nuevaFecha == null || !mounted) return;

    final nuevaHora = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: cita.fechaHora.hour,
        minute: cita.fechaHora.minute,
      ),
    );
    if (nuevaHora == null) return;

    final fechaFinal = DateTime(
      nuevaFecha.year,
      nuevaFecha.month,
      nuevaFecha.day,
      nuevaHora.hour,
      nuevaHora.minute,
    );

    await _ejecutarAccion(
      () => widget.controller.reprogramarCita(cita.id, fechaFinal),
      exitoMensaje: 'Cita reprogramada.',
    );
  }

  Future<void> _toggleEstado(Cita cita) async {
    final nuevoTexto = cita.estado == EstadoCita.pendiente
        ? 'Cita marcada como realizada.'
        : 'Cita marcada como pendiente.';
    await _ejecutarAccion(
      () => widget.controller.toggleEstado(cita.id),
      exitoMensaje: nuevoTexto,
    );
  }

  Future<void> _confirmarEliminar(Cita cita) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar cita'),
        content: Text(
          '¿Deseas eliminar la cita "${cita.tipoAtencion}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await _ejecutarAccion(
        () => widget.controller.eliminarCita(cita.id),
        exitoMensaje: 'Cita eliminada.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final cuerpo = widget.controller.cargando
            ? const CitasSkeleton()
            : widget.controller.errorCarga != null
                ? _ErrorCargaView(
                    mensaje: widget.controller.errorCarga!,
                    onReintentar: widget.controller.cargar,
                    onRestablecerDemo: widget.controller.soportaRestablecerDemo
                        ? widget.controller.restablecerDemo
                        : null,
                  )
                : _selectedIndex == 0
                    ? CitasListView(
                        controller: widget.controller,
                        onCrearCita: _abrirFormularioNuevo,
                        onEditarCita: _abrirFormularioEdicion,
                        onReprogramarCita: _reprogramarCita,
                        onEliminarCita: _confirmarEliminar,
                        onToggleEstado: _toggleEstado,
                      )
                    : ResumenView(controller: widget.controller);

        return LayoutBuilder(
          builder: (context, constraints) {
            final esPantallaAmplia = constraints.maxWidth >= 720;

            return Scaffold(
              appBar: AppBar(
                title: const Text('Salud — Citas y Controles'),
                actions: [
                  IconButton(
                    tooltip: 'Actualizar citas',
                    onPressed: widget.controller.cargando
                        ? null
                        : widget.controller.cargar,
                    icon: const Icon(Icons.refresh),
                  ),
                  if (esPantallaAmplia)
                    Padding(
                      padding: const EdgeInsets.only(right: 16),
                      child: FilledButton.icon(
                        key: const Key('boton_nueva_cita'),
                        onPressed: _abrirFormularioNuevo,
                        icon: const Icon(Icons.add),
                        label: const Text('Nueva cita'),
                      ),
                    ),
                ],
              ),
              body: esPantallaAmplia
                  ? Row(
                      children: [
                        NavigationRail(
                          selectedIndex: _selectedIndex,
                          onDestinationSelected: (index) {
                            setState(() => _selectedIndex = index);
                          },
                          labelType: NavigationRailLabelType.all,
                          destinations: const [
                            NavigationRailDestination(
                              icon: Icon(Icons.calendar_month_outlined),
                              selectedIcon: Icon(Icons.calendar_month),
                              label: Text('Citas'),
                            ),
                            NavigationRailDestination(
                              icon: Icon(Icons.analytics_outlined),
                              selectedIcon: Icon(Icons.analytics),
                              label: Text('Resumen'),
                            ),
                          ],
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: cuerpo),
                      ],
                    )
                  : cuerpo,
              bottomNavigationBar: esPantallaAmplia
                  ? null
                  : NavigationBar(
                      selectedIndex: _selectedIndex,
                      onDestinationSelected: (index) {
                        setState(() => _selectedIndex = index);
                      },
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.calendar_month_outlined),
                          selectedIcon: Icon(Icons.calendar_month),
                          label: 'Citas',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.analytics_outlined),
                          selectedIcon: Icon(Icons.analytics),
                          label: 'Resumen',
                        ),
                      ],
                    ),
              floatingActionButton: esPantallaAmplia
                  ? null
                  : FloatingActionButton.extended(
                      key: const Key('boton_nueva_cita'),
                      onPressed: _abrirFormularioNuevo,
                      icon: const Icon(Icons.add),
                      label: const Text('Nueva cita'),
                    ),
            );
          },
        );
      },
    );
  }
}

class _ErrorCargaView extends StatelessWidget {
  const _ErrorCargaView({
    required this.mensaje,
    required this.onReintentar,
    this.onRestablecerDemo,
  });

  final String mensaje;
  final VoidCallback onReintentar;
  final VoidCallback? onRestablecerDemo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 56,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                'Error al cargar las citas',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                mensaje,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: onReintentar,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                  if (onRestablecerDemo != null)
                    OutlinedButton.icon(
                      onPressed: onRestablecerDemo,
                      icon: const Icon(Icons.restore),
                      label: const Text('Restablecer demo'),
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
