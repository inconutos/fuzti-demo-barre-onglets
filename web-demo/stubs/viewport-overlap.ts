// viewport-overlap.ts : la part de la fenêtre cachée par le clavier (visualViewport).
export const keyboardOverlap = (inner: number, visible: number, offsetTop: number): number => Math.max(0, Math.round(inner - visible - offsetTop));
