// liquid-lens.ts : durée du glissé de la lentille (sans effet sur une capture fixe).
export const lensTravelMs = (distance: number): number => Math.round(260 + Math.min(1, distance / 300) * 160);
