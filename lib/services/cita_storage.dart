import 'package:shared_preferences/shared_preferences.dart';
import '../models/cita.dart';

/// Servicio de persistencia local usando SharedPreferences (Android y Web).
class CitaStorage {
  static const String _storageKey = 'salud_citas_v1';

  Future<List<Cita>> loadCitas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    // Primera ejecución: cargar datos ficticios de demostración.
    if (raw == null) {
      final demo = _buildDemoCitas();
      await saveCitas(demo);
      return demo;
    }

    if (raw.isEmpty) {
      return [];
    }

    return Cita.decodeList(raw);
  }

  Future<void> saveCitas(List<Cita> citas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, Cita.encodeList(citas));
  }

  Future<List<Cita>> resetDemoCitas() async {
    final demo = _buildDemoCitas();
    await saveCitas(demo);
    return demo;
  }

  static List<Cita> _buildDemoCitas() {
    final now = DateTime.now();
    final baseDay = DateTime(now.year, now.month, now.day);

    return [
      Cita(
        id: 'demo-1',
        tipoAtencion: 'Control Preventivo Anual',
        fechaHora: baseDay.add(const Duration(days: 2, hours: 9, minutes: 30)),
        estado: EstadoCita.pendiente,
        profesional: 'Dra. Sofía Mendoza',
        notas: 'Llevar resultados de análisis de sangre previos.',
      ),
      Cita(
        id: 'demo-2',
        tipoAtencion: 'Odontología — Limpieza',
        fechaHora: baseDay.add(const Duration(days: 5, hours: 15)),
        estado: EstadoCita.pendiente,
        profesional: 'Dr. Carlos Vega',
        notas: 'Control semestral de rutina.',
      ),
      Cita(
        id: 'demo-3',
        tipoAtencion: 'Oftalmología',
        fechaHora: baseDay.add(const Duration(days: 12, hours: 11, minutes: 15)),
        estado: EstadoCita.pendiente,
        profesional: 'Dra. Lucía Paredes',
        notas: 'Revisión de agudeza visual.',
      ),
      Cita(
        id: 'demo-4',
        tipoAtencion: 'Laboratorio Clínico',
        fechaHora: baseDay
            .subtract(const Duration(days: 3))
            .add(const Duration(hours: 8)),
        estado: EstadoCita.realizada,
        profesional: 'Centro Médico Norte',
        notas: 'Perfil lipídico y glucosa en ayunas completados.',
      ),
      Cita(
        id: 'demo-5',
        tipoAtencion: 'Medicina General',
        fechaHora: baseDay
            .subtract(const Duration(days: 10))
            .add(const Duration(hours: 10)),
        estado: EstadoCita.realizada,
        profesional: 'Dr. Andrés Salazar',
        notas: 'Chequeo de presión arterial normal.',
      ),
    ];
  }
}
