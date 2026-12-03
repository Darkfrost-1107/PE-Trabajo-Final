import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:salud_citas/main.dart';
import 'package:salud_citas/models/cita.dart';
import 'package:salud_citas/repositories/api_cita_repository.dart';
import 'package:salud_citas/repositories/local_cita_repository.dart';
import 'package:salud_citas/state/citas_controller.dart';

CitasController _crearControladorLocal() =>
    CitasController(repository: LocalCitaRepository());

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Carga citas de demostración y muestra estado vacío al filtrar sin coincidencias',
      (WidgetTester tester) async {
    final controller = _crearControladorLocal();
    await controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Control Preventivo Anual'), findsWidgets);

    // Filtrar con texto inexistente para verificar estado vacío.
    await tester.enterText(find.byType(SearchBar), 'EspecialidadInexistenteXYZ');
    await tester.pumpAndSettle();

    expect(
      find.text('No hay citas que coincidan con tu filtro'),
      findsOneWidget,
    );
  });

  testWidgets('Validación de registro inválido muestra mensajes de error',
      (WidgetTester tester) async {
    final controller = _crearControladorLocal();
    await controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('boton_nueva_cita')));
    await tester.pumpAndSettle();

    // Intentar guardar sin completar campos.
    final botonGuardar = find.byKey(const Key('boton_guardar_cita'));
    await tester.ensureVisible(botonGuardar);
    await tester.tap(botonGuardar);
    await tester.pumpAndSettle();

    expect(find.text('Ingresa el tipo de atención.'), findsOneWidget);
    expect(
      find.text('Debes seleccionar la fecha y la hora de la cita.'),
      findsOneWidget,
    );
  });

  test('Persistencia: agregar y marcar realizada se recupera en nueva instancia',
      () async {
    final controller1 = _crearControladorLocal();
    await controller1.cargar();
    final cantidadInicial = controller1.citas.length;

    final creada = await controller1.agregarCita(
      tipoAtencion: 'Dermatología Preventiva',
      fechaHora: DateTime.now().add(const Duration(days: 3)),
      profesional: 'Dr. Prueba',
    );
    await controller1.toggleEstado(creada.id);

    // Simular reapertura de la app con un nuevo controlador.
    final controller2 = _crearControladorLocal();
    await controller2.cargar();

    expect(controller2.citas.length, cantidadInicial + 1);
    final recuperada =
        controller2.citas.firstWhere((c) => c.id == creada.id);
    expect(recuperada.tipoAtencion, 'Dermatología Preventiva');
    expect(recuperada.estado, EstadoCita.realizada);
  });

  testWidgets('Limpiar filtros restablece el texto de búsqueda y muestra las citas',
      (WidgetTester tester) async {
    final controller = _crearControladorLocal();
    await controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(SearchBar), 'SinResultadosXYZ');
    await tester.pumpAndSettle();

    expect(
      find.text('No hay citas que coincidan con tu filtro'),
      findsOneWidget,
    );

    await tester.tap(find.text('Limpiar filtros'));
    await tester.pumpAndSettle();

    expect(controller.busqueda, isEmpty);
    final searchBar = tester.widget<SearchBar>(find.byType(SearchBar));
    expect(searchBar.controller?.text, isEmpty);
    expect(find.text('Control Preventivo Anual'), findsWidgets);
  });

  testWidgets('Navegar a Resumen refleja cambios de estado y selector de período',
      (WidgetTester tester) async {
    final controller = _crearControladorLocal();
    await controller.cargar();

    final nueva = await controller.agregarCita(
      tipoAtencion: 'Cardiología Preventiva',
      fechaHora: DateTime.now().add(const Duration(days: 1)),
    );

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Resumen'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen de controles'), findsOneWidget);
    expect(find.text('Cardiología Preventiva'), findsOneWidget);

    await controller.toggleEstado(nueva.id);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Todos'));
    await tester.pumpAndSettle();

    expect(controller.periodoResumen, PeriodoResumen.todos);
  });

  testWidgets('Diseño adaptable en pantalla estrecha no genera desbordamientos',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _crearControladorLocal();
    await controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);

    await tester.tap(find.text('Resumen'));
    await tester.pumpAndSettle();

    expect(find.text('Resumen de controles'), findsOneWidget);
  });

  testWidgets('Maneja datos corruptos en almacenamiento local y permite restablecer demo',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'salud_citas_v1': 'json_corrupto_no_valido',
    });

    final controller = _crearControladorLocal();
    await controller.cargar();

    expect(controller.errorCarga, isNotNull);

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Error al cargar las citas'), findsOneWidget);

    await tester.tap(find.text('Restablecer demo'));
    await tester.pumpAndSettle();

    expect(controller.errorCarga, isNull);
    expect(find.text('Control Preventivo Anual'), findsWidgets);
  });

  test('ApiCitaRepository crea cita enviando fecha local sin zona y usa id del servidor',
      () async {
    late Map<String, dynamic> cuerpoEnviado;
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path == '/api/citas') {
        cuerpoEnviado = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'id': 'uuid-servidor-1',
            'tipoAtencion': cuerpoEnviado['tipoAtencion'],
            'fechaHora': cuerpoEnviado['fechaHora'],
            'estado': 'pendiente',
            'profesional': cuerpoEnviado['profesional'],
            'notas': cuerpoEnviado['notas'],
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('[]', 200);
    });

    final repo = ApiCitaRepository(
      baseUrl: 'http://localhost:8080',
      client: mockClient,
    );
    final controller = CitasController(repository: repo);
    await controller.cargar();

    final creada = await controller.agregarCita(
      tipoAtencion: 'Odontología',
      fechaHora: DateTime(2030, 3, 10, 9, 30),
      profesional: 'Dr. Carlos Vega',
    );

    expect(cuerpoEnviado['fechaHora'], '2030-03-10T09:30:00.000');
    expect(creada.id, 'uuid-servidor-1');
    expect(controller.citas.single.id, 'uuid-servidor-1');
  });

  testWidgets('Muestra error de conexión con botón Reintentar cuando el backend no responde',
      (WidgetTester tester) async {
    var fallar = true;
    final mockClient = MockClient((request) async {
      if (fallar) {
        throw http.ClientException('Connection refused');
      }
      return http.Response(
        jsonEncode([
          {
            'id': 'api-1',
            'tipoAtencion': 'Control Remoto',
            'fechaHora': '2030-04-01T10:00:00.000',
            'estado': 'pendiente',
            'profesional': 'Dra. Prueba',
            'notas': '',
          },
        ]),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final repo = ApiCitaRepository(
      baseUrl: 'http://localhost:8080',
      client: mockClient,
    );
    final controller = CitasController(repository: repo);
    await controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Error al cargar las citas'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.text('Restablecer demo'), findsNothing);

    fallar = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Control Remoto'), findsWidgets);
  });

  testWidgets('Lista vacía sin citas muestra mensaje y botón para registrar',
      (WidgetTester tester) async {
    final repo = ApiCitaRepository(
      baseUrl: 'http://localhost:8080',
      client: MockClient((request) async => http.Response('[]', 200)),
    );
    final controller = CitasController(repository: repo);
    await controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('Aún no tienes citas registradas'), findsOneWidget);
    expect(find.text('No hay citas que coincidan con tu filtro'), findsNothing);
  });

  testWidgets('Detecta citas atrasadas y el filtro Próximas excluye pasadas y realizadas',
      (WidgetTester tester) async {
    Map<String, dynamic> cita(String id, String tipo, String fecha, String estado) =>
        {
          'id': id,
          'tipoAtencion': tipo,
          'fechaHora': fecha,
          'estado': estado,
          'profesional': '',
          'notas': '',
        };
    final repo = ApiCitaRepository(
      baseUrl: 'http://localhost:8080',
      client: MockClient(
        (request) async => http.Response(
          jsonEncode([
            cita('1', 'Cita Vieja Pendiente', '2000-01-01T09:00:00.000', 'pendiente'),
            cita('2', 'Cita Futura Pendiente', '2099-01-01T09:00:00.000', 'pendiente'),
            cita('3', 'Cita Vieja Realizada', '2000-02-01T09:00:00.000', 'realizada'),
          ]),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );
    final controller = CitasController(repository: repo);
    await controller.cargar();
    controller.setPeriodoResumen(PeriodoResumen.todos);

    expect(controller.atrasadasEnPeriodo, 1);
    expect(controller.pendientesEnPeriodo, 2);

    controller.setSoloProximas(true);
    expect(controller.citasFiltradas.map((c) => c.id), ['2']);

    controller.setFiltroEstado(EstadoCita.realizada);
    expect(controller.soloProximas, isFalse);
    expect(controller.citasFiltradas.map((c) => c.id), ['3']);

    controller.setFiltroEstado(null);
    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Atrasada'), findsOneWidget);
  });

  testWidgets('Muestra skeleton mientras se cargan las citas',
      (WidgetTester tester) async {
    final respuesta = Completer<http.Response>();
    final repo = ApiCitaRepository(
      baseUrl: 'http://localhost:8080',
      client: MockClient((request) => respuesta.future),
    );
    final controller = CitasController(repository: repo);
    final carga = controller.cargar();

    await tester.pumpWidget(SaludCitasApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(const Key('citas_skeleton')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    respuesta.complete(http.Response('[]', 200));
    await carga;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('citas_skeleton')), findsNothing);
  });
}
