/* ===== Cuenta: iniciar sesión, registro, recuperación de contraseña y perfil (HU 01–03) ===== */
import { useEffect, useState } from 'react';
import { useApp } from '../store';
import { api } from '../lib/api';
import { EMAIL_RE, PW_ERR, PW_HELP, pwLargo, pwOk } from '../lib/formato';
import { BusyButton, Field, FormErr, SelectField, useBusy, useForm } from './ui';

let preguntasCache = null;

export function Perfil() {
  const { user, esCliente, esAdmin, closeModal, go, logout } = useApp();
  return (
    <>
      <h2 id="modal-title" className="text-xl font-black mb-1 pr-10">Hola, {user.nombre_usuario}</h2>
      <p className="text-sm text-gray-400 mb-5">{user.correo_usuario} · {user.rol_usuario}</p>
      <div className="space-y-3">
        {esCliente() && <button onClick={() => { closeModal(); go('orders'); }} className="w-full py-3 bg-gray-800 hover:bg-gray-700 rounded-xl font-bold text-sm">Mis pedidos</button>}
        {esAdmin() && <button onClick={() => { closeModal(); go('admin'); }} className="w-full py-3 bg-gray-800 hover:bg-gray-700 rounded-xl font-bold text-sm">Panel de administración</button>}
        <button onClick={logout} className="w-full py-3 border border-gray-700 hover:bg-gray-800 rounded-xl font-bold text-sm">Cerrar sesión</button>
      </div>
    </>
  );
}

const TITULOS = {
  login: ['Iniciar sesión', 'Ingrese con su correo electrónico y contraseña.', 'Entrar'],
  register: ['Crear cuenta', 'Todos los campos son obligatorios.', 'Registrarme'],
  recover: ['Recuperar contraseña', 'Paso 1 de 2: ingrese su correo registrado.', 'Continuar'],
  recover2: ['Recuperar contraseña', 'Paso 2 de 2: responda su pregunta personal y defina una nueva contraseña.', 'Restablecer contraseña']
};

/* Cada paso se abre como una ventana nueva (como antes): nota = mensaje verde de arriba, correo = correo ya escrito,
   rec = datos de la recuperación en curso (correo, pregunta y token de recuperación). */
