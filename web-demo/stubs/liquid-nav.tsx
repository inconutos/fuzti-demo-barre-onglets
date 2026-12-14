// liquid-nav.tsx : la goutte (.fz-liquid, cachée sur téléphone par barres-ios26.css) et la lentille de l'onglet actif,
// mêmes éléments et mêmes classes ; la lentille est posée (sans moteur d'animation) au centre mesuré de l'onglet.
type DropProps = {readonly reducedMotion: boolean; readonly theme: string; readonly width: number; readonly radius: number};
export function FuztyLiquidDrop(_: DropProps) {
  return <span className="fz-liquid" aria-hidden="true"><span className="fz-liquid-carrier"><span className="fz-liquid-halo" /><span className="fz-liquid-glint" /></span></span>;
}
type LensProps = {readonly activeTab: number; readonly navigationProgress: number | null; readonly reducedMotion: boolean; readonly centers: readonly number[]; readonly iconY: number; readonly width: number; readonly tabs: () => HTMLElement[]};
export function FuztyNavLens({activeTab, centers, iconY}: LensProps) {
  const x = centers[activeTab];
  return <span className="fz-lens-track" aria-hidden="true" style={{top: Math.round(iconY) + 'px'}} data-on={activeTab >= 0 && x !== undefined ? '' : undefined}>
    <span className="fz-lens" style={x !== undefined ? {transform: `translateX(${x}px)`} : undefined} />
  </span>;
}
