// personal/messages/client.ts : les fils de la messagerie. La démo iOS montre 3 messages non lus : même chiffre ici.
export type Http = (url: string, init?: RequestInit) => Promise<Response>;
export type Fil = {readonly id: string; readonly nonLus: number};
export async function chargerFils(_http: Http): Promise<{ok: true; valeur: readonly Fil[]}> {
  return {ok: true, valeur: [{id: 'demo', nonLus: 3}]};
}
