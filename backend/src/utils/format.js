const disponibilidad = (stock) => (Number(stock) > 0 ? 'Disponible' : 'Agotado');
const imagenUrl = (ruta) => (!ruta ? null : /^https?:\/\//.test(ruta) ? ruta : `/${ruta.replace(/^\/+/, '')}`);
const redondear = (n) => Math.round((Number(n) + Number.EPSILON) * 100) / 100;
const numeroFactura = (n) => `FAC-${String(n).padStart(6, '0')}`;

// Atributo derivado: no se guarda en BD
function productoPublico(p) {
  return {
    id_producto: p.id_producto,
    id_categoria: p.id_categoria,
    nombre_categoria: p.nombre_categoria,
    nombre_producto: p.nombre_producto,
    descripcion_producto: p.descripcion_producto,
    precio_producto: p.precio_producto,
    cantidad_stock: p.cantidad_stock,
    disponibilidad: disponibilidad(p.cantidad_stock),
    imagen_producto: p.imagen_producto,
    imagen_url: imagenUrl(p.imagen_producto),
    estado_producto: p.estado_producto
  };
}
module.exports = { disponibilidad, imagenUrl, redondear, numeroFactura, productoPublico };
