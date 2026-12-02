/* ===== Bike Store – Términos y condiciones y Política de tratamiento de datos (Colombia) =====
   Se muestran en una ventana propia (encima de cualquier otra) para no borrar el formulario
   de registro o de pago que el usuario tenga abierto. */
const LEGAL_FECHA = '2 de diciembre de 2026';
const LEGAL_CONTACTO = 'contacto@bikestore.com';

const sec = (t, c) => `<h3 class="font-bold text-sm text-white mt-5 mb-2">${t}</h3>${c}`;
const par = (t) => `<p class="mb-2">${t}</p>`;
const lista = (items) => `<ul class="list-disc pl-5 space-y-1 mb-2">${items.map((i) => `<li>${i}</li>`).join('')}</ul>`;

const LEGAL = {
  terminos: {
    titulo: 'Términos y condiciones de uso y compra',
    html: () =>
      par(`Última actualización: ${LEGAL_FECHA}. Al crear una cuenta o hacer una compra en Bike Store usted acepta estos términos. Si no está de acuerdo, por favor no use la tienda.`) +
      sec('1. Quiénes somos', par('Bike Store es una tienda en línea de bicicletas, cascos, accesorios y repuestos desarrollada como proyecto formativo del programa Análisis y Desarrollo de Software (ADSO) del SENA. No es una empresa constituida y <b>no realiza ventas reales</b>: los pagos son simulados y no se cobra dinero.') +
        par(`Canal de atención: ${LEGAL_CONTACTO}, teléfono +57 300 000 0000, Av. Principal #123. Horario: lunes a sábado de 8:00 a.m. a 6:00 p.m.`)) +
      sec('2. Normas que aplican', par('Estos términos se rigen por las leyes de Colombia, en especial:') + lista([
        '<b>Ley 1480 de 2011</b> (Estatuto del Consumidor), que regula la información de los productos, la garantía, las ventas a distancia y el comercio electrónico.',
        '<b>Ley 527 de 1999</b>, que reconoce la validez de los mensajes de datos y de los contratos hechos por internet.',
        '<b>Ley 1581 de 2012</b> y <b>Decreto 1377 de 2013</b> (hoy en el Decreto 1074 de 2015), sobre protección de datos personales (habeas data).'])) +
      sec('3. Cuenta de usuario', lista([
        'Para comprar debe registrarse con datos verdaderos: nombre, correo electrónico, contraseña y una pregunta personal para recuperar la cuenta.',
        'La tienda está dirigida a <b>mayores de 18 años</b>. Si es menor de edad, debe usarla con la autorización y el acompañamiento de su padre, madre o representante legal.',
        'Usted es responsable de cuidar su contraseña. La sesión se cierra sola después de 8 horas.',
        'El administrador puede inactivar una cuenta si se usa de forma indebida. Una cuenta inactiva no puede iniciar sesión.'])) +
      sec('4. Productos y precios', lista([
        'Los precios están en pesos colombianos (COP) e incluyen IVA. El precio que se cobra es el que aparece en el carrito al momento de pagar.',
        'Las fotos son de referencia. Las características de cada producto están en su descripción.',
        'La disponibilidad depende de las existencias. Un producto agotado no se puede agregar al carrito.'])) +
      sec('5. Proceso de compra', lista([
        'Agregue los productos al carrito, revise el resumen, escriba la dirección de envío y escoja el método de pago (tarjeta de crédito o débito, o Nequi).',
        'Cuando el pago se aprueba, se crea el pedido con un número único y puede ver y descargar la factura en "Mis pedidos".',
        'Si el pago es rechazado no se crea el pedido y los productos siguen en el carrito.',
        '<b>Los datos de la tarjeta o de Nequi no se guardan</b>: solo se revisan para hacer el pago simulado.'])) +
      sec('6. Derecho de retracto (artículo 47, Ley 1480 de 2011)', par('En las compras a distancia, como las de internet, usted puede arrepentirse de la compra dentro de los <b>cinco (5) días hábiles</b> siguientes a la entrega del producto. Debe devolverlo en el mismo estado en que lo recibió, y los costos de transporte de la devolución corren por su cuenta. El dinero se devuelve en un plazo máximo de 30 días calendario.') +
        par('No aplica para productos hechos a la medida del cliente ni para bienes de uso personal que por higiene no se pueden devolver, según las excepciones de la misma ley.')) +
      sec('7. Reversión del pago (artículo 51, Ley 1480 de 2011)', par('Si pagó con un medio electrónico y fue víctima de fraude, la operación no fue autorizada, el producto no llegó o no corresponde a lo que pidió o está defectuoso, puede pedir la reversión del pago dentro de los <b>cinco (5) días hábiles</b> siguientes a que se enteró del problema. Debe avisar a Bike Store y a la entidad que emitió el medio de pago.')) +
      sec('8. Garantía', par('Todos los productos tienen la garantía legal que exige la Ley 1480 de 2011: deben servir para lo que se venden y estar en buen estado. Si un producto sale defectuoso, escríbanos al canal de atención. Se puede reparar, cambiar por otro igual o devolver el dinero, según el caso. La garantía no cubre daños por mal uso, accidentes o instalación incorrecta.')) +
      sec('9. Peticiones, quejas y reclamos (PQR)', par(`Puede enviar sus PQR a ${LEGAL_CONTACTO}. Respondemos en un máximo de 15 días hábiles. Si no queda conforme, puede acudir a la <b>Superintendencia de Industria y Comercio (SIC)</b>, que es la autoridad de protección al consumidor en Colombia.`)) +
      sec('10. Uso correcto de la tienda', lista([
        'No se permite usar la tienda para fraudes, suplantar a otras personas ni intentar entrar a cuentas o funciones que no le corresponden.',
        'Los textos, el logo y el diseño de Bike Store son parte del proyecto académico. Las marcas de los productos pertenecen a sus dueños.'])) +
      sec('11. Cambios a estos términos', par('Podemos actualizar estos términos. La fecha de la última versión aparece al inicio. Los cambios no afectan las compras que ya se hicieron.')),
  },
  privacidad: {
    titulo: 'Política de tratamiento de datos personales',
    html: () =>
      par(`Última actualización: ${LEGAL_FECHA}. Esta política cumple con la <b>Ley 1581 de 2012</b> (Régimen General de Protección de Datos Personales), el <b>Decreto 1377 de 2013</b> (compilado en el Decreto 1074 de 2015) y el artículo 15 de la Constitución Política de Colombia, que reconoce el derecho de <b>habeas data</b>: conocer, actualizar y rectificar la información que se tenga de usted.`) +
      sec('1. Responsable del tratamiento', par(`Bike Store, proyecto formativo ADSO del SENA. Correo: ${LEGAL_CONTACTO}. Teléfono: +57 300 000 0000. Dirección: Av. Principal #123.`)) +
      sec('2. Qué datos recogemos', lista([
        '<b>Al registrarse:</b> nombre, correo electrónico, contraseña, pregunta personal y su respuesta. La contraseña y la respuesta se guardan cifradas (bcrypt): nadie, ni siquiera el administrador, puede leerlas.',
        '<b>Al comprar:</b> la dirección de envío, los productos del carrito y el historial de pedidos y facturas.',
        '<b>Datos de pago:</b> el número de tarjeta, el titular, el vencimiento, el código de seguridad y el celular de Nequi <b>no se guardan</b>. Solo se revisan en el momento del pago.',
        '<b>En su navegador</b> (localStorage) se guarda la sesión, el tema claro u oscuro y el carrito del visitante. No usamos cookies de publicidad ni de rastreo.',
        'No pedimos datos sensibles, como salud, origen racial, orientación sexual, creencias o datos biométricos.'])) +
      sec('3. Para qué usamos sus datos', lista([
        'Crear y manejar su cuenta, iniciar sesión y ayudarle a recuperar la contraseña.',
        'Guardar su carrito, procesar sus pedidos, hacer el envío y generar la factura.',
        'Atender sus peticiones, quejas y reclamos.',
        'Hacer informes internos de ventas sin mostrar datos personales.',
        'Cumplir obligaciones legales.']) + par('No vendemos, alquilamos ni compartimos sus datos con terceros para publicidad.')) +
      sec('4. Autorización', par('Al marcar la casilla de aceptación en el registro, usted autoriza de forma previa, expresa e informada el tratamiento de sus datos para las finalidades de esta política (artículo 9 de la Ley 1581 de 2012). Sin esta autorización no se puede crear la cuenta, porque los datos son necesarios para comprar.') +
        par('Si es menor de edad, la autorización la debe dar su padre, madre o representante legal, respetando sus derechos según el artículo 7 de la Ley 1581 de 2012.')) +
      sec('5. Sus derechos como titular (artículo 8, Ley 1581 de 2012)', lista([
        'Conocer, actualizar y rectificar sus datos.',
        'Pedir prueba de la autorización que nos dio.',
        'Saber para qué se han usado sus datos.',
        'Presentar quejas ante la <b>Superintendencia de Industria y Comercio (SIC)</b>.',
        'Revocar la autorización o pedir que se borren sus datos, siempre que no exista una obligación legal o contractual de conservarlos (por ejemplo, las facturas de compras ya hechas).',
        'Consultar gratis sus datos personales.'])) +
      sec('6. Cómo ejercer sus derechos', par(`Escriba a ${LEGAL_CONTACTO} con su nombre, el correo de su cuenta y lo que necesita. Los tiempos de respuesta son los del artículo 14 y 15 de la Ley 1581 de 2012:`) + lista([
        '<b>Consultas:</b> máximo 10 días hábiles, que se pueden ampliar 5 días hábiles más avisándole el motivo.',
        '<b>Reclamos</b> (corregir, actualizar, borrar o revocar): máximo 15 días hábiles, que se pueden ampliar 8 días hábiles más avisándole el motivo.']) +
        par('Antes de ir a la SIC debe haber presentado primero la consulta o el reclamo ante Bike Store.')) +
      sec('7. Seguridad', lista([
        'Las contraseñas y las respuestas personales se guardan cifradas.',
        'Las sesiones usan un token que vence a las 8 horas.',
        'Solo el administrador puede ver la lista de usuarios, y no puede ver contraseñas ni respuestas.',
        'Las cuentas y productos no se borran sino que se inactivan, para no perder el historial de pedidos.'])) +
      sec('8. Tiempo que guardamos los datos', par('Guardamos sus datos mientras tenga una cuenta activa y durante el tiempo que exija la ley para soportar las compras y facturas. Si pide que borremos sus datos, la cuenta se inactiva y solo se conserva lo que la ley obliga a guardar.')) +
      sec('9. Cambios a esta política', par('Si cambiamos esta política, publicaremos la nueva versión en la tienda con su fecha. Si el cambio es sobre las finalidades, le pediremos de nuevo la autorización.')),
  },
};

