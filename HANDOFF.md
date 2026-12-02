# HANDOFF – Proyecto Bike Store (transferencia a Claude Code)

Fecha de corte: 2026-11-27. Autor del encargo: Jose Luis Caicedo Vergara (aprendiz ADSO, SENA – Centro de Biotecnología Industrial, Palmira / Candelaria).
Equipo: Melanny Elizabeth Martinez Delgado, Jose Luis Caicedo Vergara, Gaby Alejandra Gamboa.
Idioma de trabajo: **español**, estilo conciso. Preferencia declarada: entregar archivos completos y funcionales, sin mostrar el proceso técnico intermedio.

---
## ⚠️ AVISO DE DISCREPANCIA (leer primero)
El encargo de esta transferencia describía el proyecto como una *"fábrica automatizada de videos de terror psicológico para YouTube"* (guiones, escenas, imágenes, animación, narración, música, SFX, subtítulos, edición, miniaturas, publicación en YouTube).

**Nada de eso fue discutido, acordado ni implementado en esta conversación.** Una búsqueda en todo el historial solo encuentra esas palabras en el mensaje que pidió este documento. El proyecto real trabajado de principio a fin es **Bike Store** (tienda en línea de bicicletas y accesorios, SENA ADSO).

Por tanto:
- Este HANDOFF documenta **Bike Store**, fielmente.
- La fábrica de videos **no se documenta como funcionalidad, decisión ni requisito**, porque no existe en el historial. Si es un proyecto distinto, requiere su propio levantamiento de requisitos; no hay que mezclarlo con este repositorio.
- Claude Code NO debe asumir ninguna parte de esa fábrica de videos a partir de este documento.

---
## 1. Objetivo del proyecto
Bike Store es un proyecto didáctico del SENA (ADSO): tienda en línea de bicicletas y accesorios. Un cliente consulta el catálogo (sin sesión), se registra, inicia sesión, arma un carrito, paga con un **pago simulado** (tarjeta de crédito o débito o Nequi) y obtiene un pedido con número único y factura. Un administrador gestiona productos (con imagen), categorías, usuarios/roles, ve un tablero, alertas de inventario e informes exportables.

El trabajo del equipo ha sido sobre todo **documentación académica** (RF, CU, HU, MER, ER, diccionario de datos, arquitectura) y, en la última etapa, un **backend funcional** que implementa todo eso. Al finalizar el proyecto: backend API REST sobre MySQL, probado con Ramcrack Request (VS Code), que cumpla todos los RF y las HU 01–23. **Solo backend; el usuario pidió expresamente no hacer frontend.**

## 2. Requisitos y funcionalidades
Fuentes: `ProyectoDidactico-BikeStore-Aprendiz.docx` (RF/RNF), `Requerimientos_Funcionales_y_Casos_de_Uso.docx`, `HISTORIA_DE_USUARIO_01*.pdf` (HU 01–23), `Diccionario_Datos_BikeStore.pdf` (RN-01..RN-17). Estos archivos los aportó el usuario y no están en este paquete salvo los que generamos (ver `referencias/`). RF numerados RF-01..RF-31; el usuario exigió: **ninguno puede faltar**.

### Implementado en el backend (verificado con `npm run test:api`, 102 verificaciones, 0 fallas)
| Área | Funcionalidad | HU |
|---|---|---|
| Cuenta | Registro (nombre, correo, contraseña, pregunta personal + respuesta); lista de 5 preguntas | 01 |
| Cuenta | Login con redirección por rol; inactivo no entra (403); perfil | 02 |
| Cuenta | Recuperación por pregunta personal: 3 intentos → bloqueo 15 min; token de recuperación 10 min | 03 |
| Catálogo | Público; solo productos y categorías Activos; filtro categoría, búsqueda por nombre, orden precio asc/desc; detalle; disponibilidad calculada | 04 |
| Carrito | Ver/agregar/modificar/eliminar; valida stock; recalcula `total_carrito`; conserva `precio_unitario` | 05 |
| Pedido | Resumen, métodos de pago activos, pago simulado, pedido solo si el pago se aprueba, número único, descuento de stock, historial, detalle | 06 |
| Factura | Derivada del pedido (`FAC-000001`), JSON y PDF | RF factura |
| Productos (admin) | Crear/actualizar con **imagen** (JPG/PNG), inactivar/reactivar, listar con filtros | 07, 09, 10, 20 |
| Categorías (admin) | Crear/actualizar/inactivar/activar | 19 |
| Usuarios (admin) | Listar/buscar, cambiar rol, cambiar estado | 15–18 |
| Tablero e informes | Tablero, ventas, productos más vendidos, pedidos; filtros fecha y categoría; exportar Excel/PDF | 11–14 |
| Alertas | Agotado / Existencias bajas (umbral 5) | 22 |

