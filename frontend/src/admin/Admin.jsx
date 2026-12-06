/* ===== Panel de administración (HU 07–20, 22). Consume /api/admin/* con el token del Administrador. ===== */
import { useEffect, useRef, useState } from 'react';
import { useApp } from '../store';
import { ADM, cargarCategoriasAdmin } from './comun';
import Tablero from './Tablero';
import Informes from './Informes';
import Productos from './Productos';
import { Categorias, Usuarios } from './CategoriasUsuarios';

const TABS = [['dash', 'Tablero'], ['rep', 'Informes'], ['prod', 'Productos'], ['cat', 'Categorías'], ['users', 'Usuarios']];
const PANELES = { dash: Tablero, rep: Informes, prod: Productos, cat: Categorias, users: Usuarios };

export default function Admin() {
  const { esAdmin } = useApp();
  const [tab, setTab] = useState(ADM.tab);
  const [vuelta, setVuelta] = useState(0);         // cada recarga vuelve a montar el panel (como renderAdmin)
  const [alto, setAlto] = useState(undefined);     // altura reservada mientras carga
  const [catsListas, setCatsListas] = useState(ADM.categorias.length > 0);
  const body = useRef(null);
  // Las categorías se cargan una vez (filtros y formularios del panel las usan)
  useEffect(() => { if (!catsListas) cargarCategoriasAdmin().finally(() => setCatsListas(true)); }, []); // eslint-disable-line react-hooks/exhaustive-deps

  // Mientras carga se conserva la altura actual: así la página no se encoge y el pie de página no "salta" a la vista
  const recargar = () => {
    setAlto(Math.max(body.current ? body.current.offsetHeight : 0, Math.round(window.innerHeight * 0.7)));
    setVuelta((n) => n + 1);
  };
  const goTab = (k) => { ADM.tab = k; setTab(k); recargar(); };
  if (!esAdmin()) return null;
  const Panel = PANELES[tab];
  return (
    <section id="view-admin" className="view-section max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 py-10">
      <h1 className="text-3xl font-extrabold mb-6">Panel de administración</h1>
      <div className="flex flex-wrap gap-2 mb-6" id="admin-tabs">
        {TABS.map(([k, l]) => <button key={k} onClick={() => goTab(k)} aria-pressed={tab === k} className={'px-4 py-2 rounded-xl text-sm font-bold ' + (tab === k ? 'bg-brand-orange text-white' : 'bg-gray-800 text-gray-300 hover:bg-gray-700')}>{l}</button>)}
      </div>
      <div id="admin-body" ref={body} style={alto ? { minHeight: alto } : undefined}>
        {catsListas ? <Panel key={tab + vuelta} recargar={recargar} goTab={goTab} listo={() => setAlto(undefined)} /> : <p className="text-gray-400 text-sm">Cargando…</p>}
      </div>
    </section>
  );
}
