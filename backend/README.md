# Bike Store – Backend (API REST, Node.js + Express + MySQL) + Frontend

API REST + tienda web (HTML + JavaScript, carpeta `../frontend`, servida por este mismo servidor en `http://localhost:3000`). Cubre los RF de Bike Store según las HU 01–23. La base de datos sigue el **ER, el MER y el Diccionario de Datos** del equipo (9 tablas, 8 relaciones, **sin ciclos cerrados**). Contraseñas y respuesta personal protegidas con **bcrypt**; sesiones con **JWT**.

**Equipo:** Melanny Elizabeth Martinez Delgado, Jose Luis Caicedo Vergara, Gaby Alejandra Gamboa.

## 1. Requisitos
- Node.js 18 o superior (probado con Node 22 y Node 24)
- MySQL 8 o superior (probado con MySQL 8 y 9.7; Workbench o consola)
- Navegador actualizado (el frontend carga Tailwind, Inter y Lucide desde internet)
- VS Code con la extensión **Ramcrack Request** (para las pruebas)

## 2. Estructura
```
frontend/                     # tienda web (se sirve en http://localhost:3000)
├── index.html                # vistas: inicio, catálogo, mis pedidos, administración
├── css/styles.css            # sistema de diseño (modo claro/oscuro)
└── js/
    ├── api.js                # cliente de la API (fetch + token JWT)
    ├── ui.js                 # modales, formularios, avisos, tema
    ├── tienda.js             # catálogo, carrito, cuenta, pago, pedidos y factura
    └── admin.js              # tablero, informes, productos, categorías, usuarios
sql/                          # fuera de backend/
├── bikestore.sql             # CREA la BD completa (tablas + preguntas + métodos de pago)
└── datos_prueba.sql          # INSERT INTO de categorías y productos de ejemplo
backend/
├── server.js                 # arranque (verifica BD, crea admin, escucha :3000)
├── package.json
├── .env.example              # copiar a .env
├── src/
│   ├── app.js
│   ├── config/               # env.js, db.js
│   ├── routes/               # auth, catalogo, carrito, pedido, admin
│   ├── controllers/
│   ├── services/             # lógica de negocio (caja blanca: se prueba por separado)
│   ├── middlewares/          # auth (JWT + roles), upload (imágenes), errores
│   ├── startup/seedAdmin.js  # crea el administrador inicial
│   └── utils/
├── uploads/productos/        # imágenes de los productos (se sirven en /uploads/...)
├── tests/api-smoke.js        # prueba automática de toda la API
└── docs/ramcrack.md          # guía detallada de pruebas con Ramcrack
```

## 3. Puesta en marcha (paso a paso)

**Paso 1 – Crear la base de datos.**

**Opción rápida (recomendada): un solo archivo con todo.** `sql/bikestore_completo.sql` crea la BD y la deja poblada (esquema + datos de prueba + 900 productos y 100 clientes con carrito). En Workbench: *File → Open SQL Script* → `bikestore_completo.sql` → ejecutar todo con el rayo. Por consola, desde la raíz:
```bash
mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore_completo.sql
```
Borra y vuelve a crear la BD `bikestore`. Funciona con el *Safe Updates mode* de Workbench activo (lo desactiva solo durante el script y lo restaura).

**Opción por partes.** Desde la carpeta raíz del proyecto (`bike_store`):
```bash
mysql -u root -p --default-character-set=utf8mb4 < sql/bikestore.sql
mysql -u root -p --default-character-set=utf8mb4 < sql/datos_prueba.sql
```
(En Workbench: *File → Open SQL Script*, ejecutar `bikestore.sql` y luego `datos_prueba.sql` con el rayo.)

En Windows PowerShell, si `mysql` no se reconoce, use la ruta completa del programa (ajuste la versión):
```powershell
Get-Content -Raw -Encoding UTF8 sql\bikestore.sql | & "C:\Program Files\MySQL\MySQL Server 9.7\bin\mysql.exe" -u root -p --default-character-set=utf8mb4
Get-Content -Raw -Encoding UTF8 sql\datos_prueba.sql | & "C:\Program Files\MySQL\MySQL Server 9.7\bin\mysql.exe" -u root -p --default-character-set=utf8mb4
```