function openLegal(tipo) {
  const d = LEGAL[tipo];
  if (!d) return;
  closeLegal();
  const w = document.createElement('div');
  w.id = 'legal-root';
  w.className = 'fixed inset-0 z-[80] bg-black/70 backdrop-blur-md flex items-center justify-center p-4';
  w.setAttribute('role', 'dialog'); w.setAttribute('aria-modal', 'true'); w.setAttribute('aria-labelledby', 'legal-title');
  w.innerHTML = `<div class="bg-gray-900 border border-gray-800 rounded-3xl w-full max-w-3xl max-h-[90vh] flex flex-col shadow-2xl">
    <div class="flex items-start justify-between gap-4 p-6 pb-3 border-b border-gray-800">
      <h2 id="legal-title" class="text-lg md:text-xl font-black text-white">${d.titulo}</h2>
      <button type="button" onclick="closeLegal()" aria-label="Cerrar" class="shrink-0 w-10 h-10 text-gray-300 hover:text-white bg-gray-800 rounded-full">✕</button>
    </div>
    <div class="legal-text p-6 pt-3 overflow-y-auto custom-scrollbar text-xs md:text-sm text-gray-300 leading-relaxed">${d.html()}</div>
    <div class="p-4 border-t border-gray-800 flex flex-wrap gap-2 justify-between items-center">
      <button type="button" onclick="openLegal('${tipo === 'terminos' ? 'privacidad' : 'terminos'}')" class="text-xs text-brand-teal underline">${tipo === 'terminos' ? 'Ver la Política de tratamiento de datos' : 'Ver los Términos y condiciones'}</button>
      <button type="button" onclick="closeLegal()" class="px-5 py-2 bg-brand-orange hover:bg-brand-orangeHover rounded-xl font-bold text-sm">Entendido</button>
    </div></div>`;
  w.addEventListener('click', (e) => { if (e.target === w) closeLegal(); });
  document.body.appendChild(w);
  w.querySelector('button').focus();
}

function closeLegal() {
  const w = document.getElementById('legal-root');
  if (w) w.remove();
}

// Escape cierra solo esta ventana y no la que esté debajo (registro o pago)
window.addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && document.getElementById('legal-root')) { e.stopImmediatePropagation(); closeLegal(); }
}, true);
