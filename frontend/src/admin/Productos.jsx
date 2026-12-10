/* ===== Productos (HU 07, 09, 10, 20): listar, registrar, actualizar e inactivar ===== */
import { useEffect, useState } from 'react';
import { useApp } from '../store';
import { api, assetUrl } from '../lib/api';
import { LOW, errorTexto, money } from '../lib/formato';
import { BusyButton, ErrSlot, Field, FI, FormErr, IC, SelectField, useBusy, useForm } from '../components/ui';
import { ADM, cargarCategoriasAdmin, OptCategorias, paginar, qs, useCargar, VacioAdm } from './comun';

export default function Productos({ recargar, listo }) {
  const { showModal, confirmar, toast } = useApp();
  const [s] = useCargar(() => api('/admin/productos' + qs(ADM.pf)).then((r) => r.productos), listo);
  const [busca, setBusca] = useState(ADM.pf.buscar);
  const setPf = (campo, v) => { if (ADM.pf[campo] === v) return; ADM.pf[campo] = v; ADM.pg.prod = 0; recargar(); };
  const estadoProd = async (id, accion) => {
    try { const r = await api(`/admin/productos/${id}/${accion}`, { method: 'PATCH' }); toast(r.message); }
    catch (e) { toast(e.message, false); }
    recargar();
  };
  const abrirForm = async (id) => {
    let p = null;
    if (id) { try { p = (await api('/admin/productos/' + id)).producto; } catch (e) { toast(e.message, false); return; } }
    await cargarCategoriasAdmin();
    showModal(<FormProducto p={p} alGuardar={recargar} />);
  };

  if (s.cargando) return <p className="text-gray-400 text-sm">Cargando…</p>;
  if (s.error) return <VacioAdm t={s.error} />;
  const productos = s.d;
  const filtrando = ADM.pf.buscar || ADM.pf.categoria || ADM.pf.estado;
  const pg = paginar('prod', productos, recargar);
  return <>
    <div className="flex flex-wrap gap-3 mb-4 items-end">
      <label className="text-xs text-gray-300 w-full sm:w-auto">Buscar<input value={busca} placeholder="Nombre del producto (Enter)" onChange={(e) => setBusca(e.target.value)} onBlur={() => setPf('buscar', busca.trim())} onKeyDown={(e) => { if (e.key === 'Enter') setPf('buscar', busca.trim()); }} className={FI + ' w-full sm:w-64'} /></label>
      <label className="text-xs text-gray-300">Categoría<select value={ADM.pf.categoria} onChange={(e) => setPf('categoria', e.target.value)} className={FI}><OptCategorias /></select></label>
      <label className="text-xs text-gray-300">Estado<select value={ADM.pf.estado} onChange={(e) => setPf('estado', e.target.value)} className={FI}><option value="">Todos</option><option>Activo</option><option>Inactivo</option></select></label>
      <button onClick={() => abrirForm()} className="ml-auto px-4 py-2 bg-brand-orange hover:bg-brand-orangeHover text-xs font-bold rounded-xl">Registrar producto</button>
    </div>
    <div className="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl">
      <table className="w-full text-sm">
        <thead className="text-xs text-gray-400 text-left"><tr><th scope="col" className="p-3">Producto</th><th scope="col">Categoría</th><th scope="col">Precio (COP)</th><th scope="col">Cantidad</th><th scope="col">Estado</th><th scope="col" className="p-3">Acciones</th></tr></thead>
        <tbody>
          {pg.vis.map((p) => (
            <tr key={p.id_producto} className={'border-t border-gray-800 ' + (p.estado_producto === 'Activo' ? '' : 'opacity-60')}>
              <td className="p-3"><div className="flex items-center gap-3"><img src={assetUrl(p.imagen_url, p.nombre_categoria)} alt="" className="w-10 h-10 rounded-lg object-contain bg-white" /><span>{p.nombre_producto}</span></div></td>
              <td>{p.nombre_categoria}</td>
              <td>{money(p.precio_producto)}</td>
              <td className={p.cantidad_stock <= LOW ? 'text-yellow-400 font-bold' : ''}>{p.cantidad_stock}</td>
              <td>{p.estado_producto}</td>
              <td className="p-3"><div className="flex gap-3 text-xs font-bold">
                <button onClick={() => abrirForm(p.id_producto)} className="text-brand-teal underline">Actualizar</button>
                {p.estado_producto === 'Activo'
                  ? <button onClick={() => confirmar('¿Seguro de inactivar este producto? Dejará de aparecer en el catálogo', 'Inactivar', () => estadoProd(p.id_producto, 'inactivar'))} className="text-red-400 underline">Inactivar</button>
                  : <button onClick={() => confirmar('¿Seguro de activar este producto?', 'Activar', () => estadoProd(p.id_producto, 'activar'))} className="text-brand-teal underline">Activar</button>}
              </div></td>
            </tr>
          ))}
          {!productos.length && <tr><td colSpan="6" className="p-8 text-center text-gray-400">{filtrando ? 'No se encontraron productos con el criterio indicado' : 'No hay productos registrados. Por favor registre un producto primero'}</td></tr>}
        </tbody>
      </table>
    </div>
    {pg.nav}
  </>;
}

