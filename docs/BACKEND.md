# Backend Bike Store – referencia detallada (código real en `../backend`)

## Dependencias (package.json)
bcrypt ^6, cors ^2.8.5, dotenv ^17, exceljs ^4.4, express ^5.1, jsonwebtoken ^9, multer ^2.0.2, mysql2 ^3.14, pdfkit ^0.17.1; dev: nodemon ^3.1.10.
Scripts: `dev` (nodemon server.js), `start`, `test:api` (node tests/api-smoke.js).

## Configuración (.env.example)
PORT=3000 · DB_HOST/PORT/USER/PASSWORD/NAME(bikestore) · JWT_SECRET · JWT_EXPIRES_IN=8h · BCRYPT_ROUNDS=10 · ADMIN_NOMBRE/EMAIL/PASSWORD/RESPUESTA · STOCK_BAJO_UMBRAL=5 · MAX_IMAGE_MB=5.
`env.js` tiene valores por defecto para todo; `DB_PASSWORD` vacío por defecto.

## Base de datos (`sql/bikestore_completo.sql`)
Recrea la BD (DROP/CREATE), 9 tablas con CHECK y FK, e inserta 5 preguntas de seguridad y 2 métodos de pago (Tarjeta de crédito o débito, Nequi). Datos incluidos en el mismo archivo: 4 categorías (Bicicletas, Cascos, Accesorios, Repuestos) 80 productos reales (20 por categoría; los 6 primeros con stocks 8,3,25,4,0,12 que usa `tests/api-smoke.js`), con imágenes `uploads/productos/ejemplo-*.png`, y 100 clientes con carrito activo.
Tipos exactos del diccionario: p. ej. `precio_producto DECIMAL(10,2)`, `total_carrito DECIMAL(12,2)`, `estado_* VARCHAR(10)` con CHECK Activo/Inactivo, `rol_usuario` Cliente/Administrador, `estado_pedido` solo 'Pagado', `estado_pago` solo 'Aprobado', `intentos_fallidos` 0..3.

## Convenciones de respuesta
Éxito `{ ok:true, message?, ...datos }`; error `{ ok:false, message }`. `mensaje` (sin "s") en listados vacíos.

## Endpoints (prefijo `/api`)
### Públicos
- `GET /health`
- `GET /auth/preguntas`
- `POST /auth/registro` `{nombre_usuario, correo_usuario, password_usuario, id_pregunta, respuesta_usuario}` → 201
- `POST /auth/login` `{correo_usuario, password_usuario}` → `{token, usuario, redireccion}` (`/admin/tablero` o `/catalogo`)
- `POST /auth/recuperar/pregunta` `{correo_usuario}`
- `POST /auth/recuperar/verificar` `{correo_usuario, respuesta_usuario}` → `{token_recuperacion}`; 401 con intentos restantes; 429 si bloqueado
- `POST /auth/recuperar/restablecer` `{token_recuperacion, password_nueva}`
- `GET /catalogo?categoria=&buscar=&orden=precio_asc|precio_desc` · `GET /catalogo/categorias` · `GET /catalogo/:id`
### Sesión
- `GET /auth/perfil`
### Cliente (`requireRole('Cliente')`)
- `GET /carrito` · `POST /carrito/items {id_producto,cantidad}` · `PUT /carrito/items/:id_producto {cantidad}` · `DELETE /carrito/items/:id_producto`
- `GET /pedidos/metodos-pago` · `GET /pedidos/resumen` · `POST /pedidos/pagar` · `GET /pedidos` · `GET /pedidos/:numero` · `GET /pedidos/:numero/factura` · `GET /pedidos/:numero/factura/pdf`
- Cuerpo de `pagar`: `{id_metodo_pago, direccion_envio}` + campos del método (ver `GET /pedidos/metodos-pago` → `campos_requeridos`).
### Administrador (`requireRole('Administrador')`)
- Productos: `GET/POST /admin/productos` (POST multipart con `imagen_producto`), `GET/PUT /admin/productos/:id`, `PATCH /:id/inactivar`, `PATCH /:id/activar`. Filtros GET: `estado, categoria, buscar`.
- Categorías: `GET/POST /admin/categorias`, `PUT /:id`, `PATCH /:id/inactivar|activar`.
- Usuarios: `GET /admin/usuarios?buscar=&rol=&estado=`, `GET /:id`, `PATCH /:id/rol {rol_usuario}`, `PATCH /:id/estado {estado_usuario}`.
- `GET /admin/tablero`, `GET /admin/alertas`, `GET /admin/informes/ventas|productos-mas-vendidos|pedidos`, `GET /admin/informes/exportar?tipo=&formato=excel|pdf`. Filtros: `fecha_inicio, fecha_fin (AAAA-MM-DD), id_categoria`.

## Reglas por servicio (qué mirar al modificar)
- **auth.service**: validaciones HU 01; login; recuperación con `TIMESTAMPDIFF(SECOND, NOW(), bloqueado_hasta)`; al vencer el bloqueo se reinicia el contador; éxito reinicia intentos.
- **carrito.service**: carrito activo = el del usuario sin pedido asociado (LEFT JOIN pedido); se crea al primer agregar; el mismo producto suma cantidad; rechaza agotado, inexistente/inactivo y superar stock.
- **pedido.service**: `CAMPOS_METODO` por nombre de método (método desconocido → 400); simulación 0000; revalida stock con `FOR UPDATE`; `valor_pago = total_carrito`.
- **producto.service**: valida campos, categoría activa, nombre único, imagen obligatoria al crear; en actualización parcial devuelve `imagenAnterior` para que el controlador la borre.
- **usuario.service**: rol distinto del actual; no autodesactivación; ≥1 admin activo.
- **informe.service**: todo calculado desde `pedido ⨝ contiene ⨝ producto` (nada almacenado); sin datos → mensaje o 404 al exportar.

## Pruebas
`tests/api-smoke.js` (fetch nativo Node 18+): 102 verificaciones; BASE_URL configurable; con `DESBLOQUEAR_SQL` (comando que pone `bloqueado_hasta` en el pasado, con `{correo}`) prueba también el flujo tras el bloqueo. Es repetible (correos únicos, comparaciones relativas).

## Cómo verificar rápido
```
mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore_completo.sql
cp .env.example .env   # poner DB_PASSWORD
npm i && npm run dev
npm run test:api       # otra terminal
```