### Pendiente / no hecho
- **Frontend**: no existe ni se pidió en esta etapa.
- ~~Cuadernos de Python~~: **descartados por el usuario (2026-11-27)**, ya no forman parte del encargo.
- Colección importable de Ramcrack: no se generó (solo guía en README/docs).
- Pruebas unitarias aisladas de servicios (jest, etc.): no existen; solo la prueba de humo HTTP.
- Cobertura exacta RF-por-RF: se mapeó por diseño (RF→HU→endpoints) pero **no hay una matriz de trazabilidad formal** guardada. Conviene crearla.
- Reglas HU 21 y 23 (disponibilidad / subtotal): cubiertas como atributos derivados en respuestas; no hay endpoint dedicado.

## 3. Arquitectura
- **Stack:** Node.js (probado v22) + Express 5, mysql2/promise, MySQL 8.
- **Librerías:** bcrypt (contraseña y respuesta personal), jsonwebtoken, multer (disco), dotenv, cors, pdfkit (PDF), exceljs (Excel), nodemon (dev).
- **Patrón en capas** (el equipo documentó una arquitectura en capas en `Ev_Arquitectura_BikeStore_EquipoX_CaicedoVergara.docx`): `routes → controllers → services → db`, con middlewares transversales (JWT/roles, subida de imágenes, errores). Estilo tomado del `laboratorio_crud-main.zip` (respuestas `{ok,message,...}`, `AppError`, `seedAdmin`).
- **Sin servicios externos.** Pagos simulados; no hay pasarela, correo ni almacenamiento en nube. Imágenes en disco local `uploads/productos/`, servidas en `/uploads`.
- **Frontend:** no existe. Los documentos de arquitectura previos mencionan una arquitectura React/Express (ver `referencias/` y memoria del proyecto), pero solo se construyó el backend.
- Detalle en `docs/ARQUITECTURA.md` y `docs/BACKEND.md`.

## 4. Backend entregado
Ver `docs/BACKEND.md` (endpoints, reglas, modelos, configuración). Código real en `backend/`. Entregado al usuario como `backend.zip` (88 KB).

## 5. Estructura de archivos
```
HANDOFF.md  CLAUDE.md
docs/ARQUITECTURA.md  docs/BACKEND.md
backend/                  # código real, sin node_modules ni .env
  server.js  package.json  package-lock.json  .env.example  README.md
  ../sql/bikestore_completo.sql   # único SQL: esquema + datos de prueba + datos masivos
  src/app.js
  src/config/{env,db}.js
  src/routes/{index,auth,catalogo,carrito,pedido,admin}.routes.js
  src/controllers/{auth,catalogo,carrito,pedido,admin}.controller.js
  src/services/{auth,catalogo,categoria,producto,carrito,pedido,usuario,informe}.service.js
  src/middlewares/{auth,error,upload}.middleware.js
  src/startup/seedAdmin.js
  src/utils/{AppError,jwt,validators,format}.js
  tests/api-smoke.js
  uploads/productos/ejemplo-*.png
  docs/ramcrack.md
referencias/              # entregables previos del equipo (ER, MER, diccionario, CU, HU, arquitectura)
```
`referencias/` contiene lo generado en la conversación: ER_BikeStore_pata_de_gallina (.drawio/.png), MER_BikeStore_sin_ciclos (.drawio/.png) y MER_BikeStore_corregido.drawio, Ev_Diccionario_ActIntegradora…docx, Ev_Arquitectura…docx, CU01/CU02/CU-03/CU01-CU03…docx, HU-01/03/04/05/06/07…docx. **No incluye** los insumos originales del usuario (PDFs de HU, diccionario PDF, laboratorio zip, api_request.pdf, RF .docx): vuelva a pedirlos si hacen falta.

## 6. Integraciones
- **Ramcrack Request** (extensión gratuita de VS Code, tipo Thunder Client): herramienta de prueba de la API. Variables `{{base_url}}`, `{{token}}`, Auth Bearer, Body JSON o Form/multipart, "guardar en variable" (`json.token`), Tests. El PDF `api_request.pdf` salió ilegible (imagen), así que la guía se escribió de memoria; los nombres de menú pueden variar.
- **MySQL 8**: conexión por pool con `.env`.
- No hay integración con YouTube ni con ningún servicio de IA/medios en este proyecto.

