import '../models/cita.dart';
import '../services/cita_storage.dart';
import 'cita_repository.dart';

/// Implementación local de [CitaRepository] respaldada por [CitaStorage] (SharedPreferences).
/// Útil para pruebas aisladas o ejecución sin servidor.
class LocalCitaRepository implements CitaRepository {
  LocalCitaRepository({CitaStorage? storage})
      : _storage = storage ?? CitaStorage();

  static int _idSequence = 0;

  final CitaStorage _storage;

  @override
  bool get soportaRestablecerDemo => true;

  String _generarId() {
    _idSequence += 1;
    return '${DateTime.now().microsecondsSinceEpoch}_$_idSequence';
  }

  @override
  Future<List<Cita>> listarCitas() async {
    try {
      return await _storage.loadCitas();
    } catch (_) {
      throw const CitaRepositoryException(
        'No se pudieron leer las citas guardadas en este dispositivo.',
      );
    }
  }

  @override
  Future<Cita> crearCita({
    required String tipoAtencion,
    required DateTime fechaHora,
    String profesional = '',
    String notas = '',
  }) async {
    final actuales = await listarCitas();
    final nueva = Cita(
      id: _generarId(),
      tipoAtencion: tipoAtencion.trim(),
      fechaHora: fechaHora,
      estado: EstadoCita.pendiente,
      profesional: profesional.trim(),
      notas: notas.trim(),
    );
    await _storage.saveCitas([...actuales, nueva]);
    return nueva;
  }

  @override
  Future<Cita> actualizarCita(Cita cita) async {
    final actuales = await listarCitas();
    final actualizadas =
        actuales.map((c) => c.id == cita.id ? cita : c).toList();
    await _storage.saveCitas(actualizadas);
    return cita;
  }

  @override
  Future<Cita> cambiarEstado(String id, EstadoCita nuevoEstado) async {
    final actuales = await listarCitas();
    Cita? modificada;
    final actualizadas = actuales.map((c) {
      if (c.id != id) return c;
      modificada = c.copyWith(estado: nuevoEstado);
      return modificada!;
    }).toList();
    if (modificada == null) {
      throw const CitaRepositoryException('La cita no existe.', statusCode: 404);
    }
    await _storage.saveCitas(actualizadas);
    return modificada!;
  }

  @override
  Future<Cita> reprogramarCita(String id, DateTime nuevaFechaHora) async {
    final actuales = await listarCitas();
    Cita? modificada;
    final actualizadas = actuales.map((c) {
      if (c.id != id) return c;
      modificada = c.copyWith(
        fechaHora: nuevaFechaHora,
        estado: EstadoCita.pendiente,
      );
      return modificada!;
    }).toList();
    if (modificada == null) {
      throw const CitaRepositoryException('La cita no existe.', statusCode: 404);
    }
    await _storage.saveCitas(actualizadas);
    return modificada!;
  }

  @override
  Future<void> eliminarCita(String id) async {
    final actuales = await listarCitas();
    final filtradas = actuales.where((c) => c.id != id).toList();
    await _storage.saveCitas(filtradas);
  }

  @override
  Future<List<Cita>> restablecerDemo() async {
    try {
      return await _storage.resetDemoCitas();
    } catch (_) {
      throw const CitaRepositoryException(
        'No se pudieron restablecer los datos de demostración.',
      );
    }
  }
}
