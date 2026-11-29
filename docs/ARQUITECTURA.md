# Arquitectura del backend – Bike Store

**Estado:** implementado (backend + frontend HTML/JS en `frontend/`, servido por Express con `express.static`).

## Capas
```
Navegador (frontend/ en http://localhost:3000) o cliente REST (Ramcrack Request)
        │ HTTP JSON / multipart
        ▼
src/app.js  → cors, express.json, urlencoded, /uploads estático, /api, notFound, errorHandler
        ▼
routes/*            define URL + middlewares (verifyToken, requireRole, subirImagenProducto)
        ▼
controllers/*       toman req, llaman al servicio, arman {ok,message,...}
        ▼
services/*          reglas de negocio y SQL (aquí se hace la "caja blanca")
        ▼
config/db.js        pool mysql2/promise + query() + withTransaction()
        ▼
MySQL 8  (BD bikestore)
```
Transversales: `middlewares/auth.middleware.js` (Bearer JWT, usuario Activo, roles), `upload.middleware.js` (multer), `error.middleware.js` (AppError, MulterError, JSON inválido, ER_DUP_ENTRY, 500), `startup/seedAdmin.js`, `utils/`.

## Flujo de arranque (`server.js`)
1. Prueba `SELECT 1` al pool; si falla, mensaje claro y `exit(1)`.
2. `seedAdmin()` crea el primer Administrador si no hay ninguno (bcrypt, datos desde `.env`).
3. `app.listen(PORT)` (3000 por defecto).

## Seguridad
- bcrypt (`BCRYPT_ROUNDS`, 10) para `password_usuario` y `respuesta_usuario` (normalizada).
- JWT firmado con `JWT_SECRET`: `proposito:'acceso'` (8 h) o `'recuperacion'` (10 min).
- Cada petición protegida consulta el usuario en BD: si está Inactivo → 403.
- Roles: Cliente (`/carrito`, `/pedidos`), Administrador (`/admin/*`).

## Transacciones
`withTransaction` se usa en: agregar/modificar/eliminar del carrito (recalcula total) y en `pedido.service.pagar` (bloquea productos `FOR UPDATE`, descuenta stock, inserta pedido y pago_simulado).

## Modelo de datos (sin ciclos, 9 tablas / 8 relaciones)
pregunta_seguridad 1─N usuario · usuario 1─N carrito* · carrito 1─N contiene · producto 1─N contiene · categoria 1─N producto · carrito 1─1 pedido · pedido 1─1 pago_simulado · metodo_pago 1─N pago_simulado.
(*) carrito.id_usuario es índice normal; ver decisión 2 de HANDOFF.md. `contiene` PK compuesta (id_carrito, id_producto). ON DELETE CASCADE solo contiene→carrito; el resto RESTRICT.

## No existe
Pasarela de pago real, correo, almacenamiento en nube, rate limiting, helmet, paginación, logging estructurado.
