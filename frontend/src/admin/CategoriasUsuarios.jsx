/* ===== Categorías (HU 19) y usuarios (HU 15–18) ===== */
import { useState } from 'react';
import { useApp } from '../store';
import { api } from '../lib/api';
import { errorTexto } from '../lib/formato';
import { BusyButton, Field, FI, FormErr, useBusy, useForm } from '../components/ui';
import { ADM, cargarCategoriasAdmin, paginar, qs, useCargar, VacioAdm } from './comun';

/* ---------- Categorías: son fijas; se pueden actualizar o inactivar, pero no se crean nuevas ---------- */
export function Categorias({ recargar, listo }) {
  const { showModal, confirmar, toast, cargarCategorias } = useApp();
  const [s] = useCargar(cargarCategoriasAdmin, listo);
  const estadoCat = async (id, accion) => {
    try { const r = await api(`/admin/categorias/${id}/${accion}`, { method: 'PATCH' }); toast(r.message); cargarCategorias(); }
    catch (e) { toast(e.message, false); }
    recargar();
  };
  if (s.cargando) return <p className="text-gray-400 text-sm">Cargando…</p>;
  const l = s.d || [];
  return <>
    <p className="text-xs text-gray-400 mb-4">Las categorías de la tienda son fijas (Bicicletas, Cascos, Accesorios y Repuestos): se pueden actualizar o inactivar, pero no se crean nuevas.</p>
    <div className="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl">
      <table className="w-full text-sm">
        <thead className="text-xs text-gray-400 text-left"><tr><th scope="col" className="p-3">Nombre</th><th scope="col">Estado</th><th scope="col" className="p-3">Acciones</th></tr></thead>
        <tbody>
          {l.map((c) => {
            const act = c.estado_categoria === 'Activo';
            return (
              <tr key={c.id_categoria} className={'border-t border-gray-800 ' + (act ? '' : 'opacity-60')}>
                <td className="p-3">{c.nombre_categoria}</td>
                <td>{act ? 'Activa' : 'Inactiva'}</td>
                <td className="p-3"><div className="flex gap-3 text-xs font-bold">
                  <button onClick={() => showModal(<FormCategoria c={c} alGuardar={recargar} />)} className="text-brand-teal underline">Actualizar</button>
                  <button onClick={() => confirmar(act ? '¿Seguro de inactivar esta categoría?' : '¿Seguro de activar esta categoría?', act ? 'Inactivar' : 'Activar', () => estadoCat(c.id_categoria, act ? 'inactivar' : 'activar'))} className={'underline ' + (act ? 'text-red-400' : 'text-brand-teal')}>{act ? 'Inactivar' : 'Activar'}</button>
                </div></td>
              </tr>
            );
          })}
          {!l.length && <tr><td colSpan="3" className="p-8 text-center text-gray-400">No hay categorías registradas</td></tr>}
        </tbody>
      </table>
    </div>
  </>;
}

function FormCategoria({ c, alGuardar }) {
  const { closeModal, toast, cargarCategorias } = useApp();
  const f = useForm({ 'k-name': c.nombre_categoria });
  const [busy, run] = useBusy();
  const guardar = async (e) => {
    e.preventDefault(); f.limpiar();
    if (f.faltan(['k-name'], 'El nombre de la categoría es obligatorio')) return;
    const eCat = errorTexto(f.v['k-name'], 'categoria');
    if (eCat) return f.fail('k-name', eCat);
    await run(async () => {
      try {
        const r = await api('/admin/categorias/' + c.id_categoria, { method: 'PUT', body: { nombre_categoria: f.v['k-name'].trim() } });
        closeModal(); toast(r.message); cargarCategorias(); alGuardar();
      } catch (er) { f.fail('k-name', er.message); }
    });
  };
  return <>
    <h2 id="modal-title" className="text-xl font-black mb-4 pr-10">Actualizar categoría</h2>
    <form onSubmit={guardar} noValidate>
      <Field id="k-name" label="Nombre de la categoría" value={f.v['k-name']} onChange={f.set('k-name')} error={f.err['k-name']} maxLength={60} />
      <FormErr msg={f.formErr} />
      <BusyButton busy={busy} className="w-full py-3 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Confirmar cambios</BusyButton>
    </form>
  </>;
}

