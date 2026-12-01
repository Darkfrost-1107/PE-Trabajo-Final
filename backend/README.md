# Backend: API de citas

API REST hecha con **Node.js, Express y PostgreSQL**. Guarda las citas en un solo lugar para que Android y web usen los mismos datos. En la nube usa **Render** para la API y **Neon** para la base de datos. [`docker-compose.yml`](../docker-compose.yml) permite levantar todo en local o en una máquina virtual.

> La API no tiene inicio de sesión: cualquiera que conozca la URL puede ver y modificar las citas. Úsala solo con **datos ficticios**.

## Arquitectura

```text
Nube:    App Flutter ──HTTPS──> Render (API Express) ──> Neon (PostgreSQL)
Compose: App Flutter ──> proxy (Caddy) ──> api (Express) ──> db (PostgreSQL)
```

El código de la API es el mismo en ambos casos. Si existe `DATABASE_URL`, usa esa conexión (Neon). Si no, usa las variables `PG*` que define Compose.

En Compose, solo el proxy publica puertos. Los datos se guardan en el volumen `db_data`, que se conserva al reiniciar o recrear los contenedores. En la nube se guardan en Neon, por lo que no dependen del disco de Render. **La base local y la de la nube son independientes.**

| Archivo | Responsabilidad |
| :--- | :--- |
| `src/server.js` | Prepara la base de datos e inicia la API. |
| `src/app.js` | Define las rutas y las respuestas de error. |
| `src/validacion.js` | Valida los datos de entrada. |
| `src/citas_repo.js` | Contiene las consultas SQL. |
| `src/db.js` | Conecta con PostgreSQL, crea la tabla y carga los datos de demostración. |

## Ejecución local

Necesitas Docker con Docker Compose. Ejecuta los comandos desde la raíz del repositorio:

1. Copia `.env.example` como `.env` y cambia `POSTGRES_PASSWORD`.
2. Inicia los servicios con `docker compose up -d --build --wait`.
3. Abre <http://localhost:8080/health>. Debe responder `{"estado":"ok"}`.

Para detener los servicios sin perder los datos, usa `docker compose down`. **Si agregas `-v`, también se borra la base de datos.**

## Endpoints

| Método | Ruta | Uso | Respuesta |
| :--- | :--- | :--- | :---: |
| GET | `/health` | Comprobar la API y la base de datos | 200 / 503 |
| GET | `/api/citas` | Listar por fecha ascendente; acepta filtros | 200 |
| GET | `/api/citas/:id` | Obtener una cita | 200 |
| POST | `/api/citas` | Registrar una cita, siempre como `pendiente` | 201 |
| PUT | `/api/citas/:id` | Editar la cita completa; `estado` es obligatorio | 200 |
| PATCH | `/api/citas/:id/estado` | Cambiar el estado: `{"estado":"realizada"}` | 200 |
| PATCH | `/api/citas/:id/reprogramar` | Cambiar la fecha y volver a `pendiente`: `{"fechaHora":"..."}` | 200 |
| DELETE | `/api/citas/:id` | Eliminar una cita; la respuesta no tiene cuerpo | 204 |
| GET | `/api/resumen` | Contar las citas del período (`desde` y `hasta`) | 200 |

**Filtros opcionales de `/api/citas`:**

- `estado`: `pendiente` o `realizada`.
- `q`: busca en el tipo de atención, el profesional y las notas.
- `desde` y `hasta`: limitan el período. `desde` se incluye y `hasta` **no**. Para marzo de 2030: `?desde=2030-03-01T00:00:00&hasta=2030-04-01T00:00:00`.

Para ver las próximas citas, usa `estado=pendiente` y la fecha y hora actuales en `desde`.

### Formato de una cita

Es el mismo JSON que usan `Cita.fromJson` y `Cita.toJson` en Flutter:

```json
{
  "id": "0b0f3c1e-5d0c-4c55-9d0e-0d3f0c8f7a11",
  "tipoAtencion": "Odontología",
  "fechaHora": "2030-03-10T09:30:00.000",
  "estado": "pendiente",
  "profesional": "Dr. Carlos Vega",
  "notas": "Control semestral"
}
```

- El servidor genera el `id`. La app debe usar la cita que devuelve el `POST`.
- `tipoAtencion` es obligatorio (3 a 120 caracteres). `profesional` (hasta 120) y `notas` (hasta 1000) son opcionales. En un `PUT`, si no los envías, quedan vacíos.
- **`fechaHora` es la hora local de la cita, sin zona horaria.** En Flutter, envía `fechaHora.toIso8601String()` **sin** llamar antes a `toUtc()`. La API rechaza las fechas con `Z` o un desfase como `-05:00`.

`/api/resumen` devuelve `{"pendientes": 3, "realizadas": 2, "total": 5}`.

### Errores

`campos` solo aparece en los errores de validación:

```json
{
  "error": "Hay campos inválidos.",
  "campos": { "tipoAtencion": "Ingresa el tipo de atención." }
}
```

| Código | Significado |
| :---: | :--- |
| 400 | Datos, filtros o JSON inválidos |
| 404 | La cita o la ruta no existe |
| 413 | El cuerpo supera los 20 KB |
| 500 | Error interno, incluida una falla de la base de datos |
| 502 | El proxy no puede conectarse con la API; la respuesta puede no ser JSON |

