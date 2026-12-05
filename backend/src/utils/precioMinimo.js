// Precio mínimo por categoría (COP), según los precios más bajos encontrados en tiendas de Colombia
// (dic. 2026): bicicleta básica ~$150.000, casco ~$36.900, timbre ~$8.000, zapata de freno ~$8.835.
// Las categorías son fijas (el administrador no crea categorías): 1 Bicicletas, 2 Cascos, 3 Accesorios, 4 Repuestos.
const PRECIO_MIN_CATEGORIA = { 1: 150000, 2: 30000, 3: 5000, 4: 5000 };
const PRECIO_MIN_GENERAL = 5000; // para cualquier otra categoría

const precioMinimo = (idCategoria) => PRECIO_MIN_CATEGORIA[Number(idCategoria)] ?? PRECIO_MIN_GENERAL;
const pesos = (n) => '$' + Number(n).toLocaleString('es-CO', { maximumFractionDigits: 0 });

module.exports = { precioMinimo, pesos };