## 7. Decisiones tomadas (no cambiar sin consultar)
Técnicas y de datos:
1. BD = ER + MER + Diccionario del equipo: 9 tablas, 8 relaciones, **sin ciclos cerrados**. "No crear ni suponer nada" fuera de eso.
2. **`carrito.id_usuario` con INDEX normal, no UNIQUE** (el diccionario dice UNIQUE pero contradice pedido.id_carrito UNIQUE: un usuario solo podría comprar una vez). El servicio garantiza un carrito activo (sin pedido) por usuario, que **se conserva al cerrar sesión**. **Confirmado por el usuario (2026-11-27)** y corregido en el diccionario (`referencias/Ev_Diccionario…docx`, campo carrito.id_usuario y RN-05). `sql/opcional_carrito_unico.sql` fue eliminado.
3. Factura sin tabla propia: se deriva del pedido (`FAC-` + 6 dígitos).
4. Datos de pago no se almacenan; solo se validan. Rechazo simulado si el número (tarjeta/celular) termina en `0000`: 402, no se crea pedido, carrito intacto. Métodos: **Tarjeta de crédito o débito** (número 13–19 dígitos, titular, vencimiento MM/AA no vencido, código 3–4) y **Nequi** (celular de 10 dígitos que empieza por 3). **PSE eliminado por el usuario (2026-11-27)**. Confirmado y documentado en el diccionario (RN-09).
5. Atributos derivados no se guardan: `subtotal`, `disponibilidad`, alertas, informes. `total_carrito` sí.
6. bcrypt para contraseña y para la respuesta personal (normalizada: trim + minúsculas). Contraseña ≥8 con mayúscula, minúscula, número y especial; respuesta ≥3 caracteres.
7. JWT con `proposito` (`acceso` 8 h / `recuperacion` 10 min). Verificación en cada petición de que el usuario siga Activo.
8. Inactivar en vez de borrar (RN-13). Categoría con productos activos no se inactiva; no se reactiva producto con categoría inactiva; admin no se desactiva a sí mismo; siempre ≥1 admin activo (marcadas "por validar con el cliente" en el diccionario).
9. Umbral de existencias bajas = 5 (`STOCK_BAJO_UMBRAL`). **Confirmado por el usuario (2026-11-27)**; agregado al diccionario como RN-14.
10. Imagen: campo multipart `imagen_producto`, solo JPG/PNG, máx 5 MB (`MAX_IMAGE_MB`), se guarda `uploads/productos/<ts>-<rnd>.ext`; al reemplazar se borra la anterior (nunca `ejemplo-*` ni `seed-*`, que comparten varios productos).
11. Rutas bajo `/api`; admin en `/api/admin/*`; cliente en `/api/carrito`, `/api/pedidos`.
12. Admin inicial creado por `seedAdmin` desde `.env` (`admin@bikestore.com` / `Admin123*`).
13. Mensajes y códigos HTTP: 400 validación, 401 sin sesión/credenciales, 402 pago rechazado, 403 permisos/cuenta inactiva, 404, 409 regla de negocio, 429 bloqueo.
De proceso (del usuario): hablar en español; no agregar campos a la plantilla oficial de casos de uso; incluir campos obligatorios en criterios de aceptación; mantener cardinalidad en ambos lados en el MER; el usuario corrige si se inventa algo.

## 8. Estado actual
- **Funciona:** todo lo de la tabla "Implementado". Probado desde copia limpia: BD creada con los comandos del README, `npm i`, `npm run dev`, `npm run test:api` → 101/0.
- **Entregado al usuario:** `backend.zip`.
- **Incidencia resuelta:** el cliente `mysql` cargaba acentos con doble codificación, rompiendo la coincidencia del nombre "Tarjeta de crédito o débito"; se corrigió con `SET NAMES utf8mb4` en los SQL y `--default-character-set=utf8mb4`. Además un método de pago sin reglas ahora se rechaza (400) en vez de saltarse la validación.
- **Entorno:** la sesión perdió una vez el proyecto por reinicio; se reconstruyó íntegro. El código vigente es el de `backend/` de este paquete.
- **Limitaciones conocidas:** el bloqueo de 15 min solo se probó automáticamente simulando el desbloqueo por SQL (`DESBLOQUEAR_SQL`); no hay pruebas unitarias; no hay paginación en listados; las imágenes viven en disco local; sin rate limiting ni helmet.
- **Pendientes del usuario:** ninguno de las decisiones 2, 4 y 9 (confirmadas el 2026-11-27).

