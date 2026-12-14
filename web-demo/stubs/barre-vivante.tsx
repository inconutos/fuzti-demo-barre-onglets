// barre-vivante.tsx : le cristal dessiné de la barre (svg.ec-ask-crystal), caché sur téléphone par barres-ios26.css.
export function BarreVerre({forme = 'goutte'}: {readonly voice: boolean; readonly forme?: 'goutte' | 'dalle'}) {
  return <svg className="ec-ask-crystal fz-barre-verre" data-testid="barre-verre" data-forme={forme === 'dalle' ? 'dalle' : undefined} aria-hidden="true" focusable="false" />;
}
