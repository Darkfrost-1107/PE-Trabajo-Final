import 'package:flutter/material.dart';
import 'repositories/api_cita_repository.dart';
import 'state/citas_controller.dart';
import 'ui/home_shell.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = CitasController(repository: ApiCitaRepository())..cargar();
  runApp(SaludCitasApp(controller: controller));
}

class SaludCitasApp extends StatelessWidget {
  const SaludCitasApp({super.key, required this.controller});

  final CitasController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Salud — Citas y Controles',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00796B),
        ),
      ),
      home: HomeShell(controller: controller),
    );
  }
}