/* ---------- Usuarios: listar, buscar, asignar rol y activar / desactivar ---------- */
export function Usuarios({ recargar, listo }) {
  const { user, confirmar, toast } = useApp();
  const [s] = useCargar(() => api('/admin/usuarios' + qs(ADM.uf)), listo);
  const [busca, setBusca] = useState(ADM.uf.buscar);
  const setUf = (campo, v) => { if (ADM.uf[campo] === v) return; ADM.uf[campo] = v; ADM.pg.users = 0; recargar(); };
  const cambiarRol = (u, nuevo) => confirmar(`¿Asignar el rol ${nuevo} a este usuario?`, 'Confirmar', async () => {
    try { const r = await api(`/admin/usuarios/${u.id_usuario}/rol`, { method: 'PATCH', body: { rol_usuario: nuevo } }); toast(r.message); }
    catch (e) { toast(e.message, false); }
    recargar();
  });
  const estadoUsr = async (id, estado) => {
    try { const r = await api(`/admin/usuarios/${id}/estado`, { method: 'PATCH', body: { estado_usuario: estado } }); toast(r.message); }
    catch (e) { toast(e.message, false); }
    recargar();
  };
  if (s.cargando) return <p className="text-gray-400 text-sm">Cargando…</p>;
  if (s.error) return <VacioAdm t={s.error} />;
  const r = s.d, yo = user.id_usuario;
  const pg = paginar('users', r.usuarios, recargar);
  return <>
    <div className="flex flex-wrap gap-3 mb-4 items-end">
      <label className="text-xs text-gray-300 w-full sm:w-auto">Buscar<input value={busca} placeholder="Nombre o correo (Enter)" onChange={(e) => setBusca(e.target.value)} onBlur={() => setUf('buscar', busca.trim())} onKeyDown={(e) => { if (e.key === 'Enter') setUf('buscar', busca.trim()); }} className={FI + ' w-full sm:w-64'} /></label>
      <label className="text-xs text-gray-300">Rol<select value={ADM.uf.rol} onChange={(e) => setUf('rol', e.target.value)} className={FI}><option value="">Todos</option><option>Cliente</option><option>Administrador</option></select></label>
      <label className="text-xs text-gray-300">Estado<select value={ADM.uf.estado} onChange={(e) => setUf('estado', e.target.value)} className={FI}><option value="">Todos</option><option>Activo</option><option>Inactivo</option></select></label>
    </div>
    <div className="overflow-x-auto bg-gray-900 border border-gray-800 rounded-2xl">
      <table className="w-full text-sm">
        <thead className="text-xs text-gray-400 text-left"><tr><th scope="col" className="p-3">Nombre</th><th scope="col">Correo</th><th scope="col">Rol</th><th scope="col">Estado</th><th scope="col" className="p-3">Cuenta</th></tr></thead>
        <tbody>
          {pg.vis.map((u) => {
            const act = u.estado_usuario === 'Activo', soyYo = u.id_usuario === yo;
            return (
              <tr key={u.id_usuario} className={'border-t border-gray-800 ' + (act ? '' : 'opacity-50')}>
                <td className="p-3">{u.nombre_usuario}{soyYo && <> <span className="text-[10px] text-brand-teal font-bold">(usted)</span></>}</td>
                <td>{u.correo_usuario}</td>
                {/* El rol no cambia hasta confirmar */}
                <td><select value={u.rol_usuario} onChange={(e) => cambiarRol(u, e.target.value)} disabled={soyYo} aria-label={`Rol de ${u.nombre_usuario}`} className="bg-gray-800 border border-gray-700 rounded-lg px-2 py-1 text-xs"><option>Cliente</option><option>Administrador</option></select></td>
                <td>{act ? 'Activa' : 'Inactiva'}</td>
                <td className="p-3">{soyYo ? <span className="text-xs text-gray-500">—</span> : <button onClick={() => confirmar(`¿${act ? 'Desactivar' : 'Activar'} la cuenta de ${u.nombre_usuario}?`, 'Confirmar', () => estadoUsr(u.id_usuario, act ? 'Inactivo' : 'Activo'))} className={'text-xs font-bold ' + (act ? 'text-red-400' : 'text-brand-teal')}>{act ? 'Desactivar' : 'Activar'}</button>}</td>
              </tr>
            );
          })}
          {!r.usuarios.length && <tr><td colSpan="5" className="p-8 text-center text-gray-400">{r.mensaje || 'No se encontraron usuarios'}</td></tr>}
        </tbody>
      </table>
    </div>
    {pg.nav}
  </>;
}
