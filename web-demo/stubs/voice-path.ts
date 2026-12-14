// voice-path.ts : les textes français du micro ; aucune dictée ni note vocale dans la démo.
export function voiceCopy(_lang: string) {
  return {
    dictate: 'Dicter', note: 'Note vocale', stop: 'Arrêter',
    mic: 'Micro : appui court pour dicter, appui long pour une note vocale',
    dictating: 'Dictée en cours…', noting: 'Note vocale en cours…', dictateSend: 'Arrêter la dictée et envoyer',
    dictationMissing: 'Dictée indisponible dans ce navigateur. Aucun texte n’a été inventé.',
    micMissing: 'Micro indisponible. Aucune note vocale n’a été enregistrée.',
    micDenied: 'Micro refusé. Autorisez le micro pour Fuzti dans les réglages du téléphone, puis réessayez.',
  };
}
export function startDictation(_lang: string, _heard: (t: string) => void, missing: () => void, _end: () => void): (() => void) | null { missing(); return null; }
export function noteMimeType(mime: string, _ok: (c: string) => boolean): string { return mime; }