**Paso 1b (opcional) – Datos masivos.** Desde `backend/`:
```bash
node scripts/descargar-imagenes.js            # baja ~156 fotos libres de Unsplash a uploads/productos/seed-*.jpg
node scripts/generar-datos-masivos.js --cargar   # escribe ../sql/datos_masivos.sql y lo carga en la BD del .env
```
Crea 900 productos (600 bicicletas, 120 repuestos, 90 cascos, 90 accesorios), 100 clientes (`cliente001@bikestore.test` … `cliente100@bikestore.test`, contraseña `Cliente123*`, respuesta `bikestore`; uno de cada 10 queda Inactivo) y un carrito activo con 1 a 10 productos por cliente. El único administrador sigue siendo el del `.env`. Se puede repetir: primero borra lo sembrado antes.

**Paso 2 – Configurar el entorno.** Copie `.env.example` como `.env` y ponga su contraseña de MySQL:
```bash
cp .env.example .env        # en Windows: copy .env.example .env
```
Edite `DB_PASSWORD=` con la contraseña de su MySQL. Lo demás puede quedar igual.

**Paso 3 – Instalar y ejecutar.**
```bash
npm i
npm run dev
```
Debe ver: `Bike Store API lista en http://localhost:3000`. Abra `http://localhost:3000/api/health` → `{"ok":true,...}`.

**Administrador inicial** (se crea solo al arrancar): `admin@bikestore.com` / `Admin123*` (cámbielos en `.env` si quiere).

Si aparece un error de conexión, revise `.env` (usuario/contraseña) y que ejecutó `sql/bikestore.sql`.

**Paso 4 – Abrir la tienda.** Con el servidor encendido abra **`http://localhost:3000`** en el navegador (recomendado). También funciona abriendo `frontend/index.html` con Live Server (`:5500`) o como archivo: en ese caso `js/api.js` llama a `http://localhost:3000/api`, así que el backend debe estar encendido.

### 3.1 Qué hace el frontend
| Vista | Quién | Qué usa de la API |
|---|---|---|
| Inicio y catálogo (filtro por categoría, búsqueda, orden por precio, rango de precio, detalle) | todos | `GET /catalogo`, `/catalogo/categorias`, `/catalogo/:id` |
| Carrito lateral | todos | visitante: se guarda en el navegador; al iniciar sesión como Cliente se pasa a `POST /carrito/items`. Cliente: `GET/POST/PUT/DELETE /carrito...` |
| Ingresar / Crear cuenta / Recuperar contraseña | todos | `/auth/login`, `/auth/registro`, `/auth/preguntas`, `/auth/recuperar/*`, `/auth/perfil` |
| Pago simulado (los campos de cada método salen de `campos_requeridos`) | Cliente | `GET /pedidos/resumen`, `POST /pedidos/pagar` |
| Mis pedidos, detalle, factura y PDF | Cliente | `GET /pedidos`, `/pedidos/:n`, `/pedidos/:n/factura`, `/factura/pdf` |
| Admin: Tablero, Informes (exportar Excel/PDF), Productos (con imagen), Categorías, Usuarios | Administrador | `/admin/*` |

Notas del frontend:
- Solo guarda en el navegador el token de sesión, el tema claro/oscuro y el carrito del visitante. Todo lo demás vive en MySQL.
- El carrito del Cliente vive en el servidor: **se conserva al cerrar sesión** y reaparece al volver a iniciarla (en cualquier navegador).
- Pago: Tarjeta de crédito o débito o Nequi. El número de tarjeta se agrupa de 4 en 4 y el vencimiento pone la `/` automáticamente.
- El filtro de **rango de precio** se aplica en el navegador sobre la lista que devuelve `GET /catalogo` (el backend no tiene ese filtro).
- No se muestran especificaciones técnicas ni reseñas: no existen en el modelo de datos.
- Las cuentas de **Administrador no compran** (el backend exige rol Cliente en `/carrito` y `/pedidos`).
- Si el token vence o la cuenta se inactiva, la sesión se cierra sola y se avisa.

## 4. Pruebas de backend con Ramcrack Request

### 4.1 Preparar Ramcrack
1. En VS Code: *Extensions* → buscar **Ramcrack Request** → *Install*. Abra su panel (icono de la barra lateral).
2. Cree una **colección** llamada `BikeStore`.
3. Cree un **entorno/variables** con `base_url = http://localhost:3000/api` y `token` (vacío por ahora).
4. En cada petición use la URL `{{base_url}}/...`. En las que piden sesión, pestaña **Auth → Bearer Token** con `{{token}}`.
5. Para guardar el token automáticamente: en la petición de login use la opción **guardar en variable** (o *Save response to variable*) con la ruta `json.token` → variable `token`. Si su versión no lo tiene, copie el token de la respuesta y péguelo en la variable `token`.
6. Para enviar JSON: pestaña **Body → JSON**. Para subir imagen: **Body → Form/Multipart** (ver 4.4).