## 9. Próximos pasos (en orden, sin rehacer lo hecho)
1. Levantar y verificar: crear BD, `.env`, `npm i`, `npm run dev`, `npm run test:api` (esperado 102/0).
2. Aclarar con el usuario la discrepancia del aviso inicial (¿Bike Store o proyecto de videos?).
3. Crear matriz de trazabilidad RF-01..31 → HU → endpoint → prueba, y detectar huecos reales (requiere los RF originales).
4. ~~Confirmar decisiones 2, 4 y 9~~: confirmadas el 2026-11-27.
5. Si lo piden: colección Ramcrack importable, pruebas unitarias de servicios, paginación.
6. ~~Cuadernos de Python~~: descartados por el usuario.
7. Frontend solo si el usuario lo solicita.

## 10. Instrucciones para Claude Code
- Responder en **español**, conciso. Entregar archivos completos y funcionales.
- Antes de tocar nada: leer este archivo, `docs/BACKEND.md`, `backend/README.md` y `sql/bikestore_completo.sql`.
- No cambiar el esquema ni las decisiones de la sección 7 sin preguntar. No agregar tablas, campos ni funcionalidades no acordadas ("no crees ni supongas nada"). Separar siempre **implementado** de **propuesto**.
- Cualquier cambio a la BD debe seguir coincidiendo con ER/MER/diccionario y **no crear ciclos cerrados**.
- Mantener bcrypt, la estructura de carpetas del laboratorio, las respuestas `{ok,message,...}` y los códigos HTTP actuales.
- Tras cualquier cambio de backend: ejecutar `npm run test:api` y actualizar `README.md`.
- No incluir `node_modules` ni `.env` en entregables; empaquetar como `backend.zip`.
- Al correr SQL por consola usar `--default-character-set=utf8mb4`.
- No mezclar con el proyecto de videos de terror: no está definido.
- Archivos de entrada del usuario viven en `/mnt/user-data/uploads` (pueden no existir en otra sesión).

---
## 11. Actualización 2026-11-27 – Frontend (Claude Code)
- **Implementado:** `frontend/` (HTML + JavaScript + Tailwind CDN 3.4.17 + Lucide 0.469.0), basado en el prototipo visual `bike_store_tienda_online.html` del equipo, conectado a la API real (sin datos simulados en el navegador). Vistas: inicio, catálogo, detalle, carrito lateral, registro/login/recuperación, pago simulado, mis pedidos, factura (JSON + PDF) y panel admin (tablero, informes con exportación, productos con imagen, categorías, usuarios).
- **Cambio en backend:** solo una línea en `src/app.js` (`express.static` de `../frontend`). Esquema, rutas y reglas sin cambios. `npm run test:api` → 101/0 tras el cambio (Node 24, MySQL 9.7).
- **Decisiones del frontend (aprobadas por el usuario):** no se muestran especificaciones/reseñas (no están en la BD); filtro por rango de precio en el navegador; carrito de visitante en `localStorage` que se pasa al servidor al iniciar sesión como Cliente; los campos de pago salen de `campos_requeridos` del backend (PSE se eliminó después por decisión del usuario); el admin no compra.
- **Pendiente:** matriz de trazabilidad RF→HU→endpoint. (Cuadernos de Python: descartados. Decisiones 2, 4 y 9: confirmadas.)
- **Diccionario alineado con la BD (2026-11-27, pedido del usuario):** `referencias/Ev_Diccionario…docx` ahora describe exactamente `sql/bikestore.sql`: MySQL 8 (antes decía PostgreSQL), tipos INT/AUTO_INCREMENT/DECIMAL/DATETIME, `password_usuario` (antes `contrasena_usuario`), tabla CARRITO con `total_carrito` almacenado (se retiraron `fecha_creacion` y `estado_carrito`, que no existen en la BD), RN-05/07/08 sin "estado Pagado" del carrito, métodos de pago Tarjeta y Nequi (RN-09), y reglas nuevas RN-14 (umbral 5), RN-15 (≥1 administrador activo) y RN-16 (categoría/producto inactivos). Verificado campo por campo contra el SQL con un script (solo difiere el orden de columnas de `pago_simulado`). La Fig. 1 del diccionario se corrigió (password_usuario, total_carrito, sin estado_carrito) y también `ER_BikeStore_pata_de_gallina.drawio`. **Pendiente:** el `ER_BikeStore_pata_de_gallina.png` y los MER (`MER_*.drawio/png`) siguen con los campos viejos; volver a exportar el PNG desde draw.io.

