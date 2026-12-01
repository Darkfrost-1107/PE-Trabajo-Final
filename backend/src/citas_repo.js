import { randomUUID } from 'node:crypto';

// Devuelve las columnas con los nombres que espera Cita.fromJson en Flutter.
// to_char evita que `pg` convierta la fecha a UTC y cambie la hora de la cita.
const COLUMNAS = `
  id,
  tipo_atencion AS "tipoAtencion",
  to_char(fecha_hora, 'YYYY-MM-DD"T"HH24:MI:SS.MS') AS "fechaHora",
  estado,
  profesional,
  notas
`;

/** Arma el WHERE con parámetros ($1, $2...), sin insertar valores en el SQL. */
function construirWhere({ estado, q, desde, hasta }) {
  const condiciones = [];
  const valores = [];
  const agregar = (valor, condicion) => {
    valores.push(valor);
    condiciones.push(condicion(`$${valores.length}`));
  };

  if (estado) agregar(estado, (p) => `estado = ${p}`);
  if (desde) agregar(desde, (p) => `fecha_hora >= ${p}::timestamp`);
  if (hasta) agregar(hasta, (p) => `fecha_hora < ${p}::timestamp`);
  if (q) {
    agregar(
      q,
      (p) => `(strpos(lower(tipo_atencion), lower(${p}::text)) > 0
        OR strpos(lower(profesional), lower(${p}::text)) > 0
        OR strpos(lower(notas), lower(${p}::text)) > 0)`,
    );
  }

  const where = condiciones.length ? `WHERE ${condiciones.join(' AND ')}` : '';
  return { where, valores };
}

/** Acceso a la tabla citas. Devuelve null cuando la cita no existe. */
export function crearCitasRepo(pool) {
  const primera = async (sql, valores) => {
    const { rows } = await pool.query(sql, valores);
    return rows[0] ?? null;
  };

  return {
    async listar(filtros) {
      const { where, valores } = construirWhere(filtros);
      const { rows } = await pool.query(
        `SELECT ${COLUMNAS} FROM citas ${where} ORDER BY citas.fecha_hora, id`,
        valores,
      );
      return rows;
    },

    obtener(id) {
      return primera(`SELECT ${COLUMNAS} FROM citas WHERE id = $1`, [id]);
    },

    crear({ tipoAtencion, fechaHora, estado, profesional, notas }) {
      return primera(
        `INSERT INTO citas (id, tipo_atencion, fecha_hora, estado, profesional, notas)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING ${COLUMNAS}`,
        [randomUUID(), tipoAtencion, fechaHora, estado, profesional, notas],
      );
    },

    actualizar(id, { tipoAtencion, fechaHora, estado, profesional, notas }) {
      return primera(
        `UPDATE citas
         SET tipo_atencion = $2, fecha_hora = $3, estado = $4,
             profesional = $5, notas = $6
         WHERE id = $1
         RETURNING ${COLUMNAS}`,
        [id, tipoAtencion, fechaHora, estado, profesional, notas],
      );
    },

    cambiarEstado(id, estado) {
      return primera(
        `UPDATE citas SET estado = $2 WHERE id = $1 RETURNING ${COLUMNAS}`,
        [id, estado],
      );
    },

    /** Igual que en la app: una cita reprogramada vuelve a estar pendiente. */
    reprogramar(id, fechaHora) {
      return primera(
        `UPDATE citas SET fecha_hora = $2, estado = 'pendiente'
         WHERE id = $1
         RETURNING ${COLUMNAS}`,
        [id, fechaHora],
      );
    },

    eliminar(id) {
      return primera('DELETE FROM citas WHERE id = $1 RETURNING id', [id]);
    },

    resumen({ desde, hasta }) {
      const { where, valores } = construirWhere({ desde, hasta });
      return primera(
        `SELECT
           count(*) FILTER (WHERE estado = 'pendiente')::int AS pendientes,
           count(*) FILTER (WHERE estado = 'realizada')::int AS realizadas,
           count(*)::int AS total
         FROM citas ${where}`,
        valores,
      );
    },
  };
}
