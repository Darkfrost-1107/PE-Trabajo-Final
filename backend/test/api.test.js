import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';

import { crearApp } from '../src/app.js';
import { crearPool, prepararBaseDeDatos } from '../src/db.js';

// Estas pruebas borran la tabla citas. Esta comprobación evita ejecutarlas por
// error contra una base con datos reales.
if (process.env.DATABASE_URL || process.env.PGDATABASE !== 'citas_test') {
  throw new Error('Ejecuta las pruebas con docker-compose.test.yml.');
}

let pool;
let servidor;
let urlBase;

async function iniciarApi() {
  pool = crearPool();
  await prepararBaseDeDatos(pool);
  await new Promise((resolve, reject) => {
    servidor = crearApp(pool).listen(0, '127.0.0.1', (err) =>
      err ? reject(err) : resolve(),
    );
  });
  urlBase = `http://127.0.0.1:${servidor.address().port}`;
}

async function detenerApi() {
  if (servidor) {
    await new Promise((resolve) => {
      servidor.close(resolve);
      servidor.closeAllConnections();
    });
  }
  await pool?.end();
}

async function pedir(metodo, ruta, body) {
  const respuesta = await fetch(urlBase + ruta, {
    method: metodo,
    headers: body ? { 'Content-Type': 'application/json' } : {},
    body: body ? JSON.stringify(body) : undefined,
  });
  const texto = await respuesta.text();
  return { status: respuesta.status, body: texto ? JSON.parse(texto) : null };
}

async function crearCita(cambios = {}) {
  const { status, body } = await pedir('POST', '/api/citas', {
    tipoAtencion: 'Medicina General',
    fechaHora: '2030-03-10T09:30:00.000',
    ...cambios,
  });
  assert.equal(status, 201);
  return body;
}

before(iniciarApi);
after(detenerApi);
beforeEach(() => pool.query('TRUNCATE citas'));

test('health responde ok cuando hay base de datos', async () => {
  assert.deepEqual(await pedir('GET', '/health'), {
    status: 200,
    body: { estado: 'ok' },
  });
});

test('la lista vacía devuelve un arreglo vacío', async () => {
  assert.deepEqual(await pedir('GET', '/api/citas'), { status: 200, body: [] });
});

test('registro válido: recorta textos, inicia pendiente y conserva la hora', async () => {
  const cita = await crearCita({
    tipoAtencion: '  Odontología  ',
    estado: 'realizada',
    profesional: 'Dr. Prueba',
  });

  assert.ok(cita.id);
  assert.deepEqual(cita, {
    id: cita.id,
    tipoAtencion: 'Odontología',
    fechaHora: '2030-03-10T09:30:00.000',
    estado: 'pendiente',
    profesional: 'Dr. Prueba',
    notas: '',
  });
  const recuperada = await pedir('GET', `/api/citas/${cita.id}`);
  assert.deepEqual(recuperada, { status: 200, body: cita });
});

test('registro inválido: informa cada campo y no guarda nada', async () => {
  const { status, body } = await pedir('POST', '/api/citas', {
    tipoAtencion: ' ',
    notas: 123,
  });

  assert.equal(status, 400);
  assert.deepEqual(body.campos, {
    tipoAtencion: 'Ingresa el tipo de atención.',
    fechaHora: 'Debes seleccionar la fecha y la hora de la cita.',
    notas: 'Debe ser un texto.',
  });
  assert.deepEqual((await pedir('GET', '/api/citas')).body, []);
});

test('rechaza fechas imposibles o con zona horaria', async () => {
  const fechas = [
    '2030-02-31T09:00:00',
    '2030-03-10T24:00:00',
    '2030-03-10T09:00:00.000Z',
    '2030-03-10T09:00:00-05:00',
    'mañana',
    123,
  ];
  for (const fechaHora of fechas) {
    const { status, body } = await pedir('POST', '/api/citas', {
      tipoAtencion: 'Cardiología',
      fechaHora,
    });
    assert.equal(status, 400, `Se aceptó la fecha ${fechaHora}`);
    assert.ok(body.campos.fechaHora);
  }
});

test('un cuerpo ausente, mal formado o con carácter nulo responde 400', async () => {
  assert.equal((await pedir('POST', '/api/citas')).status, 400);

  const malFormado = await fetch(`${urlBase}/api/citas`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: '{"tipoAtencion":',
  });
  assert.equal(malFormado.status, 400);

  const conNulo = await pedir('POST', '/api/citas', {
    tipoAtencion: 'Cardio\u0000logía',
    fechaHora: '2030-03-10T09:30:00',
  });
  assert.equal(conNulo.status, 400);
});

