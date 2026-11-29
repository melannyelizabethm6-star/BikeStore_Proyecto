/* Descarga las fotos de scripts/seed/imagenes.json (Unsplash, licencia libre)
   a uploads/productos/seed-<grupo>-<n>.jpg. Uso: node scripts/descargar-imagenes.js
   Las que ya existen no se vuelven a bajar. Escribe scripts/seed/imagenes-ok.json
   con las rutas que sí se descargaron (lo usa generar-datos-masivos.js). */
const fs = require('fs');
const path = require('path');

const lista = require('./seed/imagenes.json');
const destino = path.join(__dirname, '..', 'uploads', 'productos');
fs.mkdirSync(destino, { recursive: true });

async function bajar(id, archivo) {
  const ruta = path.join(destino, archivo);
  if (fs.existsSync(ruta) && fs.statSync(ruta).size > 0) return true;
  const url = `https://images.unsplash.com/${id}?auto=format&fm=jpg&fit=crop&w=800&h=600&q=75`;
  const res = await fetch(url);
  const tipo = res.headers.get('content-type') || '';
  if (!res.ok || !tipo.startsWith('image/')) return false;
  fs.writeFileSync(ruta, Buffer.from(await res.arrayBuffer()));
  return true;
}

(async () => {
  const ok = {};
  let total = 0, fallos = 0;
  for (const grupo of Object.keys(lista).filter((k) => !k.startsWith('_'))) {
    ok[grupo] = [];
    const ids = [...new Set(lista[grupo])];
    for (let i = 0; i < ids.length; i++) {
      const archivo = `seed-${grupo}-${String(i + 1).padStart(3, '0')}.jpg`;
      try {
        if (await bajar(ids[i], archivo)) { ok[grupo].push(`uploads/productos/${archivo}`); total++; }
        else fallos++;
      } catch (e) { fallos++; }
    }
    console.log(`${grupo}: ${ok[grupo].length} imágenes`);
  }
  fs.writeFileSync(path.join(__dirname, 'seed', 'imagenes-ok.json'), JSON.stringify(ok, null, 2));
  console.log(`Listo: ${total} descargadas/existentes, ${fallos} fallidas.`);
})();
