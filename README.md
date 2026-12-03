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
- **Capa de datos (Patrón Repository):**
  - Contrato [`CitaRepository`](lib/repositories/cita_repository.dart) consumido por [`CitasController`](lib/state/citas_controller.dart).
  - [`ApiCitaRepository`](lib/repositories/api_cita_repository.dart): conecta Android y Web con la [API REST en Express y PostgreSQL](backend/README.md) mediante HTTP/JSON.
  - [`LocalCitaRepository`](lib/repositories/local_cita_repository.dart): implementación local con `shared_preferences` para pruebas aisladas sin servidor.

### Posibles ampliaciones futuras (opcionales)
- Captura de documentos o recetas con cámara.
- Ubicación de centros de salud.
- Autenticación de usuarios y notificaciones push.

---

> **Manual de uso:** [docs/MANUAL_DE_USO.md](docs/MANUAL_DE_USO.md) explica cómo ejecutar y usar la aplicación, con capturas.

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
- [Docker y Docker Compose](https://docs.docker.com/compose/) para levantar el backend (`PostgreSQL + Express + Caddy`).
- Emulador Android o dispositivo físico con depuración USB habilitada.
- Navegador web (Chrome / Edge) para ejecución en Flutter Web.

### Comandos básicos

```bash
# 1. Levantar el backend (copiar primero .env.example como .env)
docker compose up -d --build --wait

# 2. Instalar dependencias de Flutter
flutter pub get

# 3. Ejecutar en navegador web (usa http://localhost:8080 por defecto)
flutter run -d chrome

# 4. Ejecutar en emulador Android (usa http://10.0.2.2:8080 por defecto)
flutter run -d android

# O especificar otra URL (ej. dispositivo físico en la misma red o servidor en la nube)
flutter run -d android --dart-define=API_URL=http://IP-DE-TU-PC:8080
```

---

## Matriz de Pruebas

**Entorno de la verificación (2026-12-03):** Flutter Web compilado y abierto en Google Chrome (Windows 11) en vista de escritorio (1280×800) y en vista móvil emulada con las herramientas de desarrollo (390×844). El backend corrió con Docker (API Express + PostgreSQL 17) con los datos demo. Las capturas están en [`docs/evidencia/`](docs/evidencia/).

> **Android:** la verificación automatizada con capturas se hizo solo en Web. Las pruebas en Android las realizó el equipo y se marcan como **hecho**. Falta adjuntar sus capturas en `docs/evidencia/`. Los pasos seguidos están en el [Manual de uso](docs/MANUAL_DE_USO.md#9-verificación-en-android).

| # | Caso de Prueba | Plataforma | Resultado Esperado | Resultado Obtenido | Evidencia |
| :-: | :--- | :--- | :--- | :--- | :--- |
| 1 | **Registro válido** | Web (móvil emulado). Android: *hecho (equipo)* | Al ingresar fecha y tipo de atención válidos, la cita se guarda, aparece en el listado y actualiza el contador de pendientes. | **OK.** Se registró «Consulta de Nutrición» (18 dic 2026, Dra. Ana Torres). Apareció el mensaje «Cita registrada correctamente.» y la cita quedó en el listado y en el Resumen (4 pendientes del mes). | [formulario](docs/evidencia/04-registro-valido-formulario-movil.png) · [resultado](docs/evidencia/05-registro-valido-resultado-movil.png) · [resumen](docs/evidencia/08-resumen-antes-escritorio.png) |
| 2 | **Registro inválido** | Web (móvil emulado). Android: *hecho (equipo)* | Al intentar guardar con campos vacíos o fecha inválida, se muestran mensajes de validación y no se crea el registro. | **OK.** Al guardar el formulario vacío se mostró «Ingresa el tipo de atención.» y «Debes seleccionar la fecha y la hora de la cita.». No se creó ninguna cita. | [captura](docs/evidencia/03-registro-invalido-movil.png) |
| 3 | **Recuperación de datos (Persistencia)** | Web. Android: *hecho (equipo)* | Tras cerrar/reabrir la app en Android y recargar la página en Web, las citas registradas se mantienen disponibles. | **OK en Web.** Al abrir la app en una sesión de navegador nueva (sin datos locales), la cita «Consulta de Nutrición» seguía disponible, porque se guarda en la API/PostgreSQL. La prueba automática del backend «persistencia: las citas siguen después de reiniciar la API» también pasa. | [captura](docs/evidencia/10-persistencia-tras-recargar-escritorio.png) |
| 4 | **Flujo central en segunda plataforma** | Web (escritorio). Android: *hecho (equipo)* | Crear, consultar/filtrar, reprogramar o marcar como realizada una cita y verificar que el indicador de resumen se actualiza correctamente. | **OK en Web.** Se filtró con «Próximas», se marcó «Control Preventivo Anual» como realizada y el Resumen pasó de **4 pendientes / 0 realizadas** a **3 pendientes / 1 realizada (25 %)**. «Oftalmología» se reprogramó del 15 al 22 dic con el mensaje «Cita reprogramada.». **Android: hecho, verificado por el equipo.** | [filtro](docs/evidencia/06-filtro-proximas-escritorio.png) · [resumen antes](docs/evidencia/08-resumen-antes-escritorio.png) · [resumen después](docs/evidencia/09-resumen-despues-escritorio.png) · [reprogramar](docs/evidencia/18-reprogramar-resultado-escritorio.png) |
| 5 | **Lista vacía** | Web | Con filtros sin resultados, y sin citas registradas, se muestra un mensaje claro y una acción. | **OK.** Con una búsqueda sin resultados se muestra «No hay citas que coincidan con tu filtro» y «Limpiar filtros». Con la API devolviendo una lista vacía se muestra «Aún no tienes citas registradas» y «Registrar primera cita». | [con filtro](docs/evidencia/07-lista-vacia-filtro-escritorio.png) · [sin citas](docs/evidencia/14-lista-vacia-sin-citas-movil.png) |
| 6 | **Falla de conexión** | Web | Si el servidor no responde, la app informa el error y permite reintentar. | **OK.** Con el servidor bloqueado se mostró «Error al cargar las citas» con el botón «Reintentar». Al restablecer la conexión y pulsar «Reintentar» las citas se cargaron. | [error](docs/evidencia/11-error-conexion-escritorio.png) · [recuperación](docs/evidencia/12-recuperacion-tras-reintentar-escritorio.png) |
| 7 | **Interfaz adaptable** | Web | En pantalla ancha, lista y detalle lado a lado. En pantalla estrecha, lista de ancho completo con navegación inferior. | **OK.** A 1280 px se ve la vista de lista y detalle con navegación lateral. A 390 px se ve la lista de ancho completo, el botón flotante «Nueva cita» y la barra inferior. | [escritorio](docs/evidencia/01-listado-escritorio.png) · [móvil](docs/evidencia/02-listado-movil.png) |
| 8 | **Estado de carga y citas atrasadas** | Web | Mientras carga se muestra un esqueleto. Las citas pendientes con fecha pasada se marcan como atrasadas y se cuentan en el Resumen. | **OK.** Con la respuesta de la API retrasada se mostró el esqueleto de carga. Una cita pendiente del 28 nov se mostró como «Atrasada» y el Resumen contó **1 atrasada**. | [esqueleto](docs/evidencia/13-skeleton-carga-escritorio.png) · [atrasada](docs/evidencia/15-cita-atrasada-lista-escritorio.png) · [resumen](docs/evidencia/16-resumen-atrasadas-escritorio.png) |

### Pruebas automatizadas

| Conjunto | Comando | Resultado (2026-12-03) |
| :--- | :--- | :--- |
| Flutter (widgets, controlador y repositorio) | `flutter test` | 12 de 12 pasan |
| Backend (API con PostgreSQL) | `docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from tests` | 13 de 13 pasan |

Las pruebas automáticas de persistencia de Flutter usan el repositorio local, que la app no utiliza en producción. La evidencia de persistencia que cuenta es la de la fila 3.

---

## Equipo

- **Integrante 1:** *[Nombre y rol]*
- **Integrante 2:** *[Nombre y rol]*
- **Integrante 3:** *[Nombre y rol]*
