# Manual de uso — Salud: Seguimiento de Citas y Controles

Aplicación multiplataforma (Android y Web) hecha con Flutter para que una persona organice sus citas médicas y controles preventivos. Todos los datos de la demostración son ficticios.

## Contenido

1. [Para qué sirve](#1-para-qué-sirve)
2. [Cómo ejecutar la aplicación](#2-cómo-ejecutar-la-aplicación)
3. [Conocer la pantalla principal](#3-conocer-la-pantalla-principal)
4. [Registrar una cita](#4-registrar-una-cita)
5. [Consultar, buscar y filtrar](#5-consultar-buscar-y-filtrar)
6. [Actualizar una cita](#6-actualizar-una-cita)
7. [Ver el resumen](#7-ver-el-resumen)
8. [Mensajes y situaciones especiales](#8-mensajes-y-situaciones-especiales)
9. [Verificación en Android](#9-verificación-en-android)
10. [Solución de problemas](#10-solución-de-problemas)

---

## 1. Para qué sirve

La aplicación permite:

- **Registrar** una cita con su fecha, hora y tipo de atención.
- **Consultar** las próximas citas, con búsqueda y filtros.
- **Actualizar** una cita: marcarla como realizada, reprogramarla, editarla o eliminarla.
- **Ver el resumen** de citas realizadas, pendientes y atrasadas en un período.

Está pensada para **un solo paciente** que organiza sus propias citas. No tiene inicio de sesión: todas las personas que abren la app ven los mismos datos.

---

## 2. Cómo ejecutar la aplicación

### 2.1 Requisitos

- [Flutter SDK](https://docs.flutter.dev/get-started/install).
- [Docker y Docker Compose](https://docs.docker.com/compose/), para levantar el servidor y la base de datos.
- Para la web: Chrome o Edge.
- Para Android: un emulador o un teléfono con la depuración USB activada.

### 2.2 Levantar el servidor

1. Copia `.env.example` como `.env` y cambia `POSTGRES_PASSWORD` por una clave propia (solo letras y números).
2. Desde la carpeta del proyecto, ejecuta:

   ```bash
   docker compose up -d --build --wait
   ```

3. Comprueba que responde: la dirección `/health` del servidor debe devolver `{"estado":"ok"}`.

La primera vez, el servidor crea la tabla de citas y la llena con **datos de demostración**. Si el puerto 8080 de tu equipo ya está ocupado, cambia `HTTP_PORT` en `.env` (por ejemplo, a 8090) y usa esa dirección en el paso siguiente.

### 2.3 Ejecutar la app

```bash
flutter pub get

# En el navegador
flutter run -d chrome

# En un emulador Android
flutter run -d android
```

Cada plataforma usa una dirección distinta para llegar al servidor de tu equipo:

| Plataforma | Dirección usada por defecto |
| :--- | :--- |
| Web | `http://localhost:8080` |
| Emulador Android | `http://10.0.2.2:8080` |

Si el servidor está en otro puerto o equipo, indícalo al ejecutar:

```bash
flutter run -d chrome --dart-define=API_URL=http://localhost:8090
flutter run -d android --dart-define=API_URL=http://IP-DE-TU-PC:8080
```

---

## 3. Conocer la pantalla principal

La app se adapta al tamaño de la pantalla.

**Pantalla ancha (web o tableta):** a la izquierda la lista de citas, a la derecha el detalle de la cita seleccionada. La navegación entre **Citas** y **Resumen** está en una barra lateral.

![Pantalla ancha con lista y detalle](evidencia/01-listado-escritorio.png)

**Pantalla estrecha (teléfono):** la lista ocupa todo el ancho. El botón flotante **Nueva cita** está abajo a la derecha y la navegación entre **Citas** y **Resumen** está en la barra inferior. Al tocar una cita se abre su detalle en un panel desde abajo.

![Pantalla de teléfono](evidencia/02-listado-movil.png)

Cada cita muestra su tipo de atención, fecha y hora, el profesional o centro y una etiqueta de estado:

| Etiqueta | Significado |
| :--- | :--- |
| **Pendiente** (azul) | La cita aún no se realiza y su fecha no ha pasado. |
| **Realizada** (verde) | La cita ya se atendió. El título aparece tachado. |
| **Atrasada** (rojo) | La cita sigue pendiente, pero su fecha ya pasó. Conviene reprogramarla o marcarla como realizada. |

---

## 4. Registrar una cita

1. Pulsa **Nueva cita**.
2. Escribe el **tipo de atención** (obligatorio, mínimo 3 caracteres). Puedes tocar una sugerencia, como «Medicina General».
3. Pulsa **Elegir fecha** y selecciona el día. Si no eliges hora, se usa 09:00; para cambiarla pulsa **Elegir hora**.
4. Opcionalmente, escribe el **profesional o centro médico** y **notas** (por ejemplo, «Acudir en ayunas»).
5. Pulsa **Registrar cita**.

![Formulario completado](evidencia/04-registro-valido-formulario-movil.png)

Al guardar, vuelves a la lista y aparece el mensaje **«Cita registrada correctamente.»**

![Cita registrada](evidencia/05-registro-valido-resultado-movil.png)

### Si falta información

Si pulsas **Registrar cita** con campos obligatorios vacíos, la app no guarda nada y muestra qué falta:

- «Ingresa el tipo de atención.»
- «Debe tener al menos 3 caracteres.»
- «Debes seleccionar la fecha y la hora de la cita.»

Los mensajes desaparecen a medida que corriges cada campo.

![Mensajes de validación](evidencia/03-registro-invalido-movil.png)

> Nota: los selectores de fecha y hora aparecen en inglés. Es un comportamiento conocido de esta versión.

---

## 5. Consultar, buscar y filtrar

La lista se ordena por fecha, de la más antigua a la más reciente.

**Buscar:** escribe en la barra de búsqueda. Se busca en el tipo de atención, el profesional y las notas.

**Filtrar** con los botones bajo la barra:

| Filtro | Qué muestra |
| :--- | :--- |
| **Todas** | Todas las citas. |
| **Próximas** | Solo las pendientes cuya fecha aún no pasó. |
| **Pendientes** | Todas las pendientes, incluidas las atrasadas. |
| **Realizadas** | Las citas ya atendidas. |

Los filtros de estado y «Próximas» no se combinan: elegir uno desactiva el otro. La búsqueda sí se combina con cualquiera de ellos.

![Filtro Próximas](evidencia/06-filtro-proximas-escritorio.png)

Si ninguna cita coincide, aparece el mensaje **«No hay citas que coincidan con tu filtro»** con el botón **Limpiar filtros**.

![Lista vacía por filtro](evidencia/07-lista-vacia-filtro-escritorio.png)

---

## 6. Actualizar una cita

Selecciona una cita para ver su detalle. Desde ahí puedes:

| Acción | Cómo | Resultado |
| :--- | :--- | :--- |
| **Marcar como realizada** | Botón del detalle, o el círculo a la izquierda de la cita | La cita pasa a «Realizada». Se puede volver a «Pendiente» con el mismo botón. |
| **Reprogramar** | Botón **Reprogramar**: elige la nueva fecha y luego la hora | Mensaje «Cita reprogramada.» |
| **Editar** | Botón **Editar**: cambia cualquier dato y guarda | Mensaje «Cita actualizada.» |
| **Eliminar** | Botón **Eliminar** y confirma en el cuadro de diálogo | Mensaje «Cita eliminada.» La acción no se puede deshacer. |

Ejemplo: «Oftalmología» reprogramada del 15 al 22 de diciembre.

![Cita reprogramada](evidencia/18-reprogramar-resultado-escritorio.png)

---

## 7. Ver el resumen

Pulsa **Resumen** para ver el indicador de citas. Elige el período con los botones superiores:

| Período | Qué incluye |
| :--- | :--- |
| **7 días** | Citas de los 7 días anteriores y los próximos 7 días. |
| **Este mes** | Citas del mes actual. |
| **Todos** | Todas las citas registradas. |

La pantalla muestra:

- **Citas pendientes:** las que aún no se realizan.
- **Citas realizadas:** las ya atendidas.
- **Citas atrasadas:** pendientes cuya fecha ya pasó. Son un subconjunto de las pendientes.
- **Cumplimiento del período:** barra con las realizadas sobre el total (por ejemplo, «3 de 7 (43 %)»).
- **Próximas citas pendientes:** lista de las que vienen. Las atrasadas no aparecen aquí.

El resumen se actualiza al cambiar el estado de una cita. Por ejemplo, tras marcar «Control Preventivo Anual» como realizada, el mes pasó de 4 pendientes y 0 realizadas a 3 pendientes y 1 realizada (25 %).

| Antes | Después |
| :---: | :---: |
| ![Resumen antes](evidencia/08-resumen-antes-escritorio.png) | ![Resumen después](evidencia/09-resumen-despues-escritorio.png) |

Con todas las citas del período, incluida una atrasada:

![Resumen con una cita atrasada](evidencia/16-resumen-atrasadas-escritorio.png)

Una cita atrasada se ve así en la lista:

![Cita atrasada en la lista](evidencia/15-cita-atrasada-lista-escritorio.png)

---

## 8. Mensajes y situaciones especiales

### Cargando

Mientras se cargan las citas se muestra un esqueleto gris que imita las tarjetas de la lista.

![Esqueleto de carga](evidencia/13-skeleton-carga-escritorio.png)

### Aún no hay citas

Si no hay ninguna cita registrada, la app muestra **«Aún no tienes citas registradas»** y el botón **Registrar primera cita**.

![Sin citas](evidencia/14-lista-vacia-sin-citas-movil.png)

### Falla de conexión

Si la app no puede comunicarse con el servidor, muestra **«Error al cargar las citas»**, el motivo y el botón **Reintentar**. Cuando el servidor vuelve a estar disponible, pulsa **Reintentar** y las citas se cargan.

![Error de conexión](evidencia/11-error-conexion-escritorio.png)

![Recuperación tras reintentar](evidencia/12-recuperacion-tras-reintentar-escritorio.png)

Si la falla ocurre al guardar, editar o eliminar, aparece un aviso rojo en la parte inferior.

### Los datos se conservan

Las citas se guardan en el servidor, no en el dispositivo. Al cerrar y volver a abrir la app, o al recargar la página, las citas siguen ahí, y se ven igual desde Android y desde la web siempre que ambas usen el mismo servidor.

![Datos tras abrir una sesión nueva](evidencia/10-persistencia-tras-recargar-escritorio.png)

---

## 9. Verificación en Android

Esta sección guía las pruebas en Android que completan la [matriz de pruebas](../README.md#matriz-de-pruebas). Las capturas del manual se tomaron en la web; la prueba en un emulador o teléfono Android debe hacerse aparte.

1. Levanta el servidor (sección 2.2).
2. Inicia un emulador o conecta el teléfono y comprueba que `flutter devices` lo lista.
3. Ejecuta `flutter run -d android`. En un teléfono físico, usa `--dart-define=API_URL=http://IP-DE-TU-PC:8080` con la IP de tu equipo en la misma red.
4. Realiza y captura cada caso:

| Caso | Pasos | Resultado esperado |
| :--- | :--- | :--- |
| Registro válido | Pulsa **Nueva cita**, completa tipo y fecha, y guarda. | Aparece «Cita registrada correctamente.» y la cita está en la lista. |
| Registro inválido | Pulsa **Nueva cita** y guarda sin completar nada. | Se muestran los mensajes de validación y no se crea la cita. |
| Recuperación de datos | Cierra la app por completo y vuélvela a abrir. | Las citas registradas siguen en la lista. |
| Flujo central | Crea una cita, filtra por **Próximas**, márcala como realizada o reprográmala y abre **Resumen**. | Los contadores del resumen reflejan el cambio. |

5. Guarda las capturas en `docs/evidencia/` y enlázalas en la columna «Evidencia» de la matriz.

---

## 10. Solución de problemas

| Síntoma | Causa probable | Qué hacer |
| :--- | :--- | :--- |
| «Error al cargar las citas» al abrir la app | El servidor no está activo o la dirección no es la correcta. | Comprueba que `docker compose ps` muestra los servicios activos y que la dirección usada por la app es la del servidor. Luego pulsa **Reintentar**. |
| `docker compose up` falla porque el puerto está ocupado | Otro programa usa el puerto 8080. | Cambia `HTTP_PORT` en `.env` y ejecuta la app con `--dart-define=API_URL=http://localhost:<puerto>`. |
| En Android no carga nada | El emulador usa `10.0.2.2` para llegar al equipo; un teléfono físico no. | En un teléfono físico, usa la IP de tu PC con `--dart-define=API_URL=...`. |
| El servidor en la nube tarda en responder | El servicio gratuito se «duerme» sin uso y tarda en arrancar. | Espera hasta 45 segundos y, si falla, pulsa **Reintentar**. |
| Quiero volver a los datos de demostración | Eliminaste o cambiaste las citas demo. | Ejecuta `docker compose down -v` y luego `docker compose up -d --build --wait`. **Esto borra todas las citas.** |
