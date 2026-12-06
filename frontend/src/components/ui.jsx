/* ===== Bike Store – piezas de interfaz reutilizables (campos, botones, ventanas) ===== */
import { useCallback, useEffect, useRef, useState } from 'react';

export const IC = 'w-full bg-gray-950 border border-gray-700 rounded-xl px-3 py-2.5 text-sm text-white';
export const FI = 'bg-gray-800 border border-gray-700 rounded-xl px-3 py-2 text-xs text-white block';

/* --- Foco dentro de una ventana: Tab no se sale y al cerrar vuelve a donde estaba --- */
export function useFocusTrap(activo, primero) {
  const ref = useRef(null);
  useEffect(() => {
    if (!activo || !ref.current) return undefined;
    const antes = document.activeElement;
    const el = ref.current;
    const f = (primero && el.querySelector(primero)) || el.querySelector('input,select,textarea') || el.querySelector('button:not([aria-label="Cerrar"])') || el.querySelector('button');
    if (f) f.focus();
    const onKey = (e) => {
      if (e.key !== 'Tab') return;
      const l = [...el.querySelectorAll('button,a[href],input,select,textarea')].filter((x) => !x.disabled && x.offsetParent !== null);
      if (!l.length) return;
      const a = l[0], z = l[l.length - 1];
      if (e.shiftKey && document.activeElement === a) { e.preventDefault(); z.focus(); }
      else if (!e.shiftKey && document.activeElement === z) { e.preventDefault(); a.focus(); }
    };
    el.addEventListener('keydown', onKey);
    return () => {
      el.removeEventListener('keydown', onKey);
      if (antes && antes.focus && document.contains(antes)) try { antes.focus(); } catch (e) { /* ya no existe */ }
    };
  }, [activo, primero]);
  return ref;
}

/* --- Ventana genérica (la abre showModal del store) --- */
export function Modal({ children, ancho = 'max-w-lg', onClose, idVentana }) {
  const ref = useFocusTrap(true);
  return (
    <div ref={ref} key={idVentana} className="fixed inset-0 z-[60] bg-black/70 backdrop-blur-md flex items-center justify-center p-4 overflow-y-auto" role="dialog" aria-modal="true" aria-labelledby="modal-title">
      <div className={`bg-gray-900 border border-gray-800 rounded-3xl w-full ${ancho} relative shadow-2xl overflow-hidden`}>
        <div className="modal-scroll relative max-h-[90vh] overflow-y-auto p-6 custom-scrollbar">
          <button type="button" onClick={onClose} aria-label="Cerrar" className="absolute top-4 right-4 w-10 h-10 text-gray-300 hover:text-white bg-gray-800 rounded-full">✕</button>
          {children}
        </div>
      </div>
    </div>
  );
}

/* --- Botón que muestra "Procesando…" mientras corre la acción --- */
export function useBusy() {
  const [busy, setBusy] = useState(false);
  const vivo = useRef(true);
  useEffect(() => () => { vivo.current = false; }, []);
  const run = useCallback(async (fn) => {
    setBusy(true);
    try { return await fn(); } finally { if (vivo.current) setBusy(false); }
  }, []);
  return [busy, run];
}
export function BusyButton({ busy, children, className = '', disabled, ...rest }) {
  return <button {...rest} disabled={busy || disabled} className={className}>{busy ? 'Procesando…' : children}</button>;
}

/* --- Formulario: valores, errores por campo y error general --- */
export function useForm(inicial = {}) {
  const [v, setV] = useState(inicial);
  const [err, setErr] = useState({});
  const [formErr, setFormErr] = useState('');
  const set = (k) => (e) => { const val = e && e.target ? e.target.value : e; setV((o) => ({ ...o, [k]: val })); };
  const enfocar = (id) => setTimeout(() => { const i = document.getElementById(id); if (i) i.focus(); }, 0);
  const limpiar = () => { setErr({}); setFormErr(''); };
  /** Muestra un error en un campo y lo enfoca. Devuelve false. */
  const fail = (id, m) => { setErr({ [id]: m }); setFormErr(''); enfocar(id); return false; };
  /** Marca los campos vacíos; devuelve true si falta alguno */
  const faltan = (ids, msg = 'Por favor complete todos los datos requeridos para continuar', valores = v) => {
    const miss = ids.filter((i) => !String(valores[i] ?? '').trim());
    if (miss.length) { setErr(Object.fromEntries(miss.map((i) => [i, msg]))); enfocar(miss[0]); }
    return miss.length > 0;
  };
  return { v, setV, set, err, setErr, formErr, setFormErr, fail, faltan, limpiar };
}