test('lista por fecha y filtra por estado, texto y período', async () => {
  const abril = await crearCita({
    tipoAtencion: 'Cardiología',
    fechaHora: '2030-04-01T00:00:00',
  });
  const marzo = await crearCita({ notas: 'Llevar análisis al 100%' });
  await pedir('PATCH', `/api/citas/${abril.id}/estado`, { estado: 'realizada' });

  const ids = async (consulta) => {
    const { status, body } = await pedir('GET', `/api/citas${consulta}`);
    assert.equal(status, 200);
    return body.map((cita) => cita.id);
  };

  assert.deepEqual(await ids(''), [marzo.id, abril.id]);
  assert.deepEqual(await ids('?estado=pendiente'), [marzo.id]);
  assert.deepEqual(await ids('?q=CARDIO'), [abril.id]);
  // El signo % se busca como texto, no como comodín.
  assert.deepEqual(await ids('?q=%25'), [marzo.id]);
  // "desde" se incluye y "hasta" se excluye.
  assert.deepEqual(
    await ids('?desde=2030-03-01T00:00:00&hasta=2030-04-01T00:00:00'),
    [marzo.id],
  );
  assert.deepEqual(await ids('?desde=2030-04-01T00:00:00'), [abril.id]);
});

test('rechaza filtros inválidos', async () => {
  const consultas = [
    '/api/citas?estado=otra',
    '/api/citas?desde=ayer',
    '/api/citas?q=a&q=b',
    '/api/resumen?desde=2030-04-01T00:00:00&hasta=2030-03-01T00:00:00',
  ];
  for (const consulta of consultas) {
    assert.equal((await pedir('GET', consulta)).status, 400, consulta);
  }
});

test('flujo central: realizar y reprogramar se refleja en el resumen', async () => {
  const cita = await crearCita();
  await crearCita({ fechaHora: '2030-04-15T10:00:00' });

  const marzo =
    '/api/resumen?desde=2030-03-01T00:00:00&hasta=2030-04-01T00:00:00';
  const resumen = async (ruta) => (await pedir('GET', ruta)).body;

  assert.deepEqual(await resumen(marzo), {
    pendientes: 1,
    realizadas: 0,
    total: 1,
  });

  const realizada = await pedir('PATCH', `/api/citas/${cita.id}/estado`, {
    estado: 'realizada',
  });
  assert.equal(realizada.body.estado, 'realizada');
  assert.deepEqual(await resumen(marzo), {
    pendientes: 0,
    realizadas: 1,
    total: 1,
  });

  const reprogramada = await pedir(
    'PATCH',
    `/api/citas/${cita.id}/reprogramar`,
    { fechaHora: '2030-04-20T08:15:00' },
  );
  assert.equal(reprogramada.body.estado, 'pendiente');
  assert.equal(reprogramada.body.fechaHora, '2030-04-20T08:15:00.000');
  assert.deepEqual(await resumen(marzo), {
    pendientes: 0,
    realizadas: 0,
    total: 0,
  });
  assert.deepEqual(await resumen('/api/resumen'), {
    pendientes: 2,
    realizadas: 0,
    total: 2,
  });
});

test('edita y elimina una cita', async () => {
  const cita = await crearCita();
  const editada = { ...cita, tipoAtencion: 'Oftalmología', notas: 'Control' };

  assert.deepEqual(await pedir('PUT', `/api/citas/${cita.id}`, editada), {
    status: 200,
    body: editada,
  });
  assert.deepEqual(await pedir('DELETE', `/api/citas/${cita.id}`), {
    status: 204,
    body: null,
  });
  assert.equal((await pedir('GET', `/api/citas/${cita.id}`)).status, 404);
});

test('las operaciones sobre una cita inexistente responden 404', async () => {
  const fechaHora = '2030-03-10T09:30:00';
  const operaciones = [
    ['GET', ''],
    ['PUT', '', { tipoAtencion: 'Control', fechaHora, estado: 'pendiente' }],
    ['PATCH', '/estado', { estado: 'realizada' }],
    ['PATCH', '/reprogramar', { fechaHora }],
    ['DELETE', ''],
  ];
  for (const [metodo, sufijo, body] of operaciones) {
    const { status } = await pedir(metodo, `/api/citas/no-existe${sufijo}`, body);
    assert.equal(status, 404, `${metodo} ${sufijo}`);
  }
});

test('persistencia: las citas siguen después de reiniciar la API', async () => {
  const cita = await crearCita();

  await detenerApi();
  await iniciarApi();

  assert.deepEqual((await pedir('GET', '/api/citas')).body, [cita]);
});

test('los datos demo se cargan solo al crear la tabla', async () => {
  await pool.query('DROP TABLE citas');
  await prepararBaseDeDatos(pool, { conDemo: true });
  const { body } = await pedir('GET', '/api/resumen');
  assert.deepEqual(body, { pendientes: 3, realizadas: 2, total: 5 });

  await pool.query('TRUNCATE citas');
  await prepararBaseDeDatos(pool, { conDemo: true });
  assert.deepEqual((await pedir('GET', '/api/citas')).body, []);
});
