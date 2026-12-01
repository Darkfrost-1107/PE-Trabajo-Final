import pg from 'pg';

/**
 * Si existe DATABASE_URL se usa esa conexión (p. ej. un PostgreSQL administrado).
 * Si no, `pg` lee PGHOST, PGUSER, PGPASSWORD, PGDATABASE y PGPORT, que es lo que
 * define docker-compose.yml.
 */
export function crearPool() {
  const pool = new pg.Pool({
    connectionString: process.env.DATABASE_URL || undefined,
    connectionTimeoutMillis: 5000,
  });

  // Sin este manejador, perder una conexión inactiva terminaría el proceso.
  pool.on('error', (err) => {
    console.error('Se perdió una conexión con PostgreSQL:', err.message);
  });

  return pool;
}

// fecha_hora no lleva zona horaria a propósito: la app envía la hora local de la
// cita ("2026-12-05T09:30:00.000") y debe recuperar exactamente la misma.
const CREAR_TABLA = `
  CREATE TABLE citas (
    id            TEXT PRIMARY KEY,
    tipo_atencion TEXT NOT NULL,
    fecha_hora    TIMESTAMP WITHOUT TIME ZONE NOT NULL,
    estado        TEXT NOT NULL DEFAULT 'pendiente'
                  CHECK (estado IN ('pendiente', 'realizada')),
    profesional   TEXT NOT NULL DEFAULT '',
    notas         TEXT NOT NULL DEFAULT ''
  );
  CREATE INDEX citas_fecha_hora_idx ON citas (fecha_hora);
`;

// Mismos datos ficticios que usa la app, con fechas relativas al día actual.
const INSERTAR_DEMO = `
  INSERT INTO citas (id, tipo_atencion, fecha_hora, estado, profesional, notas)
  SELECT d.id, d.tipo, hoy.dia + d.desfase, d.estado, d.profesional, d.notas
  FROM (SELECT date_trunc('day', now() AT TIME ZONE 'America/Lima') AS dia) AS hoy,
  (VALUES
    ('demo-1', 'Control Preventivo Anual', INTERVAL '2 days 9 hours 30 minutes',
     'pendiente', 'Dra. Sofía Mendoza', 'Llevar resultados de análisis de sangre previos.'),
    ('demo-2', 'Odontología — Limpieza', INTERVAL '5 days 15 hours',
     'pendiente', 'Dr. Carlos Vega', 'Control semestral de rutina.'),
    ('demo-3', 'Oftalmología', INTERVAL '12 days 11 hours 15 minutes',
     'pendiente', 'Dra. Lucía Paredes', 'Revisión de agudeza visual.'),
    ('demo-4', 'Laboratorio Clínico', INTERVAL '-3 days +8 hours',
     'realizada', 'Centro Médico Norte', 'Perfil lipídico y glucosa en ayunas completados.'),
    ('demo-5', 'Medicina General', INTERVAL '-10 days +10 hours',
     'realizada', 'Dr. Andrés Salazar', 'Chequeo de presión arterial normal.')
  ) AS d (id, tipo, desfase, estado, profesional, notas);
`;

/**
 * Crea la tabla la primera vez. Los datos de demostración solo se insertan en ese
 * momento, así que si el usuario borra todas las citas, la lista sigue vacía.
 */
export async function prepararBaseDeDatos(pool, { conDemo = false } = {}) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows } = await client.query(
      "SELECT to_regclass('citas') IS NOT NULL AS existe",
    );
    if (!rows[0].existe) {
      await client.query(CREAR_TABLA);
      if (conDemo) await client.query(INSERTAR_DEMO);
    }
    await client.query('COMMIT');
  } catch (err) {
    // Si la conexión se cayó, ROLLBACK también falla: se conserva el error original.
    await client.query('ROLLBACK').catch(() => {});
    throw err;
  } finally {
    client.release();
  }
}
