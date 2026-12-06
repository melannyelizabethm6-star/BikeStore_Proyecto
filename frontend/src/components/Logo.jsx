/* ===== Emblema redondo de Bike Store (el mismo SVG de siempre) ===== */
export function Emblema() {
  return (
    <svg viewBox="0 0 120 120" className="w-full h-full" xmlns="http://www.w3.org/2000/svg" role="img" aria-hidden="true">
      <defs>
        {/* Fondo circular profundo */}
        <radialGradient id="bsBadgeBg" cx="35%" cy="25%" r="80%">
          <stop offset="0%" stopColor="#1A2833" /><stop offset="60%" stopColor="#0E1A24" /><stop offset="100%" stopColor="#081018" />
        </radialGradient>
        {/* Gradiente verde de la marca */}
        <linearGradient id="bsOrangeGrad" x1="0%" y1="100%" x2="100%" y2="0%"><stop offset="0%" stopColor="#7AB32E" /><stop offset="100%" stopColor="#A3D65C" /></linearGradient>
        {/* Gradiente blanco */}
        <linearGradient id="bsTealGrad" x1="0%" y1="0%" x2="100%" y2="100%"><stop offset="0%" stopColor="#FFFFFF" /><stop offset="100%" stopColor="#D9EFC0" /></linearGradient>
      </defs>
      <circle cx="60" cy="60" r="59" fill="url(#bsBadgeBg)" />
      <circle cx="60" cy="60" r="53" fill="none" stroke="url(#bsTealGrad)" strokeWidth="1.5" strokeOpacity="0.45" strokeDasharray="6 4" />
      <circle cx="60" cy="62" r="34" fill="#7AB32E" fillOpacity="0.08" />
      {/* Rueda trasera con las rueditas del carrito */}
      <circle cx="38" cy="76" r="14.5" fill="none" stroke="url(#bsTealGrad)" strokeWidth="4.5" />
      <circle cx="38" cy="76" r="3" fill="#FFFFFF" />
      <circle cx="33" cy="85" r="2.2" fill="#8CC63F" />
      <circle cx="43" cy="85" r="2.2" fill="#8CC63F" />
      {/* Rueda delantera */}
      <circle cx="83" cy="76" r="14.5" fill="none" stroke="url(#bsTealGrad)" strokeWidth="4.5" />
      <circle cx="83" cy="76" r="3" fill="#FFFFFF" />
      {/* Canasta / carrito de compras */}
      <path d="M19 52 H26 L31 69 H47 L51 56 H28" fill="none" stroke="url(#bsOrangeGrad)" strokeWidth="4.2" strokeLinecap="round" strokeLinejoin="round" />
      <line x1="30" y1="62.5" x2="48.5" y2="62.5" stroke="url(#bsOrangeGrad)" strokeWidth="2.5" strokeLinecap="round" />
      {/* Cuadro, tija y sillín */}
      <path d="M38 76 L51 54 H71 L58 76 Z" fill="none" stroke="#FFFFFF" strokeWidth="4.4" strokeLinejoin="round" strokeLinecap="round" />
      <line x1="51" y1="54" x2="48" y2="45" stroke="#FFFFFF" strokeWidth="4" strokeLinecap="round" />
      <path d="M42 45 H54" stroke="url(#bsTealGrad)" strokeWidth="4.5" strokeLinecap="round" />
      {/* Horquilla y manillar */}
      <path d="M71 54 L83 76" stroke="#FFFFFF" strokeWidth="4.4" strokeLinecap="round" />
      <path d="M68 45 H76 C80 45 81 51 76 52" fill="none" stroke="url(#bsOrangeGrad)" strokeWidth="4" strokeLinecap="round" />
      {/* Flecha de velocidad / crecimiento */}
      <path d="M63 73 L93 38" stroke="url(#bsOrangeGrad)" strokeWidth="4.8" strokeLinecap="round" />
      <path d="M82 37 H94 V49" fill="none" stroke="url(#bsOrangeGrad)" strokeWidth="4.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}

// Versión simple para el pie de página
export function EmblemaPie() {
  return (
    <svg viewBox="0 0 120 120" className="w-full h-full" xmlns="http://www.w3.org/2000/svg" aria-hidden="true">
      <circle cx="60" cy="60" r="59" fill="#0E1A24" />
      <circle cx="60" cy="60" r="53" fill="none" stroke="#FFFFFF" strokeWidth="1.5" strokeOpacity="0.45" strokeDasharray="6 4" />
      <circle cx="38" cy="76" r="14.5" fill="none" stroke="#FFFFFF" strokeWidth="4.5" />
      <circle cx="83" cy="76" r="14.5" fill="none" stroke="#FFFFFF" strokeWidth="4.5" />
      <path d="M19 52 H26 L31 69 H47 L51 56 H28" fill="none" stroke="#7AB32E" strokeWidth="4.2" strokeLinecap="round" strokeLinejoin="round" />
      <path d="M38 76 L51 54 H71 L58 76 Z" fill="none" stroke="#FFFFFF" strokeWidth="4.4" strokeLinejoin="round" />
      <path d="M71 54 L83 76" stroke="#FFFFFF" strokeWidth="4.4" strokeLinecap="round" />
      <path d="M63 73 L93 38 M82 37 H94 V49" fill="none" stroke="#7AB32E" strokeWidth="4.8" strokeLinecap="round" strokeLinejoin="round" />
    </svg>
  );
}
