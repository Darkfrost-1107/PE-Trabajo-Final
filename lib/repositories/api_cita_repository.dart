import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/cita.dart';
import 'cita_repository.dart';

/// Implementación remota de [CitaRepository] conectada a la API REST en Express/PostgreSQL.
class ApiCitaRepository implements CitaRepository {
  ApiCitaRepository({
    String? baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 45),
  }) : baseUrl = _normalizarBaseUrl(baseUrl ?? ApiConfig.baseUrl),
        _client = client ?? http.Client(),
        _ownsClient = client == null;

  final String baseUrl;
  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  @override
  bool get soportaRestablecerDemo => false;

  static String _normalizarBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  Uri _uri(String path) => Uri.parse('$baseUrl$path');

  static const Map<String, String> _jsonHeaders = {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  /// Formatea fecha local sin sufijo 'Z' ni desfase horario, tal como exige la API.
  static String formatFechaLocalSinZona(DateTime dateTime) {
    final local = dateTime.isUtc ? dateTime.toLocal() : dateTime;
    final y = local.year.toString().padLeft(4, '0');
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    final ms = local.millisecond.toString().padLeft(3, '0');
    return '$y-$m-${d}T$hh:$mm:$ss.$ms';
  }

  Future<dynamic> _send(Future<http.Response> Function() requestFn) async {
    final http.Response response;
    try {
      response = await requestFn().timeout(timeout);
    } on TimeoutException {
      throw CitaRepositoryException(
        'Tiempo de espera agotado al conectar con el servidor ($baseUrl).',
        esErrorConexion: true,
      );
    } on http.ClientException {
      throw CitaRepositoryException(
        'No se pudo conectar con el servidor ($baseUrl). Verifica que el backend esté activo.',
        esErrorConexion: true,
      );
    } catch (_) {
      throw CitaRepositoryException(
        'Error de red al comunicarse con el servidor ($baseUrl).',
        esErrorConexion: true,
      );
    }

    return _parseResponse(response);
  }

  dynamic _parseResponse(http.Response response) {
    final status = response.statusCode;
    final bodyText = response.body.trim();

    if (status >= 200 && status < 300) {
      if (status == 204 || bodyText.isEmpty) {
        return null;
      }
      try {
        return jsonDecode(bodyText);
      } on FormatException {
        throw CitaRepositoryException(
          'La respuesta del servidor no tiene un formato JSON válido.',
          statusCode: status,
        );
      }
    }

    String? serverError;
    final campos = <String, String>{};
    if (bodyText.isNotEmpty) {
      try {
        final decoded = jsonDecode(bodyText);
        if (decoded is Map<String, dynamic>) {
          final rawError = decoded['error'];
          if (rawError is String && rawError.trim().isNotEmpty) {
            serverError = rawError.trim();
          }
          final rawCampos = decoded['campos'];
          if (rawCampos is Map) {
            for (final entry in rawCampos.entries) {
              if (entry.key is String && entry.value is String) {
                campos[entry.key as String] = entry.value as String;
              }
            }
          }
        }
      } on FormatException {
        // Por ejemplo 502 del proxy cuando la API está caída y la respuesta es texto/HTML.
      }
    }

    final mensaje = serverError ??
        (status >= 500
            ? 'El servidor no está disponible temporalmente (HTTP $status).'
            : 'No se pudo completar la operación (HTTP $status).');

    throw CitaRepositoryException(
      mensaje,
      statusCode: status,
      esErrorConexion: status >= 500,
      campos: campos,
    );
  }

  @override
  Future<List<Cita>> listarCitas() async {
    final decoded = await _send(
      () => _client.get(_uri('/api/citas'), headers: _jsonHeaders),
    );
    if (decoded is! List<dynamic>) {
      throw const CitaRepositoryException(
        'La lista de citas recibida del servidor no es válida.',
      );
    }
    return decoded
        .map((item) => Cita.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<Cita> crearCita({
    required String tipoAtencion,
    required DateTime fechaHora,
    String profesional = '',
    String notas = '',
  }) async {
    final payload = {
      'tipoAtencion': tipoAtencion.trim(),
      'fechaHora': formatFechaLocalSinZona(fechaHora),
      'profesional': profesional.trim(),
      'notas': notas.trim(),
    };
    final decoded = await _send(
      () => _client.post(
        _uri('/api/citas'),
        headers: _jsonHeaders,
        body: jsonEncode(payload),
      ),
    );
    return Cita.fromJson(decoded as Map<String, dynamic>);
  }

  @override
  Future<Cita> actualizarCita(Cita cita) async {
    final payload = {
      'tipoAtencion': cita.tipoAtencion.trim(),
      'fechaHora': formatFechaLocalSinZona(cita.fechaHora),
      'estado': cita.estado.name,
      'profesional': cita.profesional.trim(),
      'notas': cita.notas.trim(),
    };
    final decoded = await _send(
      () => _client.put(
        _uri('/api/citas/${Uri.encodeComponent(cita.id)}'),
        headers: _jsonHeaders,
        body: jsonEncode(payload),
      ),
    );
    return Cita.fromJson(decoded as Map<String, dynamic>);
  }

  @override
  Future<Cita> cambiarEstado(String id, EstadoCita nuevoEstado) async {
    final decoded = await _send(
      () => _client.patch(
        _uri('/api/citas/${Uri.encodeComponent(id)}/estado'),
        headers: _jsonHeaders,
        body: jsonEncode({'estado': nuevoEstado.name}),
      ),
    );
    return Cita.fromJson(decoded as Map<String, dynamic>);
  }

  @override
  Future<Cita> reprogramarCita(String id, DateTime nuevaFechaHora) async {
    final decoded = await _send(
      () => _client.patch(
        _uri('/api/citas/${Uri.encodeComponent(id)}/reprogramar'),
        headers: _jsonHeaders,
        body: jsonEncode({
          'fechaHora': formatFechaLocalSinZona(nuevaFechaHora),
        }),
      ),
    );
    return Cita.fromJson(decoded as Map<String, dynamic>);
  }

  @override
  Future<void> eliminarCita(String id) async {
    await _send(
      () => _client.delete(
        _uri('/api/citas/${Uri.encodeComponent(id)}'),
        headers: _jsonHeaders,
      ),
    );
  }

  @override
  Future<List<Cita>> restablecerDemo() {
    throw const CitaRepositoryException(
      'El restablecimiento local no aplica cuando se usa el servidor remoto.',
    );
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}
