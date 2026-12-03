import 'package:flutter/foundation.dart';
import '../models/cita.dart';
import '../repositories/api_cita_repository.dart';
import '../repositories/cita_repository.dart';
import '../repositories/local_cita_repository.dart';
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

/// Controlador de estado para gestionar las citas, filtros, resumen y repositorio.
class CitasController extends ChangeNotifier {
  CitasController({CitaRepository? repository, CitaStorage? storage})
      : _repository = repository ??
            (storage != null
                ? LocalCitaRepository(storage: storage)
                : ApiCitaRepository());

  final CitaRepository _repository;

  List<Cita> _citas = [];
  bool _cargando = true;
  String? _errorCarga;
  EstadoCita? _filtroEstado;
  bool _soloProximas = false;
  String _busqueda = '';
  PeriodoResumen _periodoResumen = PeriodoResumen.mes;
  String? _selectedCitaId;

  bool get soportaRestablecerDemo => _repository.soportaRestablecerDemo;

  List<Cita> get citas => List.unmodifiable(_citas);
  bool get cargando => _cargando;
  String? get errorCarga => _errorCarga;
  EstadoCita? get filtroEstado => _filtroEstado;
  bool get soloProximas => _soloProximas;
  String get busqueda => _busqueda;
  PeriodoResumen get periodoResumen => _periodoResumen;

  List<Cita> get citasFiltradas {
    final query = _busqueda.trim().toLowerCase();
    final ahora = DateTime.now();
    final filtered = _citas.where((cita) {
      if (_filtroEstado != null && cita.estado != _filtroEstado) {
        return false;
      }
      if (_soloProximas && !cita.esProxima(ahora)) {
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

  /// Citas pendientes del período cuya fecha ya pasó (subconjunto de pendientes).
  int get atrasadasEnPeriodo {
    final ahora = DateTime.now();
    return citasEnPeriodo.where((c) => c.estaAtrasada(ahora)).length;
  }

  Future<void> cargar() async {
    _cargando = true;
    _errorCarga = null;
    notifyListeners();
    try {
      final cargadas = await _repository.listarCitas();
      cargadas.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
      _citas = cargadas;
      if (_citas.isNotEmpty &&
          (_selectedCitaId == null ||
              !_citas.any((c) => c.id == _selectedCitaId))) {
        _selectedCitaId = _citas.first.id;
      }
    } on CitaRepositoryException catch (e) {
      _errorCarga = e.mensaje;
    } catch (_) {
      _errorCarga = 'No se pudieron cargar las citas.';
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
      final demo = await _repository.restablecerDemo();
      demo.sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
      _citas = demo;
      _selectedCitaId = _citas.isNotEmpty ? _citas.first.id : null;
    } on CitaRepositoryException catch (e) {
      _errorCarga = e.mensaje;
    } catch (_) {
      _errorCarga = 'No se pudieron restablecer los datos de demostración.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  void setFiltroEstado(EstadoCita? estado) {
    _filtroEstado = estado;
    _soloProximas = false;
    notifyListeners();
  }

  /// Muestra solo citas pendientes cuya fecha aún no pasó. Excluye el filtro por estado.
  void setSoloProximas(bool value) {
    _soloProximas = value;
    if (value) _filtroEstado = null;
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

  void _aplicarLista(
    List<Cita> siguientes, {
    String? selectedId,
    bool actualizarSelected = false,
  }) {
    final ordenadas = List<Cita>.from(siguientes)
      ..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));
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
    final nueva = await _repository.crearCita(
      tipoAtencion: tipoAtencion,
      fechaHora: fechaHora,
      profesional: profesional,
      notas: notas,
    );
    _aplicarLista(
      [..._citas, nueva],
      selectedId: nueva.id,
      actualizarSelected: true,
    );
    return nueva;
  }

  Future<void> actualizarCita(Cita actualizada) async {
    final guardada = await _repository.actualizarCita(actualizada);
    final siguientes = _citas
        .map((c) => c.id == guardada.id ? guardada : c)
        .toList();
    _aplicarLista(siguientes);
  }

  Future<void> toggleEstado(String id) async {
    final index = _citas.indexWhere((c) => c.id == id);
    if (index == -1) return;
    final actual = _citas[index];
    final nuevoEstado = actual.estado == EstadoCita.pendiente
        ? EstadoCita.realizada
        : EstadoCita.pendiente;
    final guardada = await _repository.cambiarEstado(id, nuevoEstado);
    final siguientes = _citas
        .map((c) => c.id == guardada.id ? guardada : c)
        .toList();
    _aplicarLista(siguientes);
  }

  Future<void> reprogramarCita(String id, DateTime nuevaFechaHora) async {
    final guardada = await _repository.reprogramarCita(id, nuevaFechaHora);
    final siguientes = _citas
        .map((c) => c.id == guardada.id ? guardada : c)
        .toList();
    _aplicarLista(siguientes);
  }

  Future<void> eliminarCita(String id) async {
    await _repository.eliminarCita(id);
    final siguientes = _citas.where((c) => c.id != id).toList();
    final nuevoSelected = _selectedCitaId == id
        ? (siguientes.isNotEmpty ? siguientes.first.id : null)
        : _selectedCitaId;
    _aplicarLista(
      siguientes,
      selectedId: nuevoSelected,
      actualizarSelected: _selectedCitaId == id,
    );
  }
}