const EYE = <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12z" /><circle cx="12" cy="12" r="3" /></svg>;
const EYEOFF = <svg xmlns="http://www.w3.org/2000/svg" width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M17.9 17.9A10.1 10.1 0 0 1 12 19c-6.5 0-10-7-10-7a18 18 0 0 1 5.1-5.9M9.9 5.2A9.7 9.7 0 0 1 12 5c6.5 0 10 7 10 7a18 18 0 0 1-2.2 3.2M14.1 14.1a3 3 0 1 1-4.2-4.2M2 2l20 20" /></svg>;

export const ErrSlot = ({ id, error }) => <p id={id + '-err'} className="field-err" aria-live="polite">{error || ''}</p>;

/* Campo de texto con etiqueta, ayuda y error. Las contraseñas llevan el botón del ojo dentro del campo. */
export function Field({ id, label, type = 'text', placeholder = '', value, onChange, help, error, ...rest }) {
  const [ver, setVer] = useState(false);
  const a11y = { 'aria-invalid': error ? 'true' : undefined, 'aria-describedby': error ? id + '-err' : help ? id + '-help' : undefined };
  const input = <input id={id} type={type === 'password' && ver ? 'text' : type} placeholder={placeholder} value={value ?? ''} onChange={onChange} {...a11y} {...rest} className={IC + (type === 'password' ? ' pr-12' : '')} />;
  return (
    <div className="mb-3">
      <label className="block text-xs font-semibold text-gray-300 mb-1" htmlFor={id}>{label}</label>
      {type === 'password'
        ? <div className="relative">{input}<button type="button" onClick={() => setVer(!ver)} aria-label={ver ? 'Ocultar contraseña' : 'Mostrar contraseña'} aria-pressed={ver} className="absolute inset-y-0 right-1 my-auto h-9 w-9 flex items-center justify-center text-gray-400 hover:text-white rounded-lg">{ver ? EYEOFF : EYE}</button></div>
        : input}
      {help && <p id={id + '-help'} className="text-[11px] text-gray-400 mt-1">{help}</p>}
      <ErrSlot id={id} error={error} />
    </div>
  );
}

export function SelectField({ id, label, value, onChange, error, children, ...rest }) {
  return (
    <div className="mb-3">
      <label className="block text-xs font-semibold text-gray-300 mb-1" htmlFor={id}>{label}</label>
      <select id={id} value={value ?? ''} onChange={onChange} aria-invalid={error ? 'true' : undefined} aria-describedby={error ? id + '-err' : undefined} className={IC} {...rest}>{children}</select>
      <ErrSlot id={id} error={error} />
    </div>
  );
}

export const FormErr = ({ msg }) => <p id="form-err" role="alert" className="field-err form-err">{msg || ''}</p>;

/* --- Avisos cortos abajo de la pantalla --- */
export function Toasts({ lista }) {
  return lista.map((t) => (
    <div key={t.id} role="status" className={'fixed bottom-6 left-1/2 -translate-x-1/2 z-[70] px-5 py-3 rounded-xl text-sm font-semibold shadow-xl max-w-[90vw] text-center ' + (t.ok ? 'bg-brand-teal text-black' : 'bg-red-600 text-white')}>{t.m}</div>
  ));
}

/* --- Confirmación (Cancelar / Aceptar) --- */
export function ConfirmBox({ pregunta, txtOk, accion, cerrar }) {
  return (
    <>
      <h2 id="modal-title" className="text-lg font-black mb-5 pr-10">{pregunta}</h2>
      <div className="flex gap-3">
        <button onClick={cerrar} className="flex-1 py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Cancelar</button>
        <button onClick={() => { cerrar(); accion(); }} className="flex-1 py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">{txtOk}</button>
      </div>
    </>
  );
}

export const Vacio = ({ txt, children }) => <div className="col-span-full py-12 text-center"><p className="text-gray-300 font-semibold">{txt}</p>{children}</div>;