> Use **dos variables de token**: `token_admin` y `token_cliente`, así alterna fácil entre roles.

### 4.2 Mapa de rutas (todas con prefijo `/api`)
| Método | Ruta | Quién | HU / RF |
|---|---|---|---|
| GET | `/health` | público | — |
| GET | `/auth/preguntas` | público | HU 01 |
| POST | `/auth/registro` | público | HU 01 |
| POST | `/auth/login` | público | HU 02 |
| GET | `/auth/perfil` | sesión | HU 02 |
| POST | `/auth/recuperar/pregunta` | público | HU 03 |
| POST | `/auth/recuperar/verificar` | público | HU 03 |
| POST | `/auth/recuperar/restablecer` | público | HU 03 |
| GET | `/catalogo` (`?categoria=&buscar=&orden=precio_asc\|precio_desc`) | público | HU 04 |
| GET | `/catalogo/categorias` · `/catalogo/:id` | público | HU 04 |
| GET | `/carrito` | Cliente | HU 05 |
| POST | `/carrito/items` | Cliente | HU 05 |
| PUT | `/carrito/items/:id_producto` | Cliente | HU 05 |
| DELETE | `/carrito/items/:id_producto` | Cliente | HU 05 |
| GET | `/pedidos/metodos-pago` · `/pedidos/resumen` | Cliente | HU 06 |
| POST | `/pedidos/pagar` | Cliente | HU 06 |
| GET | `/pedidos` · `/pedidos/:numero` | Cliente | HU 06 |
| GET | `/pedidos/:numero/factura` · `/factura/pdf` | Cliente | factura |
| GET/POST/PUT | `/admin/productos` · `/admin/productos/:id` | Admin | HU 07, 09 |
| PATCH | `/admin/productos/:id/inactivar` · `/activar` | Admin | HU 10, 20 |
| GET/POST/PUT | `/admin/categorias` · `/admin/categorias/:id` | Admin | HU 19 |
| PATCH | `/admin/categorias/:id/inactivar` · `/activar` | Admin | HU 19 |
| GET | `/admin/usuarios` (`?buscar=&rol=&estado=`) · `/:id` | Admin | HU 15 |
| PATCH | `/admin/usuarios/:id/rol` · `/estado` | Admin | HU 16, 17, 18 |
| GET | `/admin/tablero` | Admin | HU 11 |
| GET | `/admin/alertas` | Admin | HU 22 |
| GET | `/admin/informes/ventas` · `/productos-mas-vendidos` · `/pedidos` | Admin | HU 12, 13 |
| GET | `/admin/informes/exportar?tipo=...&formato=excel\|pdf` | Admin | HU 14 |

Filtros de tablero/informes: `?fecha_inicio=2026-01-01&fecha_fin=2026-12-31&id_categoria=1`.

### 4.3 Secuencia recomendada de pruebas (copie los bodies)

**A. Registro y login**
1. `GET {{base_url}}/auth/preguntas` → ver las 5 preguntas.
2. `POST {{base_url}}/auth/registro`
```json
{ "nombre_usuario": "Ana Pérez", "correo_usuario": "ana@correo.com", "password_usuario": "Cliente123*", "id_pregunta": 1, "respuesta_usuario": "Rocky" }
```
   Esperado 201. Pruebe errores: correo repetido (409), contraseña "abc" (400), campos vacíos (400).
3. `POST {{base_url}}/auth/login` con `{ "correo_usuario": "ana@correo.com", "password_usuario": "Cliente123*" }` → guardar `json.token` en `token_cliente`. Respuesta trae `redireccion: "/catalogo"`.
4. Login del admin `{ "correo_usuario": "admin@bikestore.com", "password_usuario": "Admin123*" }` → guardar en `token_admin` (`redireccion: "/admin/tablero"`).

**B. Catálogo (sin token)**
- `GET {{base_url}}/catalogo` · `?orden=precio_desc` · `?categoria=2` · `?buscar=casco` · `GET /catalogo/1`.
- El producto 5 sale con `"disponibilidad": "Agotado"` (stock 0).

