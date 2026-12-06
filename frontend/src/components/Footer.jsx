/* ===== Pie de página y botones flotantes para subir / bajar ===== */
import { useEffect, useState } from 'react';
import { ArrowDown, ArrowUp, Mail, MapPin, Phone } from 'lucide-react';
import { useApp } from '../store';
import { SIN_MOVIMIENTO } from '../lib/formato';
import { EmblemaPie } from './Logo';

export default function Footer() {
  const { go, verProductos, openLegal } = useApp();
  return (
    <footer className="bs-footer py-12 mt-16 text-sm">
      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 grid grid-cols-1 md:grid-cols-4 gap-8">
        <div className="space-y-3">
          <div className="flex items-center gap-3">
            <div className="w-10 h-10 rounded-full flex-shrink-0 overflow-hidden ring-2 ring-[#8CC63F]/60 shadow-md"><EmblemaPie /></div>
            <div className="flex flex-col">
              <div className="flex items-center leading-none">
                <span className="text-lg font-black text-white">BIKE</span>
                <span className="text-lg font-light text-[#8CC63F] ml-1">STORE</span>
              </div>
              <span className="text-[9px] font-bold uppercase tracking-[0.24em] logo-sub mt-0.5">TIENDA ONLINE</span>
            </div>
          </div>
          <p className="text-xs leading-relaxed text-gray-500">Tienda especializada en ciclismo de alta gama. Pasión por la ruta y el mountain bike.</p>
        </div>
        <div>
          <h4 className="font-bold text-white mb-3">Navegación</h4>
          <ul className="space-y-2 text-xs">
            <li><a href="#inicio" onClick={(e) => { e.preventDefault(); go('home'); }} className="hover:text-white">Inicio</a></li>
            <li><a href="#catalogo" onClick={(e) => { e.preventDefault(); verProductos(); }} className="hover:text-white">Productos</a></li>
          </ul>
        </div>
        <div>
          <h4 className="font-bold text-white mb-3">Contacto</h4>
          <ul className="space-y-2 text-xs">
            <li className="flex items-center gap-2"><MapPin className="w-4 h-4" /> Av. Principal #123, Ciudad</li>
            <li className="flex items-center gap-2"><Phone className="w-4 h-4" /> +57 300 000 0000</li>
            <li className="flex items-center gap-2"><Mail className="w-4 h-4" /> contacto@bikestore.com</li>
          </ul>
        </div>
        <div>
          <h4 className="font-bold text-white mb-3">Horario de atención</h4>
          <p className="text-xs text-gray-500">Lunes a Sábado: 8:00 AM - 6:00 PM<br />Domingos: Salidas de Ruta</p>
        </div>
      </div>
      <div className="max-w-[1600px] mx-auto px-4 sm:px-6 lg:px-8 mt-8 pt-6 border-t border-gray-900 text-center text-xs text-gray-600">
        <div className="flex flex-wrap justify-center gap-x-4 gap-y-1 mb-2">
          <button type="button" onClick={() => openLegal('terminos')} className="hover:text-white underline">Términos y condiciones</button>
          <button type="button" onClick={() => openLegal('privacidad')} className="hover:text-white underline">Política de tratamiento de datos (Habeas Data)</button>
          <a href="https://www.sic.gov.co" target="_blank" rel="noopener noreferrer" className="hover:text-white underline">Superintendencia de Industria y Comercio</a>
        </div>
        &copy; 2026 BIKE STORE. Todos los derechos reservados. Proyecto formativo SENA (ADSO): los pagos son simulados.
      </div>
    </footer>
  );
}

/* Botones flotantes: subir al inicio / bajar al final, con anillo de progreso */
export function ScrollFab() {
  const [e, setE] = useState({ up: false, down: false, prog: 132 });
  useEffect(() => {
    let pend = false;
    const calc = () => {
      const max = document.documentElement.scrollHeight - innerHeight, y = scrollY, largo = max > 400;
      setE({ up: largo && y > 300, down: largo && y < max - 300, prog: 132 * (1 - (max > 0 ? y / max : 0)) });
    };
    const onScroll = () => { if (!pend) { pend = true; requestAnimationFrame(() => { pend = false; calc(); }); } };
    window.addEventListener('scroll', onScroll, { passive: true });
    window.addEventListener('resize', calc);
    const mo = new MutationObserver(onScroll); // el alto de la página cambia cuando se cargan productos
    mo.observe(document.getElementById('main'), { childList: true, subtree: true });
    calc();
    return () => { window.removeEventListener('scroll', onScroll); window.removeEventListener('resize', calc); mo.disconnect(); };
  }, []);
  const ir = (top) => window.scrollTo({ top, behavior: SIN_MOVIMIENTO ? 'auto' : 'smooth' });
  return (
    <div id="scroll-fab" className={'scroll-fab' + (e.up ? ' show-up' : '') + (e.down ? ' show-down' : '')} role="group" aria-label="Desplazamiento rápido">
      <button type="button" id="fab-up" onClick={() => ir(0)} aria-label="Subir al inicio de la página" title="Subir al inicio">
        <svg className="fab-ring" viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="21" className="fab-track" /><circle cx="24" cy="24" r="21" className="fab-prog" style={{ strokeDashoffset: String(e.prog) }} /></svg>
        <ArrowUp className="w-5 h-5" />
      </button>
      <button type="button" id="fab-down" onClick={() => ir(document.documentElement.scrollHeight)} aria-label="Bajar al final de la página" title="Bajar al final">
        <ArrowDown className="w-5 h-5" />
      </button>
    </div>
  );
}
