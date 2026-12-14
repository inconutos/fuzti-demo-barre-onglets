// persist.ts : localStorage sans lever d'exception.
export function tryGetItem(key: string): string | null { try { return window.localStorage.getItem(key); } catch { return null; } }
export function trySetItem(key: string, value: string): void { try { window.localStorage.setItem(key, value); } catch { /* privé */ } }