**C. Carrito (token_cliente)**
- `POST /carrito/items` `{ "id_producto": 3, "cantidad": 2 }` → 201, `total_carrito` 370000.
- `POST /carrito/items` con producto 5 → 409 (agotado). Con cantidad mayor al stock → 409.
- `PUT /carrito/items/3` `{ "cantidad": 1 }` · `DELETE /carrito/items/3` · `GET /carrito`.

**D. Pago y factura (token_cliente)**
- `GET /pedidos/metodos-pago` → ver los campos que pide cada método.
- `GET /pedidos/resumen`.
- `POST /pedidos/pagar`
  - Métodos de pago: **Tarjeta de crédito o débito** (id 1) y **Nequi** (id 2).
  - Tarjeta: `{ "id_metodo_pago": 1, "direccion_envio": "Calle 1 # 2-3", "numero_tarjeta": "4111111111111111", "nombre_titular": "Ana Pérez", "fecha_vencimiento": "12/30", "codigo_seguridad": "123" }` (número de 13 a 19 dígitos, vencimiento MM/AA no vencido, código de 3 o 4 dígitos).
  - Nequi: `{ "id_metodo_pago": 2, "direccion_envio": "Calle 1 # 2-3", "numero_celular": "3001234567" }` (10 dígitos, empieza por 3).
  - **Simulación de rechazo:** si el número (tarjeta o celular) **termina en `0000`** el pago se rechaza (402), no se crea pedido y el carrito se conserva.
  - Éxito 201: devuelve `numero_pedido` único, estado `Pagado`; el stock se descuenta.
- `GET /pedidos` · `GET /pedidos/1` · `GET /pedidos/1/factura` · `GET /pedidos/1/factura/pdf` (en Ramcrack use *Send and Download* o abra la respuesta como archivo).
- No se guardan los datos de la tarjeta/cuenta (solo se validan).

**E. Recuperar contraseña (3 intentos → bloqueo 15 min)**
1. `POST /auth/recuperar/pregunta` `{ "correo_usuario": "ana@correo.com" }`
2. `POST /auth/recuperar/verificar` `{ "correo_usuario": "ana@correo.com", "respuesta_usuario": "mala" }` → 401 "quedan 2"; repetir → 401 "queda 1"; tercera → 429 bloqueado.
3. Para no esperar 15 min, desbloquee con SQL: `UPDATE usuario SET bloqueado_hasta = NULL, intentos_fallidos = 0 WHERE correo_usuario = 'ana@correo.com';`
4. `verificar` con `"respuesta_usuario": "rocky"` (no distingue mayúsculas ni espacios) → 200 con `token_recuperacion`.
5. `POST /auth/recuperar/restablecer` `{ "token_recuperacion": "<token>", "password_nueva": "Nueva456#" }`

**F. Administrador (token_admin)**
- Categorías: `POST /admin/categorias` `{ "nombre_categoria": "Ropa" }` · `PATCH /admin/categorias/1/inactivar` (409 si tiene productos activos).
- Usuarios: `GET /admin/usuarios?buscar=ana` · `PATCH /admin/usuarios/2/rol` `{ "rol_usuario": "Administrador" }` · `PATCH /admin/usuarios/2/estado` `{ "estado_usuario": "Inactivo" }` (el admin no puede desactivarse a sí mismo; siempre debe quedar un admin).
- Cuenta inactiva: su login da 403 "Su cuenta se encuentra inactiva…".
- `GET /admin/tablero` · `GET /admin/alertas` · `GET /admin/informes/ventas?fecha_inicio=2026-01-01&fecha_fin=2026-12-31` · `/informes/productos-mas-vendidos` · `/informes/pedidos`.
- Exportar: `GET /admin/informes/exportar?tipo=ventas&formato=excel` (o `pdf`).
- Con `token_cliente`, cualquier `/admin/...` da **403**; sin token da **401**.

### 4.4 Subir imágenes de productos (HU 07 / HU 09)
En Ramcrack: método **POST**, URL `{{base_url}}/admin/productos`, Auth Bearer `{{token_admin}}`, **Body → Form (multipart)**:

