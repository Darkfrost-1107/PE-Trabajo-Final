import { crearApp } from './app.js';
import { crearPool, prepararBaseDeDatos } from './db.js';

const puerto = Number(process.env.PORT) || 3000;
const pool = crearPool();

try {
  await prepararBaseDeDatos(pool, {
    conDemo: process.env.CARGAR_DEMO === 'true',
  });
} catch (err) {
  // Docker Compose reinicia el contenedor, así que se vuelve a intentar.
  console.error('No se pudo preparar la base de datos:', err.message);
  process.exit(1);
}

crearApp(pool).listen(puerto, (err) => {
  if (err) {
    console.error('No se pudo iniciar la API:', err.message);
    process.exit(1);
  }
  console.log(`API de citas escuchando en el puerto ${puerto}`);
});
