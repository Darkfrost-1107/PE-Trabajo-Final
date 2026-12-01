import 'package:flutter/material.dart';
import '../../models/cita.dart';
import '../../utils/date_formatters.dart';

/// Resultado devuelto por el formulario al crear o editar una cita.
class CitaFormResult {
  const CitaFormResult({
    required this.tipoAtencion,
    required this.fechaHora,
    required this.profesional,
    required this.notas,
  });

  final String tipoAtencion;
  final DateTime fechaHora;
  final String profesional;
  final String notas;
}

/// Vista de formulario para registrar una nueva cita o editar una existente.
class CitaFormScreen extends StatefulWidget {
  const CitaFormScreen({super.key, this.citaExistente});

  final Cita? citaExistente;

  @override
  State<CitaFormScreen> createState() => _CitaFormScreenState();
}

class _CitaFormScreenState extends State<CitaFormScreen> {
  static const List<String> _sugerenciasTipo = [
    'Control Preventivo Anual',
    'Medicina General',
    'Odontología',
    'Laboratorio Clínico',
    'Oftalmología',
    'Cardiología',
  ];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tipoController;
  late final TextEditingController _profesionalController;
  late final TextEditingController _notasController;

  DateTime? _fechaSeleccionada;
  TimeOfDay? _horaSeleccionada;
  String? _errorFechaHora;
  bool _intentoGuardar = false;

  bool get _esEdicion => widget.citaExistente != null;

  @override
  void initState() {
    super.initState();
    final existente = widget.citaExistente;
    _tipoController = TextEditingController(text: existente?.tipoAtencion ?? '');
    _profesionalController = TextEditingController(
      text: existente?.profesional ?? '',
    );
    _notasController = TextEditingController(text: existente?.notas ?? '');

    if (existente != null) {
      _fechaSeleccionada = DateTime(
        existente.fechaHora.year,
        existente.fechaHora.month,
        existente.fechaHora.day,
      );
      _horaSeleccionada = TimeOfDay(
        hour: existente.fechaHora.hour,
        minute: existente.fechaHora.minute,
      );
    }
  }

  @override
  void dispose() {
    _tipoController.dispose();
    _profesionalController.dispose();
    _notasController.dispose();
    super.dispose();
  }

