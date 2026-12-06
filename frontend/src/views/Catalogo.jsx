/* ===== Vista Catálogo (HU 04): filtros por categoría, búsqueda, precio y orden ===== */
import { useEffect, useMemo, useRef, useState } from 'react';
import { Search, SlidersHorizontal } from 'lucide-react';
import { useApp, FILTROS0 } from '../store';
import { api } from '../lib/api';
import { money } from '../lib/formato';
import { ProductCard } from '../components/Producto';
import { Vacio } from '../components/ui';

const POR_TANDA = 24; // el catálogo se pinta por tandas para no cargar cientos de tarjetas a la vez
const PASO_PRECIO = 50000;

/* Barra de precio (mínimo y máximo). Se aplica al soltar. */
function BarraPrecio() {
  const { filtros, setFiltros, resumen } = useApp();
  const tope = resumen.precioMax;
  const desdeFiltro = () => [filtros.precio ? filtros.precio[0] : 0, filtros.precio && filtros.precio[1] != null ? filtros.precio[1] : tope];
  const [[mi, ma], setRango] = useState(desdeFiltro);
  useEffect(() => { setRango(desdeFiltro()); }, [filtros.precio, tope]); // eslint-disable-line react-hooks/exhaustive-deps
  if (!tope) return null;
  const mover = (cual, valor) => {
    let a = cual === 'min' ? Number(valor) : mi, b = cual === 'max' ? Number(valor) : ma;
    if (a > b - PASO_PRECIO) { if (cual === 'min') a = b - PASO_PRECIO; else b = a + PASO_PRECIO; }
    setRango([a, b]);
  };
  const aplicar = () => setFiltros((f) => ({ ...f, precio: mi === 0 && ma >= tope ? null : [mi, ma >= tope ? null : ma] }));
  const x = (mi / tope) * 100, y = (ma / tope) * 100;
  return (
    <>
      <div className="f-range">
        <div className="f-track"><span className="f-fill" style={{ left: x + '%', width: (y - x) + '%' }} /></div>
        <input type="range" min="0" max={tope} step={PASO_PRECIO} value={mi} aria-label="Precio mínimo" onChange={(e) => mover('min', e.target.value)} onPointerUp={aplicar} onKeyUp={aplicar} />
        <input type="range" min="0" max={tope} step={PASO_PRECIO} value={ma} aria-label="Precio máximo" onChange={(e) => mover('max', e.target.value)} onPointerUp={aplicar} onKeyUp={aplicar} />
      </div>
      <div className="f-range-vals"><span>{money(mi)}</span><span>{money(ma) + (ma >= tope ? '+' : '')}</span></div>
    </>
  );
}

