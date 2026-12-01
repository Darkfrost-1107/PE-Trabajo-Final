const ESTADOS = ['pendiente', 'realizada'];

// Formato de DateTime.toIso8601String() en Dart para una fecha local (sin zona).
const FECHA_LOCAL =
  /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.\d{1,6})?$/;

/** Error con código HTTP y, si corresponde, un mensaje por cada campo inválido. */
export class ErrorApi extends Error {
  constructor(status, mensaje, campos) {
    super(mensaje);
    this.status = status;
    this.campos = campos;
  }
}

export function esFechaLocal(valor) {
  const partes = typeof valor === 'string' ? FECHA_LOCAL.exec(valor) : null;
  if (!partes) return false;

  // Date corrige fechas imposibles (31 de febrero pasa a marzo). Si al volver a
  // leerla cambió algún componente, la fecha original no existe.
  const [anio, mes, dia, hora, minuto, segundo] = partes.slice(1).map(Number);
  const fecha = new Date(Date.UTC(anio, mes - 1, dia, hora, minuto, segundo));
  return (
    fecha.getUTCFullYear() === anio &&
    fecha.getUTCMonth() === mes - 1 &&
    fecha.getUTCDate() === dia &&
    fecha.getUTCHours() === hora &&
    fecha.getUTCMinutes() === minuto &&
    fecha.getUTCSeconds() === segundo
  );
}

function lanzarSiHayErrores(campos) {
  if (Object.keys(campos).length > 0) {
    throw new ErrorApi(400, 'Hay campos inválidos.', campos);
  }
}

function errorEstado(valor) {
  return ESTADOS.includes(valor)
    ? null
    : 'El estado debe ser "pendiente" o "realizada".';
}

function errorFecha(valor) {
  if (valor === undefined || valor === null || valor === '') {
    return 'Debes seleccionar la fecha y la hora de la cita.';
  }
  return esFechaLocal(valor)
    ? null
    : 'Usa una fecha válida sin zona horaria: AAAA-MM-DDTHH:MM:SS.';
}

function leerTextoOpcional(body, campo, maximo, errores) {
  const valor = body[campo] ?? '';
  if (typeof valor !== 'string') {
    errores[campo] = 'Debe ser un texto.';
    return '';
  }
  const texto = valor.trim();
  if (texto.length > maximo) {
    errores[campo] = `Debe tener como máximo ${maximo} caracteres.`;
  }
  return texto;
}

/** Valida el cuerpo de crear y editar. Al crear, el estado siempre es pendiente. */
export function validarCita(body, { conEstado }) {
  const datos = body ?? {};
  const errores = {};

  const tipoAtencion =
    typeof datos.tipoAtencion === 'string' ? datos.tipoAtencion.trim() : '';
  if (tipoAtencion === '') {
    errores.tipoAtencion = 'Ingresa el tipo de atención.';
  } else if (tipoAtencion.length < 3) {
    errores.tipoAtencion = 'Debe tener al menos 3 caracteres.';
  } else if (tipoAtencion.length > 120) {
    errores.tipoAtencion = 'Debe tener como máximo 120 caracteres.';
  }

  const fechaError = errorFecha(datos.fechaHora);
  if (fechaError) errores.fechaHora = fechaError;

  const estado = conEstado ? datos.estado : 'pendiente';
  const estadoError = errorEstado(estado);
  if (estadoError) errores.estado = estadoError;

  const profesional = leerTextoOpcional(datos, 'profesional', 120, errores);
  const notas = leerTextoOpcional(datos, 'notas', 1000, errores);

  lanzarSiHayErrores(errores);
  return { tipoAtencion, fechaHora: datos.fechaHora, estado, profesional, notas };
}

export function validarEstado(body) {
  const error = errorEstado(body?.estado);
  lanzarSiHayErrores(error ? { estado: error } : {});
  return body.estado;
}

export function validarFechaHora(body) {
  const error = errorFecha(body?.fechaHora);
  lanzarSiHayErrores(error ? { fechaHora: error } : {});
  return body.fechaHora;
}

/** Valida los parámetros de consulta. Los vacíos se tratan como no enviados. */
export function validarFiltros(query) {
  const errores = {};
  const filtros = {};

  for (const campo of ['estado', 'q', 'desde', 'hasta']) {
    const valor = query[campo];
    if (valor === undefined || valor === '') continue;
    if (typeof valor !== 'string') {
      errores[campo] = 'Envía este parámetro una sola vez.';
      continue;
    }
    filtros[campo] = valor.trim();
  }

  if (filtros.estado !== undefined) {
    const error = errorEstado(filtros.estado);
    if (error) errores.estado = error;
  }
  for (const campo of ['desde', 'hasta']) {
    if (filtros[campo] === undefined) continue;
    const error = errorFecha(filtros[campo]);
    if (error) errores[campo] = error;
  }
  if (
    filtros.desde && filtros.hasta && !errores.desde && !errores.hasta &&
    filtros.desde >= filtros.hasta
  ) {
    errores.hasta = 'Debe ser posterior a "desde".';
  }

  lanzarSiHayErrores(errores);
  return filtros;
}
