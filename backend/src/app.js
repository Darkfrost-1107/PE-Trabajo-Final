import cors from 'cors';
import express from 'express';

import { crearCitasRepo } from './citas_repo.js';
import {
  ErrorApi,
  validarCita,
  validarEstado,
  validarFechaHora,
  validarFiltros,
} from './validacion.js';

function exigirCita(resultado) {
  if (!resultado) throw new ErrorApi(404, 'La cita no existe.');
  return resultado;
}

/** Crea la API sin abrir un puerto, para poder usarla también en las pruebas. */
export function crearApp(pool) {
  const app = express();
  const citas = crearCitasRepo(pool);

  app.disable('x-powered-by');
  // Flutter Web corre en otro origen (y en un puerto distinto en desarrollo).
  // La API no usa cookies ni sesiones, por eso se permite cualquier origen.
  app.use(cors());
  app.use(express.json({ limit: '20kb' }));

  app.get('/health', async (req, res) => {
    try {
      await pool.query('SELECT 1');
      res.json({ estado: 'ok' });
    } catch (err) {
      console.error('Falló la revisión de la base de datos:', err.message);
      res.status(503).json({ estado: 'sin conexión con la base de datos' });
    }
  });

  // Express 5 envía los errores de funciones async al manejador del final.
  app.get('/api/citas', async (req, res) => {
    res.json(await citas.listar(validarFiltros(req.query)));
  });

  app.get('/api/citas/:id', async (req, res) => {
    res.json(exigirCita(await citas.obtener(req.params.id)));
  });

  app.post('/api/citas', async (req, res) => {
    const datos = validarCita(req.body, { conEstado: false });
    res.status(201).json(await citas.crear(datos));
  });

  app.put('/api/citas/:id', async (req, res) => {
    const datos = validarCita(req.body, { conEstado: true });
    res.json(exigirCita(await citas.actualizar(req.params.id, datos)));
  });

  app.patch('/api/citas/:id/estado', async (req, res) => {
    const estado = validarEstado(req.body);
    res.json(exigirCita(await citas.cambiarEstado(req.params.id, estado)));
  });

  app.patch('/api/citas/:id/reprogramar', async (req, res) => {
    const fechaHora = validarFechaHora(req.body);
    res.json(exigirCita(await citas.reprogramar(req.params.id, fechaHora)));
  });

  app.delete('/api/citas/:id', async (req, res) => {
    exigirCita(await citas.eliminar(req.params.id));
    res.status(204).end();
  });

  app.get('/api/resumen', async (req, res) => {
    const { desde, hasta } = validarFiltros({
      desde: req.query.desde,
      hasta: req.query.hasta,
    });
    res.json(await citas.resumen({ desde, hasta }));
  });

  app.use((req, res) => {
    res.status(404).json({ error: 'Ruta no encontrada.' });
  });

  // Express reconoce el manejador de errores por sus cuatro parámetros.
  app.use((err, req, res, next) => {
    if (res.headersSent) return next(err);

    if (err instanceof ErrorApi) {
      return res
        .status(err.status)
        .json({ error: err.message, campos: err.campos });
    }
    if (err.type === 'entity.parse.failed') {
      return res.status(400).json({ error: 'El JSON enviado no es válido.' });
    }
    // 22021: PostgreSQL rechazó un carácter, por ejemplo el nulo (\u0000).
    if (err.code === '22021') {
      return res
        .status(400)
        .json({ error: 'El texto contiene caracteres no permitidos.' });
    }
    if (err.status >= 400 && err.status < 500) {
      return res
        .status(err.status)
        .json({ error: 'No se pudo procesar la solicitud.' });
    }

    // El detalle queda en el log y no se expone al cliente.
    console.error(err);
    return res.status(500).json({ error: 'Ocurrió un error en el servidor.' });
  });

  return app;
}