## 12. Actualización 2026-11-28 – Conexión frontend ↔ backend
- **Problema:** al abrir el frontend fuera del backend (Live Server :5500, otro puerto) `js/api.js` llamaba a `/api` del servidor equivocado → "Ocurrió un error inesperado".
- **Corrección:** `frontend/js/api.js` usa ruta relativa solo si la página se sirve en el puerto 3000; en cualquier otro caso apunta a `http://localhost:3000` (configurable con `window.BIKESTORE_API`). CORS ya estaba abierto. Backend sin cambios.
- **Estructura:** la carpeta `sql/` está en la raíz del proyecto (fuera de `backend/`); README actualizado. Los comandos `mysql ... < sql/bikestore.sql` se ejecutan desde la raíz.

## 13. Actualización 2026-11-28 – Datos masivos (pedido del usuario)
- `backend/scripts/descargar-imagenes.js` + `scripts/seed/imagenes.json`: 156 fotos de Unsplash (licencia libre) en `uploads/productos/seed-*.jpg` (~17 MB).
- `backend/scripts/generar-datos-masivos.js [--cargar]` → `sql/datos_masivos.sql`: 900 productos, 100 clientes (10 Inactivos), 100 carritos activos con 1–10 productos. Solo 1 administrador. Esquema sin cambios. Cargado y verificado (totales de carrito correctos, ninguna cantidad supera el stock).

## 14. Actualización 2026-11-28 – Ajustes de frontend (pedido del usuario)
- Tablero admin: "Productos más vendidos" como ranking compacto (top 5, enlace al informe) y "Alertas de inventario" con contadores Todas/Agotados/Existencias bajas (filtran), búsqueda y paginación de 6 → ya no alargan la página.
- Tablas de Productos y Usuarios del admin paginadas (20 por página). Catálogo por tandas de 24 con "Ver más productos".
- Tarjetas de producto con animación al pasar el mouse (elevación, borde/sombra naranja, zoom de imagen, brillo y barra superior); con teclado se resalta con `:focus-within`. Respeta `prefers-reduced-motion`.
- Responsive verificado sin desbordes horizontales a 375, 768 y 1280 px. Solo frontend; backend sin cambios.

## 15. Actualización 2026-11-29 – Verificación y seguridad
- `npm run test:api` → **102 correctas, 0 con falla**. Ajustes: la prueba lee `backend/.env` (antes usaba el admin por defecto) y el detalle de producto usa un producto activo del catálogo (el id 1 está Inactivo en la BD del usuario).
- `borrarImagen` ya no borra `seed-*` (compartidas por varios productos) y se espera el borrado antes de responder.
- Raíz con `.gitignore` (excluye .env, .api-request con tokens, CLAUDE.md, .claude, node_modules). Repositorio: github.com/melannyelizabethm6-star/BikeStore_Proyecto (main). JWT_SECRET local cambiado por uno aleatorio.

## 16. Actualización 2026-11-30 – Carga de datos sin errores
- Error reportado en otro PC: Workbench "Safe Updates" (Error 1175) bloqueaba los DELETE de limpieza de `datos_masivos.sql`. Ahora el script desactiva `SQL_SAFE_UPDATES` solo durante la ejecución y lo restaura.
- Recarga tolerante: `ON DUPLICATE KEY UPDATE` (no-op) en productos y clientes sembrados que no se pudieron borrar (en carritos ajenos o con pedidos).
- Nuevo `sql/bikestore_completo.sql` (generado): esquema + datos_prueba + datos_masivos en un archivo. Probado en BD temporal con safe updates activo: desde cero, recarga con datos cruzados y segunda recarga, sin errores.

## 17. Actualización 2026-12-01 – Diccionario (pedido del usuario)
- `referencias/Ev_Diccionario…docx`: correo de Gaby en lugar del marcador; nombre de la BD `bikestore` (antes `BD_bikestore`, igual que crea el SQL); filas de `pago_simulado` en el orden del SQL. Verificado por script: 9 tablas, nombres, orden, tipos, longitudes y nulos coinciden con `sql/bikestore.sql`.
- El diccionario ya no se versiona (está en .gitignore): se entrega solo en Taiga. ER y MER se dejan como están por decisión del usuario (no tocar). En Taiga el diccionario (PDF del 19-nov) está desactualizado; falta subir el corregido.
- **2026-12-02:** en `sql/` solo queda `bikestore_completo.sql` (se borraron `bikestore.sql`, `datos_prueba.sql` y `datos_masivos.sql` a pedido del usuario). También se retiró `backend/scripts/generar-datos-masivos.js`, que armaba el completo a partir de esos tres archivos. `backend/README.md` reescrito en lenguaje más sencillo.