/* Formulario para registrar o actualizar un producto. La imagen va por enlace https o por archivo (solo uno). */
function FormProducto({ p, alGuardar }) {
  const { closeModal, toast } = useApp();
  const f = useForm(p ? { 'n-name': p.nombre_producto, 'n-cat': String(p.id_categoria), 'n-stock': String(p.cantidad_stock), 'n-price': String(p.precio_producto), 'n-desc': p.descripcion_producto } : {});
  const { v, set, err, fail, faltan, limpiar } = f;
  const [busy, run] = useBusy();
  const [archivo, setArchivo] = useState(null);
  const [fileKey, setFileKey] = useState(0); // para vaciar el campo de archivo
  const inicial = p ? assetUrl(p.imagen_url, p.nombre_categoria) : '';
  const [prev, setPrev] = useState(inicial);
  const opts = ADM.categorias.filter((c) => c.estado_categoria === 'Activo' || (p && c.id_categoria === p.id_categoria));
  const cat = ADM.categorias.find((c) => String(c.id_categoria) === String(v['n-cat'] || ''));

  useEffect(() => () => { if (prev && prev.startsWith('blob:')) URL.revokeObjectURL(prev); }, [prev]);

  const cambiarUrl = (e) => {
    const u = e.target.value; f.setV((o) => ({ ...o, 'n-url': u }));
    if (u.trim()) { setArchivo(null); setFileKey((k) => k + 1); }
    setPrev(/^https:\/\//.test(u.trim()) ? u.trim() : inicial);
  };
  const cambiarArchivo = (e) => {
    const a = e.target.files[0] || null; setArchivo(a);
    if (a) { f.setV((o) => ({ ...o, 'n-url': '' })); setPrev(URL.createObjectURL(a)); } else setPrev(inicial);
  };

  async function guardar(e) {
    e.preventDefault(); limpiar();
    if (faltan(['n-name', 'n-cat', 'n-stock', 'n-price', 'n-desc'], 'Campo obligatorio')) { f.setFormErr('Debe completar todos los campos obligatorios'); return; }
    const eNom = errorTexto(v['n-name'], 'nombreProducto');
    if (eNom) return fail('n-name', eNom);
    const eDesc = errorTexto(v['n-desc'], 'descripcion');
    if (eDesc) return fail('n-desc', eDesc);
    const stock = Number(v['n-stock']);
    if (!Number.isInteger(stock) || stock < 0) return fail('n-stock', 'La cantidad no puede ser negativa y debe ser un número entero');
    if (stock > 9999) return fail('n-stock', 'La cantidad máxima permitida es 9.999 unidades');
    const precio = Number(v['n-price']);
    if (!(precio > 0)) return fail('n-price', 'El precio debe ser mayor que cero');
    if (cat && precio < cat.precio_minimo) return fail('n-price', `El precio mínimo para ${cat.nombre_categoria} es ${money(cat.precio_minimo)}`);
    if (precio > 99999999.99) return fail('n-price', 'El precio máximo permitido es $99.999.999,99');
    if (Math.abs(precio * 100 - Math.round(precio * 100)) > 1e-6) return fail('n-price', 'El precio admite máximo 2 decimales');
    const enlace = String(v['n-url'] || '').trim();
    if (archivo && enlace) return fail('n-url', 'Use solo una opción: el enlace o el archivo');
    if (!p && !archivo && !enlace) return fail('n-url', 'Pegue el enlace de la imagen o suba un archivo JPG o PNG');
    if (enlace && !/^https:\/\/[^\s]+$/.test(enlace)) return fail('n-url', 'El enlace debe empezar por https:// y no tener espacios');
    if (enlace.length > 255) return fail('n-url', 'El enlace no puede superar 255 caracteres');
    if (archivo && !/^image\/(jpeg|png)$/.test(archivo.type)) return fail('n-img', 'Formato de imagen no permitido (solo JPG o PNG)');
    if (archivo && archivo.size > 5 * 1024 * 1024) return fail('n-img', 'La imagen supera el tamaño máximo permitido (5 MB)');
    const fd = new FormData();
    fd.append('nombre_producto', v['n-name'].trim());
    fd.append('descripcion_producto', v['n-desc'].trim());
    fd.append('precio_producto', v['n-price']);
    fd.append('cantidad_stock', v['n-stock']);
    fd.append('id_categoria', v['n-cat']);
    if (archivo) fd.append('imagen_producto', archivo);
    if (enlace) fd.append('imagen_enlace', enlace);
    await run(async () => {
      try {
        const r = await api('/admin/productos' + (p ? '/' + p.id_producto : ''), { method: p ? 'PUT' : 'POST', body: fd });
        closeModal(); toast(r.message); alGuardar();
      } catch (er) { f.setFormErr(er.message); }
    });
  }

  return <>
    <h2 id="modal-title" className="text-xl font-black mb-4 pr-10">{p ? 'Actualizar producto' : 'Registrar producto'}</h2>
    <form onSubmit={guardar} noValidate>
      <Field id="n-name" label="Nombre" value={v['n-name']} onChange={set('n-name')} error={err['n-name']} maxLength={100} />
      <div className="mb-3">
        <span className="block text-xs font-semibold text-gray-300 mb-1">Imagen del producto{p ? ' – opcional' : ''}</span>
        <div className="flex gap-3 items-start">
          {prev && <img id="n-prev" src={prev} alt="Vista previa de la imagen" onError={() => { if (String(v['n-url'] || '').trim()) fail('n-url', 'No se pudo cargar la imagen de ese enlace'); }} className="w-24 h-20 rounded-lg object-contain bg-white p-1 shrink-0" />}
          <div className="flex-1 min-w-0">
            <label className="block text-[11px] text-gray-400 mb-1" htmlFor="n-url">Pegue el enlace de la imagen (https)</label>
            <input id="n-url" type="url" maxLength={255} placeholder="https://..." autoComplete="off" value={v['n-url'] || ''} onChange={cambiarUrl} aria-invalid={err['n-url'] ? 'true' : undefined} className={IC} />
            <ErrSlot id="n-url" error={err['n-url']} />
            <label className="block text-[11px] text-gray-400 mt-2 mb-1" htmlFor="n-img">o suba un archivo JPG o PNG (máx. 5 MB)</label>
            <input key={fileKey} id="n-img" type="file" accept="image/jpeg,image/png" onChange={cambiarArchivo} aria-invalid={err['n-img'] ? 'true' : undefined} className={IC} />
            <ErrSlot id="n-img" error={err['n-img']} />
          </div>
        </div>
      </div>
      <SelectField id="n-cat" label="Categoría" value={v['n-cat']} onChange={set('n-cat')} error={err['n-cat']}>
        <option value="">Seleccione una categoría</option>
        {opts.map((c) => <option key={c.id_categoria} value={c.id_categoria}>{c.nombre_categoria}</option>)}
      </SelectField>
      <Field id="n-stock" label="Cantidad (existencias)" type="number" value={v['n-stock']} onChange={set('n-stock')} error={err['n-stock']} min="0" max="9999" step="1" inputMode="numeric" />
      {/* Aviso del precio mínimo de la categoría elegida */}
      <Field id="n-price" label="Precio (COP)" type="number" value={v['n-price']} onChange={set('n-price')} error={err['n-price']} min={cat ? cat.precio_minimo : '0.01'} max="99999999.99" step="0.01" help={cat ? `Precio mínimo para ${cat.nombre_categoria}: ${money(cat.precio_minimo)}` : undefined} />
      <div className="mb-3">
        <label className="block text-xs font-semibold text-gray-300 mb-1" htmlFor="n-desc">Descripción</label>
        <textarea id="n-desc" rows="3" maxLength={500} value={v['n-desc'] || ''} onChange={set('n-desc')} aria-invalid={err['n-desc'] ? 'true' : undefined} className={IC} />
        <ErrSlot id="n-desc" error={err['n-desc']} />
      </div>
      <FormErr msg={f.formErr} />
      <BusyButton busy={busy} className="w-full py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">{p ? 'Confirmar cambios' : 'Guardar producto'}</BusyButton>
    </form>
  </>;
}
