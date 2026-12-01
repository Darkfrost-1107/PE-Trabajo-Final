import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:salud_citas/main.dart';
import 'package:salud_citas/models/cita.dart';
import 'package:salud_citas/state/citas_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Carga citas de demostración y muestra estado vacío al filtrar sin coincidencias',
      (WidgetTester tester) async {
    final controller = CitasController();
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
    final controller = CitasController();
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
    final controller1 = CitasController();
    await controller1.cargar();
    final cantidadInicial = controller1.citas.length;

    final creada = await controller1.agregarCita(
      tipoAtencion: 'Dermatología Preventiva',
      fechaHora: DateTime.now().add(const Duration(days: 3)),
      profesional: 'Dr. Prueba',
    );
    await controller1.toggleEstado(creada.id);

    // Simular reapertura de la app con un nuevo controlador.
    final controller2 = CitasController();
    await controller2.cargar();

    expect(controller2.citas.length, cantidadInicial + 1);
    final recuperada =
        controller2.citas.firstWhere((c) => c.id == creada.id);
    expect(recuperada.tipoAtencion, 'Dermatología Preventiva');
    expect(recuperada.estado, EstadoCita.realizada);
  });

  testWidgets('Limpiar filtros restablece el texto de búsqueda y muestra las citas',
      (WidgetTester tester) async {
    final controller = CitasController();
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
    final controller = CitasController();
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

    final controller = CitasController();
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

    final controller = CitasController();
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
}