export default function Catalogo() {
  const { filtros, setFiltros, filtrosAbiertos, setFiltrosAbiertos, categorias, resumen, go, verProductos } = useApp();
  const [lista, setLista] = useState(null);  // productos que trae el backend (sin el filtro de precio)
  const [error, setError] = useState('');
  const [visibles, setVisibles] = useState(POR_TANDA);
  const [texto, setTexto] = useState(filtros.buscar);
  const peticion = useRef(0); // solo se pinta la respuesta de la última búsqueda (evita mostrar una lista vieja)

  const cat = categorias.find((c) => String(c.id_categoria) === String(filtros.cat));
  const nombreCat = cat ? cat.nombre_categoria : '';

  useEffect(() => { setTexto(filtros.buscar); }, [filtros.buscar, filtros.n]);
  // Búsqueda lateral: espera 300 ms después de escribir
  useEffect(() => {
    if (texto === filtros.buscar) return undefined;
    const t = setTimeout(() => setFiltros((f) => ({ ...f, buscar: texto })), 300);
    return () => clearTimeout(t);
  }, [texto]); // eslint-disable-line react-hooks/exhaustive-deps

  useEffect(() => {
    const mia = ++peticion.current;
    const q = new URLSearchParams();
    if (filtros.cat) q.set('categoria', filtros.cat);
    if (filtros.buscar.trim()) q.set('buscar', filtros.buscar.trim());
    if (filtros.orden) q.set('orden', filtros.orden);
    api('/catalogo' + (q.toString() ? '?' + q : ''), { auth: false })
      .then(({ productos }) => { if (mia === peticion.current) { setLista(productos); setError(''); setVisibles(POR_TANDA); } })
      .catch((e) => { if (mia === peticion.current) { setLista(null); setError(e.message); } });
  }, [filtros.cat, filtros.buscar, filtros.orden, filtros.n]);

  // Filtro de rango de precio: se aplica en el navegador sobre la lista del backend
  const catalogo = useMemo(() => {
    if (!lista) return [];
    const [min, max] = filtros.precio || [null, null];
    return lista.filter((p) => (min == null || p.precio_producto >= min) && (max == null || p.precio_producto <= max));
  }, [lista, filtros.precio]);
  useEffect(() => { setVisibles(POR_TANDA); }, [filtros.precio]);

  const elegirCat = (id) => setFiltros((f) => ({ ...f, cat: id }));
  const limpiar = () => setFiltros((f) => ({ ...FILTROS0, n: f.n + 1 }));

  return (
    <section id="view-catalog" className="view-section">
      <div className="bs-hero bs-hero-sm relative overflow-hidden">
        <img className="bs-hero-img" src="https://images.unsplash.com/photo-1779114690396-a1115352c0cb?auto=format&fit=crop&w=2000&q=80" onError={(e) => { e.currentTarget.onerror = null; e.currentTarget.src = '/img/productos/ejemplo-bicicleta.png'; }} alt="" />
        <div className="bs-hero-shade" aria-hidden="true" />
        <div className="relative max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 py-10 md:py-14">
          <h1 id="catalog-title">{nombreCat || 'Productos'}</h1>
          <p id="catalog-sub">{nombreCat ? `Todo en ${nombreCat.toLowerCase()}, con precio y unidades disponibles.` : 'Explora toda nuestra gama y filtra según tu necesidad.'}</p>
        </div>
      </div>

      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 py-6">
        <nav className="crumbs" aria-label="Ruta de navegación">
          <button onClick={() => go('home')}>Inicio</button><span>›</span><button onClick={limpiar}>Productos</button><span id="crumb-cat">{nombreCat ? '›  ' + nombreCat : ''}</span>
        </nav>

        <div className="lg:hidden mb-4">
          <button type="button" id="filtros-btn" onClick={() => setFiltrosAbiertos(!filtrosAbiertos)} className="f-toggle w-full justify-center" aria-expanded={filtrosAbiertos} aria-controls="filtros"><SlidersHorizontal className="w-4 h-4" /> Filtros</button>
        </div>
        <div className="cat-layout">
          {/* Filtros laterales */}
          <aside id="filtros" className={'filtros' + (filtrosAbiertos ? ' open' : '')} aria-label="Filtros">
            <div className="f-block">
              <label htmlFor="search-input" className="f-title">Buscar</label>
              <div className="relative">
                <Search className="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-gray-400" />
                <input type="text" id="search-input" value={texto} onChange={(e) => setTexto(e.target.value)} placeholder="Nombre del producto..." className="f-input" />
              </div>
            </div>
            <fieldset className="f-block">
              <legend className="f-title">Categoría</legend>
              <div id="f-cats" className="f-list">
                {[{ id_categoria: '', nombre_categoria: 'Todas' }, ...categorias].map((c) => {
                  const n = c.id_categoria ? resumen.porCategoria[c.nombre_categoria] : null;
                  return (
                    <label key={c.id_categoria || 'todas'} className="f-opt">
                      <input type="radio" name="f-cat" value={c.id_categoria} checked={String(filtros.cat) === String(c.id_categoria)} onChange={() => elegirCat(String(c.id_categoria))} />
                      <span>{c.nombre_categoria}</span>{n != null && <small>{n}</small>}
                    </label>
                  );
                })}
              </div>
            </fieldset>
            <fieldset className="f-block">
              <legend className="f-title">Precio</legend>
              <div id="f-precios" className="f-list"><BarraPrecio /></div>
            </fieldset>
            <button type="button" onClick={limpiar} className="f-clear">Limpiar filtros</button>
          </aside>

          <div className="min-w-0">
            <div className="cat-toolbar">
              <p className="cat-total">Productos <span id="catalog-count" aria-live="polite">{lista ? `(${catalogo.length})` : ''}</span></p>
              <div className="flex items-center gap-2 ml-auto">
                <label htmlFor="filter-sort" className="text-xs text-gray-400 hidden sm:block">Ordenar por:</label>
                <select id="filter-sort" value={filtros.orden} onChange={(e) => setFiltros((f) => ({ ...f, orden: e.target.value }))} className="f-select">
                  <option value="">Nombre (A-Z)</option>
                  <option value="precio_asc">Precio: Menor a Mayor</option>
                  <option value="precio_desc">Precio: Mayor a Menor</option>
                </select>
              </div>
            </div>
            <div className="grid grid-cols-2 xl:grid-cols-3 2xl:grid-cols-4 gap-3 sm:gap-5" id="catalog-products-grid">
              {error && <Vacio txt={error} />}
              {lista && (catalogo.length ? <>
                {catalogo.slice(0, visibles).map((p) => <ProductCard key={p.id_producto} p={p} />)}
                {visibles < catalogo.length && (
                  <div id="ver-mas" className="col-span-full flex flex-col items-center gap-2 pt-4">
                    <p className="text-xs text-gray-400">Mostrando {visibles} de {catalogo.length}</p>
                    <button onClick={() => setVisibles((v) => Math.min(v + POR_TANDA, catalogo.length))} className="px-6 py-2.5 border border-brand-orange text-brand-orange hover:bg-brand-orange hover:text-black rounded-xl text-sm font-bold">Ver más productos</button>
                  </div>
                )}
              </> : (
                <Vacio txt="No hay productos disponibles con esos criterios">
                  <button onClick={verProductos} className="mt-4 px-5 py-2.5 border border-brand-orange text-brand-orange rounded-xl text-sm font-bold">Ver todos los productos</button>
                </Vacio>
              ))}
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
