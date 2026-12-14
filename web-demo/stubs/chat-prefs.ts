// chat-prefs.ts : les réglages du chat gardés sur l'appareil (modèle et réflexion), mêmes valeurs que le site.
import {tryGetItem, trySetItem} from './persist.js';
import type {IaModel} from './reglages.js';
export type Effort = 'rapide' | 'normal' | 'poussee';
export const EFFORTS: readonly {readonly id: Effort; readonly label: string; readonly hint: string}[] = [
  {id: 'rapide', label: 'Rapide', hint: 'Une réponse courte, tout de suite.'},
  {id: 'normal', label: 'Équilibré', hint: 'Par défaut.'},
  {id: 'poussee', label: 'Approfondi', hint: 'Fuzti prend le temps de bien réfléchir.'},
];
export type ChatPrefs = {readonly model: IaModel; readonly effort: Effort};
const KEY = 'fz-chat-prefs';
export const DEFAULT_PREFS: ChatPrefs = {model: 'fuzty-auto', effort: 'normal'};
export function readPrefs(): ChatPrefs {
  try { return {...DEFAULT_PREFS, ...(JSON.parse(tryGetItem(KEY) ?? '{}') as Partial<ChatPrefs>)}; } catch { return DEFAULT_PREFS; }
}
export function writePrefs(p: ChatPrefs): void { trySetItem(KEY, JSON.stringify(p)); }
