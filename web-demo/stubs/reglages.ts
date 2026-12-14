// reglages.ts : les Réglages par défaut du site (tous les modèles permis, mode léger auto).
export const IA_MODELS = ['fuzty-auto', 'chatgpt', 'claude', 'grok', 'gemini', 'deepseek'] as const;
export type IaModel = (typeof IA_MODELS)[number];
export const IA_MODEL_LABEL: Readonly<Record<IaModel, string>> = {
  'fuzty-auto': 'Fuzti Auto', chatgpt: 'GPT', claude: 'Claude', grok: 'Grok', gemini: 'Gemini', deepseek: 'DeepSeek',
};
export type Reglages = {readonly modeles: readonly IaModel[]; readonly modeLeger: 'auto' | 'toujours' | 'jamais'};
export const SERVER_REGLAGES: Reglages = {modeles: [...IA_MODELS], modeLeger: 'auto'};
export const readReglages = (): Reglages => SERVER_REGLAGES;
export const subscribeReglages = (_: () => void) => () => undefined;
