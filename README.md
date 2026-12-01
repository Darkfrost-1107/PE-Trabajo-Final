# Salud — Seguimiento de Citas y Controles Preventivos

Aplicación multiplataforma desarrollada en **Flutter** para organizar y hacer seguimiento de citas médicas y controles preventivos de un usuario ficticio. Permite registrar citas, consultar las próximas atenciones, reprogramarlas o marcarlas como realizadas y visualizar un resumen de citas realizadas y pendientes por período.

> **Nota:** Los datos mostrados en la demostración son ficticios y tienen fines académicos.

---

## Flujo Principal

1. **Registrar** una cita indicando fecha y tipo de atención.
2. **Consultar** las próximas citas (con opción de filtrado y búsqueda).
3. **Actualizar** una cita existente: marcarla como **realizada** o **reprogramarla**.
4. **Visualizar** el impacto en el indicador de **citas realizadas y pendientes** dentro del período seleccionado.

---

## Alcance y Arquitectura Funcional

- **Entidad principal:** Cita (fecha, hora, tipo de atención, estado: pendiente / realizada, profesional/centro y notas opcionales).
- **Vistas principales:**
  1. **Listado:** Consulta y filtrado de próximas citas (adaptado de lista de ancho completo en móvil a vista maestro-detalle en pantalla amplia/web).
  2. **Formulario:** Registro y edición/reprogramación de citas con validación de campos.
  3. **Resumen:** Indicador de citas realizadas y pendientes en el período seleccionado.

### Posibles ampliaciones futuras (fuera del alcance actual)
Una vez que el flujo mínimo funcione en Android y Web, se podrían incorporar:
- Captura de documentos o recetas con cámara.
- Ubicación de centros de salud.
- Consumo de API externa o sincronización en la nube (backend).

---

## Requisitos Mínimos Comunes

| Requisito | Descripción y Evidencia Requerida |
| :--- | :--- |
| **Flutter multiplataforma** | Ejecutar el mismo proyecto en **Android** (equipo físico o emulador) y en un **navegador web**. |
| **Interfaz adaptable** | Mostrar el flujo en pantalla estrecha y amplia. Demostrar al menos un ajuste de distribución (p. ej., pasar de una lista de ancho completo en móvil a una vista de lista y detalle en web). |
| **Flujo central completo** | Crear un registro, consultarlo o filtrarlo, y editarlo o cambiar su estado. El resultado debe reflejarse en el indicador de resumen. |
| **Persistencia de datos** | Recuperar los registros tras cerrar y volver a abrir la app o recargar la página. Se admite almacenamiento local por plataforma (verificado por separado en Android y web) o almacenamiento remoto compartido. |
| **Validación y estados de interfaz** | Mostrar mensajes de error ante campos inválidos y representar adecuadamente el estado de lista vacía. *(Si se usa servicio remoto, demostrar también la respuesta ante falla de conexión).* |
| **Pruebas** | Documentar al menos cuatro casos de prueba con resultado esperado, resultado obtenido y evidencia. |

---

## Ejecución del Proyecto

### Requisitos previos
- [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado y configurado.
- Emulador Android o dispositivo físico con depuración USB habilitada.
- Navegador web (Chrome / Edge) para ejecución en Flutter Web.

### Comandos básicos

```bash
# 1. Instalar dependencias
flutter pub get

# 2. Ejecutar en navegador web
flutter run -d chrome

# 3. Ejecutar en Android (emulador o dispositivo conectado)
flutter run -d android
```

---

## Matriz de Pruebas

> Completar la columna **Resultado obtenido** y adjuntar la **Evidencia** (capturas de pantalla o enlaces) al finalizar la verificación.

| # | Caso de Prueba | Plataforma | Resultado Esperado | Resultado Obtenido | Evidencia |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Registro válido** | Android / Web | Al ingresar fecha y tipo de atención válidos, la cita se guarda, aparece en el listado y actualiza el contador de pendientes. | *Pendiente* | `[Adjuntar captura]` |
| 2 | **Registro inválido** | Android / Web | Al intentar guardar con campos vacíos o fecha inválida, se muestran mensajes de validación y no se crea el registro. | *Pendiente* | `[Adjuntar captura]` |
| 3 | **Recuperación de datos (Persistencia)** | Android y Web | Tras cerrar/reabrir la app en Android y recargar la página en Web, las citas registradas se mantienen disponibles. | *Pendiente* | `[Adjuntar captura]` |
| 4 | **Flujo central en segunda plataforma** | Segunda plataforma | Crear, consultar/filtrar, reprogramar o marcar como realizada una cita y verificar que el indicador de resumen se actualiza correctamente. | *Pendiente* | `[Adjuntar captura]` |

---

## Equipo

- **Integrante 1:** *[Nombre y rol]*
- **Integrante 2:** *[Nombre y rol]*
- **Integrante 3:** *[Nombre y rol]*
