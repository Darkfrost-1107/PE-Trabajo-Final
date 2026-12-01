import '../models/cita.dart';

/// Excepción de dominio para fallos al consultar o persistir citas.
class CitaRepositoryException implements Exception {
  const CitaRepositoryException(
    this.mensaje, {
    this.statusCode,
    this.esErrorConexion = false,
    this.campos = const {},
  });

  final String mensaje;
  final int? statusCode;
  final bool esErrorConexion;
  final Map<String, String> campos;

  @override
  String toString() => mensaje;
}

/// Contrato de acceso a datos para las citas médicas y controles preventivos.
abstract interface class CitaRepository {
  /// Indica si este repositorio soporta restablecer datos de demostración locales.
  bool get soportaRestablecerDemo;

  Future<List<Cita>> listarCitas();

  Future<Cita> crearCita({
    required String tipoAtencion,
    required DateTime fechaHora,
    String profesional = '',
    String notas = '',
  });

  Future<Cita> actualizarCita(Cita cita);

  Future<Cita> cambiarEstado(String id, EstadoCita nuevoEstado);

  Future<Cita> reprogramarCita(String id, DateTime nuevaFechaHora);

  Future<void> eliminarCita(String id);

  Future<List<Cita>> restablecerDemo();
}
