import 'dart:convert';

/// Estado posible de una cita o control preventivo.
enum EstadoCita {
  pendiente,
  realizada;

  String get etiqueta => switch (this) {
        EstadoCita.pendiente => 'Pendiente',
        EstadoCita.realizada => 'Realizada',
      };

  static EstadoCita fromString(String value) {
    return EstadoCita.values.firstWhere(
      (e) => e.name == value,
      orElse: () => EstadoCita.pendiente,
    );
  }
}

/// Entidad principal que representa una cita médica o control preventivo.
class Cita {
  const Cita({
    required this.id,
    required this.tipoAtencion,
    required this.fechaHora,
    this.estado = EstadoCita.pendiente,
    this.profesional = '',
    this.notas = '',
  });

  final String id;
  final String tipoAtencion;
  final DateTime fechaHora;
  final EstadoCita estado;
  final String profesional;
  final String notas;

  /// Una cita está atrasada si sigue pendiente y su fecha ya pasó.
  bool estaAtrasada([DateTime? ahora]) =>
      estado == EstadoCita.pendiente && fechaHora.isBefore(ahora ?? DateTime.now());

  /// Una cita es próxima si sigue pendiente y su fecha aún no pasó.
  bool esProxima([DateTime? ahora]) =>
      estado == EstadoCita.pendiente && !fechaHora.isBefore(ahora ?? DateTime.now());

  Cita copyWith({
    String? id,
    String? tipoAtencion,
    DateTime? fechaHora,
    EstadoCita? estado,
    String? profesional,
    String? notas,
  }) {
    return Cita(
      id: id ?? this.id,
      tipoAtencion: tipoAtencion ?? this.tipoAtencion,
      fechaHora: fechaHora ?? this.fechaHora,
      estado: estado ?? this.estado,
      profesional: profesional ?? this.profesional,
      notas: notas ?? this.notas,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tipoAtencion': tipoAtencion,
      'fechaHora': fechaHora.toIso8601String(),
      'estado': estado.name,
      'profesional': profesional,
      'notas': notas,
    };
  }

  factory Cita.fromJson(Map<String, dynamic> json) {
    return Cita(
      id: json['id'] as String,
      tipoAtencion: json['tipoAtencion'] as String,
      fechaHora: DateTime.parse(json['fechaHora'] as String),
      estado: EstadoCita.fromString(json['estado'] as String? ?? 'pendiente'),
      profesional: json['profesional'] as String? ?? '',
      notas: json['notas'] as String? ?? '',
    );
  }

  static String encodeList(List<Cita> citas) {
    return jsonEncode(citas.map((c) => c.toJson()).toList());
  }

  static List<Cita> decodeList(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .map((item) => Cita.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}
