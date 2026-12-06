/* ===== Vista Inicio: portada con mensajes que cambian, categorías y destacados ===== */
import { useEffect, useState } from 'react';
import { ArrowRight, Bike, Flashlight, HardHat, Wrench } from 'lucide-react';
import { useApp } from '../store';
import { api, assetUrl } from '../lib/api';
import { SIN_MOVIMIENTO } from '../lib/formato';
import { ProductCard } from '../components/Producto';
import { Vacio } from '../components/ui';

const SLIDES = [
  { t: <>Explora nuevas <span>rutas</span></>, p: 'Bicicletas de montaña, ruta, urbanas y BMX para tus próximas aventuras.', b: 'Comprar ahora', cat: null },
  { t: <>Protege cada <span>salida</span></>, p: 'Cascos para ruta, montaña y ciudad, muchos con sistema MIPS.', b: 'Ver cascos', cat: 'Cascos' },
  { t: <>Tu bici siempre <span>a punto</span></>, p: 'Repuestos y accesorios de marcas reales como Shimano, Maxxis y Topeak.', b: 'Ver repuestos', cat: 'Repuestos' }
];
const TILES = [['Bicicletas', Bike], ['Cascos', HardHat], ['Accesorios', Flashlight], ['Repuestos', Wrench]];
const FOTO_RESPALDO = '/img/productos/ejemplo-bicicleta.png';

function CatTile({ nombre, Icono }) {
  const { goCategoria, resumen } = useApp();
  const buscar = (obj) => Object.entries(obj).find(([n]) => n.toLowerCase() === nombre.toLowerCase());
  const n = buscar(resumen.porCategoria), f = buscar(resumen.fotos);
  const [cargada, setCargada] = useState(false);
  return (
    <button type="button" onClick={() => goCategoria(nombre)} className="cat-tile">
      <span className="cat-img">
        {f && <img src={assetUrl(f[1], f[0])} alt="" onLoad={() => setCargada(true)} style={cargada ? undefined : { display: 'none' }} />}
        {!cargada && <Icono />}
      </span>
      <span className="cat-label">{nombre}</span>
      <span className="cat-count">{n ? `${n[1]} productos` : ''}</span>
    </button>
  );
}

export default function Inicio() {
  const { verProductos, goCategoria } = useApp();
  const [slide, setSlide] = useState(0);
  const [vuelta, setVuelta] = useState(0); // reinicia el tiempo al elegir un mensaje
  const [datos, setDatos] = useState(null);

  useEffect(() => {
    if (SIN_MOVIMIENTO) return undefined;
    const t = setInterval(() => { if (!document.hidden) setSlide((s) => (s + 1) % SLIDES.length); }, 6000);
    return () => clearInterval(t);
  }, [vuelta]);
  useEffect(() => {
    api('/catalogo', { auth: false })
      .then(({ productos }) => setDatos({ bicis: productos.filter((p) => /bici/i.test(p.nombre_categoria)), otros: productos.filter((p) => !/bici/i.test(p.nombre_categoria)) }))
      .catch((e) => setDatos({ error: e.message }));
  }, []);
  const verSlide = (i) => { setSlide(i); setVuelta((v) => v + 1); };

  return (
    <section id="view-home" className="view-section">
      <div className="bs-hero relative overflow-hidden">
        <img className="bs-hero-img" src="https://images.unsplash.com/photo-1668936132135-f2844ef1735b?auto=format&fit=crop&w=2000&q=80" onError={(e) => { e.currentTarget.onerror = null; e.currentTarget.src = FOTO_RESPALDO; }} alt="" />
        <div className="bs-hero-shade" aria-hidden="true" />
        <div className="relative max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 py-16 sm:py-20 lg:py-28">
          <div id="hero-slides" className="hero-slides" aria-live="polite">
            {SLIDES.map((s, k) => {
              const H = k === 0 ? 'h1' : 'h2';
              return (
                <div key={k} className={'hero-slide' + (k === slide ? ' is-on' : '')} {...(k !== slide ? { inert: '' } : {})}>
                  <H className={k === 0 ? undefined : 'h1'}>{s.t}</H>
                  <p>{s.p}</p>
                  <button onClick={() => (s.cat ? goCategoria(s.cat) : verProductos())} className="btn-primary">{s.b} <ArrowRight className="w-4 h-4" /></button>
                </div>
              );
            })}
          </div>
          <div className="hero-dots" role="group" aria-label="Cambiar mensaje de la portada">
            {SLIDES.map((_, k) => <button key={k} type="button" className={k === slide ? 'is-on' : undefined} onClick={() => verSlide(k)} aria-label={`Mensaje ${k + 1}`} aria-pressed={k === slide} />)}
          </div>
        </div>
      </div>

      {/* Categorías */}
      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 pt-12">
        <div className="sec-head"><h2 className="sec-title">Categorías</h2><button onClick={verProductos} className="sec-link">Ver todas <ArrowRight className="w-4 h-4" /></button></div>
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-5">
          {TILES.map(([n, I]) => <CatTile key={n} nombre={n} Icono={I} />)}
        </div>
      </div>

      {/* Bicicletas destacadas */}
      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 pt-12">
        <div className="sec-head"><h2 className="sec-title">Bicicletas destacadas</h2><button onClick={() => goCategoria('Bicicletas')} className="sec-link">Ver todas <ArrowRight className="w-4 h-4" /></button></div>
        <div className="grid grid-cols-2 lg:grid-cols-4 gap-3 sm:gap-5" id="featured-bikes-grid">
          {datos && (datos.error ? <Vacio txt={datos.error} /> : datos.bicis.length ? datos.bicis.slice(0, 4).map((p) => <ProductCard key={p.id_producto} p={p} />) : <Vacio txt="No hay bicicletas disponibles por ahora" />)}
        </div>
      </div>

      {/* Repuestos y accesorios */}
      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 py-12">
        <div className="sec-head"><h2 className="sec-title">Repuestos y accesorios</h2><button onClick={verProductos} className="sec-link">Ver catálogo <ArrowRight className="w-4 h-4" /></button></div>
        <div className="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-5 gap-3 sm:gap-5" id="accessories-grid">
          {datos && !datos.error && (datos.otros.length ? datos.otros.slice(0, 5).map((p) => <ProductCard key={p.id_producto} p={p} />) : <Vacio txt="No hay accesorios disponibles por ahora" />)}
        </div>
      </div>
    </section>
  );
}