Si no hay conexión con el servidor, la app no recibe un código HTTP. Debe usar un tiempo de espera y mostrar un mensaje de falla de conexión tanto en ese caso como ante un error 5xx. Si la falla ocurre al crear una cita, conviene actualizar la lista antes de reintentar, porque la cita pudo haberse guardado.

## Conexión desde Flutter

| Dónde corre la app | URL base con el backend local |
| :--- | :--- |
| Navegador en la misma PC | `http://localhost:8080` |
| Emulador de Android | `http://10.0.2.2:8080` |
| Celular en la misma red | `http://IP-DE-LA-PC:8080` |

En la nube, todos usan la dirección de Render, `https://TU-SERVICIO.onrender.com`, sin `/api` al final. La dirección real se comparte solo con el equipo. Tras 15 minutos sin uso, la API tarda cerca de 1 minuto en responder, así que la app debe mostrar que está cargando y usar un tiempo de espera de unos 90 segundos.

Conviene no dejar la URL fija en el código: se puede leer con `String.fromEnvironment('API_URL')` y enviar con `--dart-define=API_URL=...`.

En Android, el manifiesto principal (`android/app/src/main/AndroidManifest.xml`) necesita el permiso `android.permission.INTERNET` para que el APK de release pueda conectarse. Usa HTTPS en release, porque Android bloquea HTTP de forma predeterminada.

## Pruebas

Las pruebas usan una base PostgreSQL temporal y no tocan los datos de la aplicación:

```bash
docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from tests
docker compose -f docker-compose.test.yml down
```

Cubren el registro válido e inválido, los filtros, el flujo central con su resumen, la edición, la eliminación y la persistencia tras reiniciar la API. No reemplazan los casos de Android y web de la matriz de pruebas del [README principal](../README.md).

## Despliegue en Render y Neon

Render construye la API con `backend/Dockerfile`, y Neon aloja la base de datos. Aquí no se usan Compose ni Caddy, porque Render ya incluye HTTPS.

> `DATABASE_URL` contiene la contraseña de la base. Guárdala solo en las variables de entorno de Render: no la subas a Git, no la muestres en capturas y no la pongas en la app Flutter.

### 1. Crear la base en Neon

1. Crea un proyecto **Free** con PostgreSQL 17 en una región del este de EE. UU. (Ohio o Virginia).
2. En **Connect**, desactiva **Connection pooling** y copia la URL completa. El host no debe contener `-pooler`, y la URL debe incluir `sslmode=require`.

La API crea la tabla al iniciar, así que no hay que crearla a mano.

### 2. Crear la API en Render

En **New → Web Service**, conecta el repositorio. Si es público y no es tuyo, pega su dirección en **Public Git Repository**. Usa esta configuración:

| Campo | Valor |
| :--- | :--- |
| Language / Runtime | Docker |
| Branch | `main` |
| Region | La misma zona que en Neon |
| Root Directory | `backend` |
| Instance Type | Free |

Agrega estas variables de entorno:

| Variable | Valor |
| :--- | :--- |
| `DATABASE_URL` | La URL de Neon, sin comillas |
| `CARGAR_DEMO` | `true` para insertar citas ficticias al crear la tabla |

No cambies **Dockerfile Path** ni **Docker Command**, y no agregues `PORT`. Tampoco pongas `/health` en **Health Check Path**: cada revisión consulta la base, gasta horas de Neon y, si la base falla, Render podría reiniciar la API.

### 3. Comprobar el despliegue

1. Abre `https://TU-SERVICIO.onrender.com/health`. Debe responder `{"estado":"ok"}`.
2. Registra una cita ficticia y guarda su `id`.
3. Reinicia la API con **Manual Deploy → Restart service**.
4. Busca la cita. Debe conservar el mismo `id` y la misma hora.

### Uso y actualizaciones

- Si conectaste el repositorio con su URL pública, Render no se actualiza solo. Después de cada merge que cambie el backend, usa **Manual Deploy → Deploy latest commit**.
- Abre `/health` unos minutos antes de una demostración para activar la API.
- Los planes gratuitos tienen límites de uso que pueden cambiar. Consulta los de [Render](https://render.com/docs/free) y [Neon](https://neon.com/docs/introduction/plans).

## Despliegue en una máquina virtual (alternativa)

El `docker-compose.yml` está preparado para usarse en una máquina virtual Linux con Docker. Se probó en local, pero no en una máquina virtual con dominio y HTTPS:

1. Asigna un nombre DNS a la IP pública de la máquina.
2. Abre los puertos 80 y 443. Limita el 22 (SSH) a tu IP. No abras el 3000 ni el 5432.
3. Clona el repositorio y copia `.env.example` como `.env`.
4. En `.env`, define una contraseña segura, `SITE_ADDRESS` con tu dominio (sin `https://`), `HTTP_PORT=80` y `HTTPS_PORT=443`.
5. Ejecuta `docker compose up -d --build --wait`. Caddy obtiene el certificado HTTPS cuando el dominio ya apunta a la máquina.
6. Abre `https://TU-DOMINIO/health` para comprobarlo.