export default function AuthModal({ mode, nota = '', correo = '', rec = { correo: '', pregunta: '', token: '' } }) {
  const { seguirAuth, toast, closeModal, startSession, openLegal } = useApp();
  const f = useForm({ 'a-email': correo, 'a-acepta': false });
  const { v, set, err, fail, faltan, limpiar } = f;
  const [busy, run] = useBusy();
  const [preguntas, setPreguntas] = useState(preguntasCache || []);
  const ir = (m, extra = {}) => seguirAuth(m, extra); // conserva "continuar con el pago" si venía del carrito

  useEffect(() => {
    if (mode !== 'register' || preguntasCache) return;
    api('/auth/preguntas', { auth: false })
      .then((r) => { preguntasCache = r.preguntas; setPreguntas(r.preguntas); })
      .catch((e) => { toast(e.message, false); closeModal(); });
  }, [mode]); // eslint-disable-line react-hooks/exhaustive-deps

  async function enviar(e) {
    e.preventDefault(); limpiar();
    const em = String(v['a-email'] || '').trim().toLowerCase(), pw = v['a-pass'] || '';
    await run(async () => {
      try {
        if (mode === 'register') {
          if (faltan(['a-name', 'a-email', 'a-pass', 'a-pass2', 'a-q', 'a-ans'])) return;
          if (!/^[A-Za-zÁÉÍÓÚÜÑáéíóúüñ ]+$/.test(v['a-name'].trim())) return fail('a-name', 'El nombre solo puede tener letras y espacios');
          if (!EMAIL_RE.test(em)) return fail('a-email', 'El correo electrónico no tiene un formato válido');
          if (pwLargo(pw)) return fail('a-pass', 'La contraseña puede tener máximo 64 caracteres');
          if (!pwOk(pw)) return fail('a-pass', PW_ERR);
          if (pw !== v['a-pass2']) return fail('a-pass2', 'Las contraseñas no coinciden');
          if (String(v['a-ans']).trim().length < 3) return fail('a-ans', 'La respuesta a la pregunta personal debe tener mínimo 3 caracteres');
          if (String(v['a-ans']).trim().length > 64) return fail('a-ans', 'La respuesta a la pregunta personal admite máximo 64 caracteres');
          if (!v['a-acepta']) return fail('a-acepta', 'Debe aceptar los Términos y condiciones y autorizar el tratamiento de sus datos para crear la cuenta');
          const r = await api('/auth/registro', { method: 'POST', auth: false, body: { nombre_usuario: v['a-name'].trim(), correo_usuario: em, password_usuario: pw, id_pregunta: Number(v['a-q']), respuesta_usuario: v['a-ans'] } });
          toast(r.message);
          return ir('login', { nota: r.message, correo: em });
        }
        if (mode === 'recover') {
          if (faltan(['a-email'])) return;
          const r = await api('/auth/recuperar/pregunta', { method: 'POST', auth: false, body: { correo_usuario: em } });
          return ir('recover2', { rec: { correo: r.correo_usuario, pregunta: r.texto_pregunta, token: '' } });
        }
        if (mode === 'recover2') {
          if (faltan(rec.token ? ['a-pass', 'a-pass2'] : ['a-ans', 'a-pass', 'a-pass2'])) return;
          if (pwLargo(pw)) return fail('a-pass', 'La contraseña puede tener máximo 64 caracteres');
          if (!pwOk(pw)) return fail('a-pass', PW_ERR);
          if (pw !== v['a-pass2']) return fail('a-pass2', 'Las contraseñas no coinciden');
          let token = rec.token;
          if (!token) {
            try {
              const r = await api('/auth/recuperar/verificar', { method: 'POST', auth: false, body: { correo_usuario: rec.correo, respuesta_usuario: v['a-ans'] } });
              token = r.token_recuperacion;
            } catch (er) { return fail('a-ans', er.message); }
          }
          const r = await api('/auth/recuperar/restablecer', { method: 'POST', auth: false, body: { token_recuperacion: token, password_nueva: pw } });
          toast(r.message);
          return ir('login', { nota: r.message, correo: rec.correo });
        }
        // login (HU 02)
        if (faltan(['a-email', 'a-pass'])) return;
        const r = await api('/auth/login', { method: 'POST', auth: false, body: { correo_usuario: em, password_usuario: pw } });
        await startSession(r);
      } catch (er) {
        if (er.status === 409 && mode === 'register') return fail('a-email', er.message);
        if (mode === 'recover' && er.status !== 0) return fail('a-email', er.message);
        f.setFormErr(er.message);
      }
    });
  }

  const [titulo, sub, boton] = TITULOS[mode];
  const lk = (t, m) => <button type="button" onClick={() => ir(m)} className="underline underline-offset-2 hover:text-white">{t}</button>;
  const campo = (id, label, type = 'text', placeholder = '', extra = {}) => <Field id={id} label={label} type={type} placeholder={placeholder} value={v[id]} onChange={set(id)} error={err[id]} {...extra} />;

  return (
    <>
      <h2 id="modal-title" className="text-xl font-black mb-1 pr-10">{titulo}</h2>
      <p className="text-xs text-gray-400 mb-4">{sub}</p>
      {nota && <p role="status" className="ok-note">✔ {nota}</p>}
      <form onSubmit={enviar} noValidate>
        {mode === 'login' && <>
          {campo('a-email', 'Correo electrónico', 'email', 'correo@ejemplo.com', { autoComplete: 'email' })}
          {campo('a-pass', 'Contraseña', 'password', '', { autoComplete: 'current-password' })}
        </>}
        {mode === 'register' && <>
          {campo('a-name', 'Nombre', 'text', '', { autoComplete: 'name', maxLength: 100, help: 'Solo letras y espacios, máximo 100 caracteres.' })}
          {campo('a-email', 'Correo electrónico', 'email', 'correo@ejemplo.com', { autoComplete: 'email', maxLength: 120 })}
          {campo('a-pass', 'Contraseña', 'password', '', { autoComplete: 'new-password', maxLength: 64, help: PW_HELP })}
          {campo('a-pass2', 'Confirmar contraseña', 'password', '', { autoComplete: 'new-password', maxLength: 64 })}
          <SelectField id="a-q" label="Pregunta personal" value={v['a-q']} onChange={set('a-q')} error={err['a-q']}>
            <option value="">Seleccione una pregunta</option>
            {preguntas.map((q) => <option key={q.id_pregunta} value={q.id_pregunta}>{q.texto_pregunta}</option>)}
          </SelectField>
          {campo('a-ans', 'Respuesta a la pregunta personal', 'text', '', { autoComplete: 'off', maxLength: 64, help: 'De 3 a 64 caracteres. No distingue mayúsculas ni espacios al inicio o al final.' })}
          {/* Autorización de datos personales (Ley 1581 de 2012, art. 9): casilla obligatoria, sin marcar por defecto */}
          <div className="mb-4">
            <label className="flex items-start gap-2 text-xs text-gray-300 cursor-pointer">
              <input id="a-acepta" type="checkbox" checked={!!v['a-acepta']} onChange={(e) => f.setV((o) => ({ ...o, 'a-acepta': e.target.checked }))} aria-invalid={err['a-acepta'] ? 'true' : undefined} className="mt-0.5 w-4 h-4 shrink-0 accent-orange-500" />
              <span>He leído y acepto los <button type="button" onClick={() => openLegal('terminos')} className="text-brand-teal underline">Términos y condiciones</button> y autorizo el tratamiento de mis datos personales según la <button type="button" onClick={() => openLegal('privacidad')} className="text-brand-teal underline">Política de tratamiento de datos</button> (Ley 1581 de 2012).</span>
            </label>
            <p id="a-acepta-err" className="field-err" aria-live="polite">{err['a-acepta'] || ''}</p>
          </div>
        </>}
        {mode === 'recover' && campo('a-email', 'Correo electrónico', 'email', 'correo@ejemplo.com', { autoComplete: 'email' })}
        {mode === 'recover2' && <>
          <p className="text-xs font-semibold text-gray-300 mb-1">Su pregunta personal</p>
          <p className="mb-3 px-3 py-2.5 rounded-xl border border-gray-700 text-sm font-semibold">{rec.pregunta}</p>
          {rec.token ? <p className="ok-note">✔ Respuesta verificada. Defina su nueva contraseña.</p> : campo('a-ans', 'Respuesta', 'text', '', { autoComplete: 'off', maxLength: 64 })}
          {campo('a-pass', 'Nueva contraseña', 'password', '', { autoComplete: 'new-password', maxLength: 64, help: PW_HELP })}
          {campo('a-pass2', 'Confirmar nueva contraseña', 'password', '', { autoComplete: 'new-password', maxLength: 64 })}
        </>}
        <FormErr msg={f.formErr} />
        <BusyButton busy={busy} className="w-full py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">{boton}</BusyButton>
      </form>
      <div className="flex justify-between gap-3 text-xs text-gray-300 mt-4">
        {mode === 'login' ? <>{lk('Crear cuenta', 'register')}{lk('¿Olvidaste tu contraseña?', 'recover')}</> : lk('Volver a iniciar sesión', 'login')}
      </div>
    </>
  );
}
