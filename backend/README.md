# Backend: API de citas

API REST hecha con **Node.js, Express y PostgreSQL**. Guarda las citas en un solo lugar para que Android y web usen los mismos datos. Se despliega con [`docker-compose.yml`](../docker-compose.yml).

> La API no tiene inicio de sesión: cualquiera que conozca la URL puede ver y modificar las citas. Úsala solo con **datos ficticios**.

## Arquitectura

```text
App Flutter (Android / web) ──> proxy (Caddy) ──> api (Express) ──> db (PostgreSQL)
```

Solo el proxy publica puertos. Los datos se guardan en el volumen `db_data`, que se conserva al reiniciar o recrear los contenedores.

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
| 502 | El proxy no puede conectarse con la API; la respuesta no es JSON |

Si el servidor está apagado no hay código HTTP. La app debe usar un tiempo de espera y mostrar un mensaje de falla de conexión tanto en ese caso como ante un error 5xx.

## Conexión desde Flutter

| Dónde corre la app | URL base con el backend local |
| :--- | :--- |
| Navegador en la misma PC | `http://localhost:8080` |
| Emulador de Android | `http://10.0.2.2:8080` |
| Celular en la misma red | `http://IP-DE-LA-PC:8080` |

En la nube, todos usan `https://TU-DOMINIO`. Conviene no dejar la URL fija en el código: se puede leer con `String.fromEnvironment('API_URL')` y enviar con `--dart-define=API_URL=...`.

En Android, el manifiesto principal (`android/app/src/main/AndroidManifest.xml`) necesita el permiso `android.permission.INTERNET` para que el APK de release pueda conectarse. Usa HTTPS en release, porque Android bloquea HTTP de forma predeterminada.

## Pruebas

Las pruebas usan una base PostgreSQL temporal y no tocan los datos de la aplicación:

```bash
docker compose -f docker-compose.test.yml up --build --abort-on-container-exit --exit-code-from tests
docker compose -f docker-compose.test.yml down
```

Cubren el registro válido e inválido, los filtros, el flujo central con su resumen, la edición, la eliminación y la persistencia tras reiniciar la API. No reemplazan los casos de Android y web de la matriz de pruebas del [README principal](../README.md).

## Despliegue en una máquina virtual

El mismo `docker-compose.yml` funciona en cualquier máquina virtual Linux con Docker:

1. Asigna un nombre DNS a la IP pública de la máquina.
2. Abre los puertos 80 y 443. Limita el 22 (SSH) a tu IP. No abras el 3000 ni el 5432.
3. Clona el repositorio y copia `.env.example` como `.env`.
4. En `.env`, define una contraseña segura, `SITE_ADDRESS` con tu dominio (sin `https://`), `HTTP_PORT=80` y `HTTPS_PORT=443`.
5. Ejecuta `docker compose up -d --build --wait`. Caddy obtiene el certificado HTTPS cuando el dominio ya apunta a la máquina.
6. Abre `https://TU-DOMINIO/health` para comprobarlo.
