import 'package:flutter/foundation.dart';
import '../models/cita.dart';
import '../services/cita_storage.dart';

/// Períodos disponibles para el indicador de resumen.
enum PeriodoResumen {
  semana('Últimos y próximos 7 días', '7 días'),
  mes('Este mes', 'Este mes'),
  todos('Todo el período', 'Todos');

  const PeriodoResumen(this.etiqueta, this.etiquetaCorta);
  final String etiqueta;
  final String etiquetaCorta;
}

/// Controlador de estado para gestionar las citas, filtros, resumen y persistencia.
class CitasController extends ChangeNotifier {
  CitasController({CitaStorage? storage})
      : _storage = storage ?? CitaStorage();

  static int _idSequence = 0;

  final CitaStorage _storage;

  List<Cita> _citas = [];
  bool _cargando = true;
  String? _errorCarga;
  EstadoCita? _filtroEstado;
  String _busqueda = '';
  PeriodoResumen _periodoResumen = PeriodoResumen.mes;
  String? _selectedCitaId;

  List<Cita> get citas => List.unmodifiable(_citas);
  bool get cargando => _cargando;
  String? get errorCarga => _errorCarga;
  EstadoCita? get filtroEstado => _filtroEstado;
  String get busqueda => _busqueda;
  PeriodoResumen get periodoResumen => _periodoResumen;

  List<Cita> get citasFiltradas {
    final query = _busqueda.trim().toLowerCase();
    final filtered = _citas.where((cita) {
      if (_filtroEstado != null && cita.estado != _filtroEstado) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchTipo = cita.tipoAtencion.toLowerCase().contains(query);
        final matchProf = cita.profesional.toLowerCase().contains(query);
        final matchNotas = cita.notas.toLowerCase().contains(query);
        return matchTipo || matchProf || matchNotas;
      }
      return true;
    }).toList();

    filtered.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    return filtered;
  }

  Cita? get selectedCita {
    if (_selectedCitaId == null) return null;
    for (final c in _citas) {
      if (c.id == _selectedCitaId) return c;
    }
    return null;
  }

  List<Cita> get citasEnPeriodo {
    final now = DateTime.now();
    final hoyInicio = DateTime(now.year, now.month, now.day);
    final semanaInicio = hoyInicio.subtract(const Duration(days: 7));
    final semanaFin = hoyInicio.add(const Duration(days: 8));

    return _citas.where((cita) {
      return switch (_periodoResumen) {
        PeriodoResumen.semana =>
          !cita.fechaHora.isBefore(semanaInicio) &&
              cita.fechaHora.isBefore(semanaFin),
        PeriodoResumen.mes =>
          cita.fechaHora.year == now.year && cita.fechaHora.month == now.month,
        PeriodoResumen.todos => true,
      };
    }).toList();
  }

  int get pendientesEnPeriodo =>
      citasEnPeriodo.where((c) => c.estado == EstadoCita.pendiente).length;

  int get realizadasEnPeriodo =>
      citasEnPeriodo.where((c) => c.estado == EstadoCita.realizada).length;

  Future<void> cargar() async {
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      final cargadas = await _storage.loadCitas();
      cargadas.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
      _citas = cargadas;
      if (_citas.isNotEmpty &&
          (_selectedCitaId == null ||
              !_citas.any((c) => c.id == _selectedCitaId))) {
        _selectedCitaId = _citas.first.id;
      }
    } catch (_) {
      _errorCarga =
          'No se pudieron leer las citas guardadas en este dispositivo.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<void> restablecerDemo() async {
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      final demo = await _storage.resetDemoCitas();
      demo.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
      _citas = demo;
      _selectedCitaId = _citas.isNotEmpty ? _citas.first.id : null;
    } catch (_) {
      _errorCarga = 'No se pudieron restablecer los datos de demostración.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void setFiltroEstado(EstadoCita? estado) {
    _filtroEstado = estado;
    notifyListeners();
  }

  void setBusqueda(String value) {
    _busqueda = value;
    notifyListeners();
  }

  void setPeriodoResumen(PeriodoResumen periodo) {
    _periodoResumen = periodo;
    notifyListeners();
  }

  void selectCita(String? id) {
    _selectedCitaId = id;
    notifyListeners();
  }

  String _generarId() {
    _idSequence += 1;
    return '${DateTime.now().microsecondsSinceEpoch}_$_idSequence';
  }

  Future<void> _persistir(
    List<Cita> siguientes, {
    String? selectedId,
    bool actualizarSelected = false,
  }) async {
    final ordenadas = List<Cita>.from(siguientes)
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
    await _storage.saveCitas(ordenadas);
    _citas = ordenadas;
    if (actualizarSelected) {
      _selectedCitaId = selectedId;
    }
    notifyListeners();
  }

  Future<Cita> agregarCita({
    required String tipoAtencion,
    required DateTime fechaHora,
    String profesional = '',
    String notas = '',
  }) async {
    final nueva = Cita(
      id: _generarId(),
      tipoAtencion: tipoAtencion.trim(),
      fechaHora: fechaHora,
      estado: EstadoCita.pendiente,
      profesional: profesional.trim(),
      notas: notas.trim(),
    );
    await _persistir(
      [..._citas, nueva],
      selectedId: nueva.id,
      actualizarSelected: true,
    );
    return nueva;
  }

  Future<void> actualizarCita(Cita actualizada) async {
    final siguientes = _citas
        .map((c) => c.id == actualizada.id ? actualizada : c)
        .toList();
    await _persistir(siguientes);
  }

  Future<void> toggleEstado(String id) async {
    final siguientes = _citas.map((c) {
      if (c.id != id) return c;
      final nuevoEstado = c.estado == EstadoCita.pendiente
          ? EstadoCita.realizada
          : EstadoCita.pendiente;
      return c.copyWith(estado: nuevoEstado);
    }).toList();
    await _persistir(siguientes);
  }

  Future<void> reprogramarCita(String id, DateTime nuevaFechaHora) async {
    final siguientes = _citas.map((c) {
      if (c.id != id) return c;
      return c.copyWith(
        fechaHora: nuevaFechaHora,
        estado: EstadoCita.pendiente,
      );
    }).toList();
    await _persistir(siguientes);
  }

  Future<void> eliminarCita(String id) async {
    final siguientes = _citas.where((c) => c.id != id).toList();
    final nuevoSelected = _selectedCitaId == id
        ? (siguientes.isNotEmpty ? siguientes.first.id : null)
        : _selectedCitaId;
    await _persistir(
      siguientes,
      selectedId: nuevoSelected,
      actualizarSelected: _selectedCitaId == id,
    );
  }
}
