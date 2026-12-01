import 'package:flutter/foundation.dart';
import '../models/cita.dart';
import '../services/cita_storage.dart';

/// Períodos disponibles para el indicador de resumen.
enum PeriodoResumen {
  semana('Últimos y próximos 7 días'),
  mes('Este mes'),
  todos('Todo el período');

  const PeriodoResumen(this.etiqueta);
  final String etiqueta;
}

/// Controlador de estado para gestionar las citas, filtros, resumen y persistencia.
class CitasController extends ChangeNotifier {
  CitasController({CitaStorage? storage})
      : _storage = storage ?? CitaStorage();

  final CitaStorage _storage;

  List<Cita> _citas = [];
  bool _cargando = true;
  EstadoCita? _filtroEstado;
  String _busqueda = '';
  PeriodoResumen _periodoResumen = PeriodoResumen.mes;
  String? _selectedCitaId;

  List<Cita> get citas => List.unmodifiable(_citas);
  bool get cargando => _cargando;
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
    return _citas.where((cita) {
      return switch (_periodoResumen) {
        PeriodoResumen.semana =>
          cita.fechaHora.isAfter(now.subtract(const Duration(days: 7))) &&
              cita.fechaHora.isBefore(now.add(const Duration(days: 7))),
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
    notifyListeners();
    try {
      _citas = await _storage.loadCitas();
      _citas.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
      if (_citas.isNotEmpty && _selectedCitaId == null) {
        _selectedCitaId = _citas.first.id;
      }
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

  Future<Cita> agregarCita({
    required String tipoAtencion,
    required DateTime fechaHora,
    String profesional = '',
    String notas = '',
  }) async {
    final nueva = Cita(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      tipoAtencion: tipoAtencion.trim(),
      fechaHora: fechaHora,
      estado: EstadoCita.pendiente,
      profesional: profesional.trim(),
      notas: notas.trim(),
    );
    _citas = [..._citas, nueva];
    _selectedCitaId = nueva.id;
    await _storage.saveCitas(_citas);
    notifyListeners();
    return nueva;
  }

  Future<void> actualizarCita(Cita actualizada) async {
    _citas = _citas
        .map((c) => c.id == actualizada.id ? actualizada : c)
        .toList();
    await _storage.saveCitas(_citas);
    notifyListeners();
  }

  Future<void> toggleEstado(String id) async {
    _citas = _citas.map((c) {
      if (c.id != id) return c;
      final nuevoEstado = c.estado == EstadoCita.pendiente
          ? EstadoCita.realizada
          : EstadoCita.pendiente;
      return c.copyWith(estado: nuevoEstado);
    }).toList();
    await _storage.saveCitas(_citas);
    notifyListeners();
  }

  Future<void> reprogramarCita(String id, DateTime nuevaFechaHora) async {
    _citas = _citas.map((c) {
      if (c.id != id) return c;
      return c.copyWith(
        fechaHora: nuevaFechaHora,
        estado: EstadoCita.pendiente,
      );
    }).toList();
    await _storage.saveCitas(_citas);
    notifyListeners();
  }

  Future<void> eliminarCita(String id) async {
    _citas = _citas.where((c) => c.id != id).toList();
    if (_selectedCitaId == id) {
      _selectedCitaId = _citas.isNotEmpty ? _citas.first.id : null;
    }
    await _storage.saveCitas(_citas);
    notifyListeners();
  }
}