  Future<void> _seleccionarFecha() async {
    final now = DateTime.now();
    final defaultInitial = DateTime(now.year, now.month, now.day)
        .add(const Duration(days: 1));
    final initial = _fechaSeleccionada ?? defaultInitial;
    final baseFirst = DateTime(now.year - 1);
    final baseLast = DateTime(now.year + 3);
    final firstDate = initial.isBefore(baseFirst) ? initial : baseFirst;
    final lastDate = initial.isAfter(baseLast) ? initial : baseLast;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked != null) {
      setState(() {
        _fechaSeleccionada = picked;
        _horaSeleccionada ??= const TimeOfDay(hour: 9, minute: 0);
        _errorFechaHora = null;
      });
    }
  }

  Future<void> _seleccionarHora() async {
    final initial = _horaSeleccionada ?? const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked != null) {
      setState(() {
        _horaSeleccionada = picked;
        _errorFechaHora = null;
      });
    }
  }

  void _guardar() {
    if (!_intentoGuardar) {
      setState(() => _intentoGuardar = true);
    }

    final formValido = _formKey.currentState?.validate() ?? false;

    if (_fechaSeleccionada == null || _horaSeleccionada == null) {
      setState(() {
        _errorFechaHora = _fechaSeleccionada == null && _horaSeleccionada == null
            ? 'Debes seleccionar la fecha y la hora de la cita.'
            : _fechaSeleccionada == null
                ? 'Debes seleccionar la fecha de la cita.'
                : 'Debes seleccionar la hora de la cita.';
      });
      return;
    }

    if (!formValido) return;

    final fechaHora = DateTime(
      _fechaSeleccionada!.year,
      _fechaSeleccionada!.month,
      _fechaSeleccionada!.day,
      _horaSeleccionada!.hour,
      _horaSeleccionada!.minute,
    );

    Navigator.of(context).pop(
      CitaFormResult(
        tipoAtencion: _tipoController.text.trim(),
        fechaHora: fechaHora,
        profesional: _profesionalController.text.trim(),
        notas: _notasController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String fechaPreview;
    if (_fechaSeleccionada != null && _horaSeleccionada != null) {
      fechaPreview = DateFormatters.formatFechaHora(
        DateTime(
          _fechaSeleccionada!.year,
          _fechaSeleccionada!.month,
          _fechaSeleccionada!.day,
          _horaSeleccionada!.hour,
          _horaSeleccionada!.minute,
        ),
      );
    } else if (_fechaSeleccionada != null) {
      fechaPreview =
          '${DateFormatters.formatFecha(_fechaSeleccionada!)} • Falta elegir hora';
    } else if (_horaSeleccionada != null) {
      final hh = _horaSeleccionada!.hour.toString().padLeft(2, '0');
      final mm = _horaSeleccionada!.minute.toString().padLeft(2, '0');
      fechaPreview = 'Falta elegir fecha • $hh:$mm';
    } else {
      fechaPreview = 'Sin fecha ni hora seleccionada';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(_esEdicion ? 'Editar cita' : 'Registrar nueva cita'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              autovalidateMode: _intentoGuardar
                  ? AutovalidateMode.onUserInteraction
                  : AutovalidateMode.disabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: const Key('campo_tipo_atencion'),
                    controller: _tipoController,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de atención *',
                      hintText: 'Ej. Control Preventivo Anual',
                      prefixIcon: Icon(Icons.medical_information_outlined),
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    validator: (value) {
                      final texto = value?.trim() ?? '';
                      if (texto.isEmpty) {
                        return 'Ingresa el tipo de atención.';
                      }
                      if (texto.length < 3) {
                        return 'Debe tener al menos 3 caracteres.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _sugerenciasTipo.map((sugerencia) {
                      return ActionChip(
                        label: Text(sugerencia),
                        onPressed: () {
                          setState(() {
                            _tipoController.text = sugerencia;
                          });
                          if (_intentoGuardar) {
                            _formKey.currentState?.validate();
                          }
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Fecha y hora *',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    margin: EdgeInsets.zero,
                    color: _errorFechaHora != null
                        ? theme.colorScheme.errorContainer.withValues(alpha: 0.4)
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            fechaPreview,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                key: const Key('boton_fecha'),
                                onPressed: _seleccionarFecha,
                                icon: const Icon(Icons.calendar_today),
                                label: Text(
                                  _fechaSeleccionada == null
                                      ? 'Elegir fecha'
                                      : 'Cambiar fecha',
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const Key('boton_hora'),
                                onPressed: _seleccionarHora,
                                icon: const Icon(Icons.access_time),
                                label: Text(
                                  _horaSeleccionada == null
                                      ? 'Elegir hora'
                                      : 'Cambiar hora',
                                ),
                              ),
                            ],
                          ),
                          if (_errorFechaHora != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _errorFechaHora!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    key: const Key('campo_profesional'),
                    controller: _profesionalController,
                    decoration: const InputDecoration(
                      labelText: 'Profesional o centro médico (opcional)',
                      hintText: 'Ej. Dra. Sofía Mendoza',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('campo_notas'),
                    controller: _notasController,
                    decoration: const InputDecoration(
                      labelText: 'Notas o indicaciones (opcional)',
                      hintText: 'Ej. Acudir en ayunas o llevar exámenes previos',
                      prefixIcon: Icon(Icons.notes_outlined),
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const Key('boton_guardar_cita'),
                    onPressed: _guardar,
                    icon: const Icon(Icons.save_outlined),
                    label: Text(
                      _esEdicion ? 'Guardar cambios' : 'Registrar cita',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