| Campo | Tipo | Ejemplo |
|---|---|---|
| nombre_producto | texto | Guantes Pro |
| descripcion_producto | texto | Guantes de ciclismo |
| precio_producto | texto | 55000 |
| cantidad_stock | texto | 10 |
| id_categoria | texto | 3 |
| **imagen_producto** | **archivo** | su `.jpg` o `.png` |

- El campo del archivo **debe llamarse `imagen_producto`**. Solo JPG o PNG (máx. 5 MB, ajustable con `MAX_IMAGE_MB`).
- La respuesta trae `imagen_url` (ej. `/uploads/productos/1700000000-123.png`). Ábrala en el navegador: `http://localhost:3000/uploads/productos/...`.
- Actualizar: `PUT {{base_url}}/admin/productos/7` con los campos que quiera cambiar (y opcionalmente una nueva `imagen_producto`; la anterior se borra, salvo las `ejemplo-*` y `seed-*`, que comparten varios productos).
- Errores a probar: precio 0 → 400, cantidad negativa → 400, nombre repetido → 409, GIF → 400, sin imagen al crear → 400.
- Inactivar/reactivar: `PATCH /admin/productos/7/inactivar` y `/activar` (no se reactiva si su categoría está inactiva). Un producto inactivo desaparece del catálogo.

### 4.5 Pruebas en Ramcrack (pestaña *Tests*)
Para cada petición puede validar: código de estado (ej. `201`), tiempo de respuesta y campos del JSON (ej. `ok == true`). Los códigos esperados están en las tablas de arriba (400 datos inválidos, 401 sin sesión/credenciales, 402 pago rechazado, 403 sin permisos/cuenta inactiva, 404 no existe, 409 regla de negocio, 429 bloqueo de recuperación).

## 5. Pruebas automáticas (caja blanca / regresión)
Con el servidor encendido en otra terminal:
```bash
npm run test:api
```
Ejecuta 102 verificaciones sobre todos los RF/HU (registro, login, recuperación, catálogo, carrito, pagos, imágenes, roles, informes, exportación) y termina con `Resultado: N correctas, 0 con falla`. Se puede repetir las veces que quiera (usa correos únicos).
La lógica está aislada en `src/services/*` (sin dependencia de Express), por lo que cada regla de negocio puede probarse por separado: validaciones, bloqueo de 3 intentos, stock, recálculo de total, reglas de roles.

## 6. Decisiones frente al Diccionario de Datos (léalas)
1. **`carrito.id_usuario`** (confirmado 2026-11-27): **índice normal, no UNIQUE**. Un usuario puede tener varios carritos en el tiempo (uno por compra), pero el servicio garantiza **un solo carrito activo** (sin pedido). Ese carrito **se conserva aunque el cliente cierre sesión**: al volver a entrar encuentra los mismos productos. Corregido en el diccionario (campo `carrito.id_usuario` y RN-05).
2. **Factura**: el ER no tiene tabla factura; se **deriva del pedido** (`FAC-000001`) en JSON y PDF.
3. **Métodos y datos de pago** (confirmado 2026-11-27): solo **Tarjeta de crédito o débito** y **Nequi** (PSE eliminado). Los datos se validan pero **no se almacenan**; el rechazo simulado es un número que termina en `0000`. Documentado en el diccionario (dominio de `nombre_metodo` y RN-09).
4. **Umbral de existencias bajas = 5** (`STOCK_BAJO_UMBRAL`, confirmado 2026-11-27; RN-14 del diccionario). También se aplican: al menos un administrador activo y categoría con productos activos no se inactiva.
5. Atributos derivados (`subtotal`, `disponibilidad`, alertas e informes) se calculan, no se almacenan; `total_carrito` sí.

## 7. Problemas comunes
| Síntoma | Solución |
|---|---|
| `Access denied for user 'root'` | Corrija `DB_USER`/`DB_PASSWORD` en `.env` |
| `Unknown database 'bikestore'` / tablas inexistentes | Ejecute `sql/bikestore.sql` |
| Acentos raros en preguntas/métodos | Ejecute los SQL con `--default-character-set=utf8mb4` (o desde Workbench) |
| `EADDRINUSE :3000` | Otro proceso usa el puerto; cambie `PORT` en `.env` |
| 401 en rutas protegidas | Falta Auth Bearer con el token del login (vence a las 8 h) |
| 403 en `/admin` | Está usando el token de un Cliente |
| La imagen no sube | El campo debe llamarse `imagen_producto`, ser JPG/PNG y el Body debe ser Form/Multipart |
