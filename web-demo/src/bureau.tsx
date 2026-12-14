// Le Bureau de la démo site (?bureau), à l'identique de la page native iOS (BarreOnglets/Bureau.swift) et d'Android
// (demo/BureauDemo.kt) : mêmes ordre, libellés, tailles, rayons et couleurs. Pas une copie du site (verbatim/ reste
// conforme) : une page claire (data-fz-clair) dont les contenus et la logique viennent du Bureau de fuzti.com
// (bureau-final.tsx, bureau-data.ts) — données fictives de démonstration.
// - grand titre « Bureau » ; une fois défilé, petit titre centré sur une barre floutée (barre de navigation iOS) ;
// - section 1 : l'illustration de Fuzty à son bureau (/bureau-fuzty.jpg, rien posé dessus), puis « Transactions »
//   (accent #0058B8, point rouge quand une action attend, chevron) ;
// - section 2 : les étagères (Mes biens … Coffre-fort), compteur gris à droite, chevron ;
// - section 3 : « Mes conversations » + le tri « Récentes » (un <select> natif : le sélecteur du système), lignes
//   vignette 44 px (rayon 10 = rayon de section 26 − marge 16), titre, « Ouvert le … · Nature ».
// La liste passe sous la barre d'onglets ; sa marge du bas laisse la dernière ligne entièrement visible au-dessus.
import {useState, type ReactNode} from 'react';

/** Les glyphes des SF Symbols de la page iOS, en traits 24 × 24 (mêmes tracés que BureauDemo.kt). */
const ICONES = {
  transactions: ['M4 8h15', 'M15 4l4 4-4 4', 'M20 16H5', 'M9 12l-4 4 4 4'],
  house: ['M3 10.5 12 3l9 7.5', 'M5 9.5V20h14V9.5', 'M10 20v-5h4v5'],
  doc: ['M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z', 'M14 3v5h5'],
  cube: ['M12 3 20 7.5v9L12 21l-8-4.5v-9z', 'M4 7.5 12 12l8-4.5', 'M12 12v9'],
  star: ['M12 3.5l2.6 5.3 5.9.9-4.3 4.1 1 5.8L12 16.9 6.8 19.6l1-5.8L3.5 9.7l5.9-.9z'],
  checklist: ['M10 6h10', 'M10 12h10', 'M10 18h10', 'M3.5 6l1.5 1.5L7.5 5', 'M3.5 12l1.5 1.5L7.5 11', 'M3.5 18l1.5 1.5L7.5 17'],
  archive: ['M3 4h18v4H3z', 'M5 8v11a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1V8', 'M10 12h4'],
  lock: ['M7 11h10a1 1 0 0 1 1 1v8a1 1 0 0 1-1 1H7a1 1 0 0 1-1-1v-8a1 1 0 0 1 1-1z', 'M8 11V7a4 4 0 0 1 8 0v4'],
  chevron: ['M9 5l7 7-7 7'],
  hautBas: ['M8 9l4-4 4 4', 'M8 15l4 4 4-4'],
  bulle: ['M4 5h16v11H9l-5 4z'],
  epingle: ['M12 17v5', 'M8 3h8l-1 6 3 3v2H6v-2l3-3z'],
} as const;
type Icone = keyof typeof ICONES;

function Ic({nom, className, epaisseur = 1.7}: {readonly nom: Icone; readonly className: string; readonly epaisseur?: number}) {
  return <svg className={className} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={epaisseur} strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
    {ICONES[nom].map((d) => <path key={d} d={d} />)}
  </svg>;
}

/** MENU du site (même ordre) et ses compteurs (shelfSubs). */
const ETAGERES: readonly {readonly id: string; readonly titre: string; readonly icone: Icone; readonly compteur: string}[] = [
  {id: 'biens', titre: 'Mes biens', icone: 'house', compteur: ''},
  {id: 'fichiers', titre: 'Fichiers', icone: 'doc', compteur: '10 fichiers'},
  {id: 'creations', titre: 'Créations de Fuzti', icone: 'cube', compteur: '9 créations'},
  {id: 'favoris', titre: 'Favoris', icone: 'star', compteur: '5 favoris'},
  {id: 'taches', titre: 'Tâches planifiées', icone: 'checklist', compteur: '4 tâches'},
  {id: 'archives', titre: 'Archives', icone: 'archive', compteur: 'Archivées auto · 1'},
  {id: 'coffre', titre: 'Coffre-fort', icone: 'lock', compteur: 'Face ID · 6'},
];

/** Les options réelles du tri « Récentes ▾ » (filterOptions du site). */
type Tri = 'recentes' | 'epinglees' | 'a-toi' | 'maison' | 'argent' | 'voyage' | 'voiture' | 'papiers' | 'divers';
const TRIS: readonly {readonly id: Tri; readonly libelle: string}[] = [
  {id: 'recentes', libelle: 'Récentes'}, {id: 'epinglees', libelle: 'Épinglées'}, {id: 'a-toi', libelle: 'À toi de répondre'},
  {id: 'maison', libelle: 'Maison'}, {id: 'argent', libelle: 'Argent'}, {id: 'voyage', libelle: 'Voyage'},
  {id: 'voiture', libelle: 'Voiture'}, {id: 'papiers', libelle: 'Papiers'}, {id: 'divers', libelle: 'Divers'},
];

type Conversation = {readonly id: string; readonly titre: string; readonly ouvert: string; readonly nature: string; readonly vignette?: string; readonly epinglee?: boolean; readonly aToi?: boolean; readonly categorie: Tri};
/** DRAWERS du site (sans ceux archivés automatiquement), dans l'ordre « Récentes » : épinglés, puis les plus récents. */
const CONVERSATIONS: readonly Conversation[] = [
  {id: 'maison', titre: 'Comment acheter une maison sans risque ?', ouvert: 'Ouvert le 20 oct.', nature: 'Transaction', vignette: 'villa', epinglee: true, aToi: true, categorie: 'maison'},
  {id: 'papiers', titre: 'Quels papiers pour renouveler mon passeport ?', ouvert: 'Ouvert le 12 oct.', nature: 'Papiers', vignette: 'notaire', epinglee: true, categorie: 'papiers'},
  {id: 'paiement', titre: 'Comment payer un fournisseur à l’étranger ?', ouvert: 'Ouvert le 19 oct.', nature: 'Transaction', vignette: 'change', categorie: 'argent'},
  {id: 'assurance', titre: 'Quelle assurance choisir ?', ouvert: 'Ouvert le 19 oct.', nature: 'Transaction', aToi: true, categorie: 'papiers'},
  {id: 'annonce', titre: 'Aide-moi à écrire une annonce', ouvert: 'Ouvert le 18 oct.', nature: 'Transaction', vignette: 'prado', categorie: 'voiture'},
  {id: 'voiture', titre: 'Quelle voiture fiable pour moins de 4 millions ?', ouvert: 'Ouvert le 18 oct.', nature: 'Transaction', vignette: '3008', categorie: 'voiture'},
  {id: 'restaurant', titre: 'Quel matériel pour ouvrir un petit restaurant ?', ouvert: 'Ouvert le 16 oct.', nature: 'Transaction', categorie: 'divers'},
  {id: 'voyage', titre: 'Idées pour un week-end à petit prix', ouvert: 'Ouvert le 14 oct.', nature: 'Voyage', vignette: 'billet', aToi: true, categorie: 'voyage'},
];

const conversations = (tri: Tri) =>
  tri === 'recentes' ? CONVERSATIONS
    : tri === 'epinglees' ? CONVERSATIONS.filter((c) => c.epinglee)
      : tri === 'a-toi' ? CONVERSATIONS.filter((c) => c.aToi)
        : CONVERSATIONS.filter((c) => c.categorie === tri);

/** Une ligne de section : bouton pleine largeur (cible ≥ 44 px), chevron système à droite. */
function Ligne({classe, label, testId, children}: {readonly classe?: string; readonly label?: string; readonly testId?: string; readonly children: ReactNode}) {
  return <button type="button" className={'bzn-ligne' + (classe ? ' ' + classe : '')} aria-label={label} data-testid={testId}>
    {children}
    <Ic nom="chevron" className="bzn-chevron" epaisseur={2.6} />
  </button>;
}

export function BureauPage() {
  const [tri, setTri] = useState<Tri>('recentes');
  const [defile, setDefile] = useState(false);
  const lignes = conversations(tri);
  return <div className="bzn" data-testid="bureau" onScroll={(e) => setDefile(e.currentTarget.scrollTop > 60)}>
    <div className={'bzn-barre' + (defile ? ' is-on' : '')} aria-hidden={!defile}><span>Bureau</span></div>
    <h1 className="bzn-titre">Bureau</h1>

    <section className="bzn-section" aria-label="Transactions">
      <img className="bzn-bandeau" src="/bureau-fuzty.jpg" alt="Fuzti à son bureau" width={720} height={450} data-testid="bureau-illustration" />
      <Ligne classe="bzn-tx" label="Transactions — une action t’attend" testId="bureau-transactions">
        <Ic nom="transactions" className="bzn-ic" epaisseur={2} />
        <span className="bzn-t bzn-t-fort">Transactions</span>
        <i className="bzn-point" aria-hidden="true" />
      </Ligne>
    </section>

    <nav className="bzn-section" aria-label="Menu du Bureau">
      {ETAGERES.map((e) => <Ligne key={e.id} testId={'bureau-' + e.id}>
        <Ic nom={e.icone} className="bzn-ic" />
        <span className="bzn-t">{e.titre}</span>
        {e.compteur ? <span className="bzn-compteur">{e.compteur}</span> : null}
      </Ligne>)}
    </nav>

    <header className="bzn-entete">
      <h2>Mes conversations</h2>
      <label className="bzn-tri">
        <select value={tri} onChange={(e) => setTri(e.target.value as Tri)} aria-label="Afficher" data-testid="bureau-tri">
          {TRIS.map((t) => <option key={t.id} value={t.id}>{t.libelle}</option>)}
        </select>
        <span aria-hidden="true">{TRIS.find((t) => t.id === tri)?.libelle}</span>
        <Ic nom="hautBas" className="bzn-tri-ic" epaisseur={2.2} />
      </label>
    </header>
    <section className="bzn-section bzn-conversations" aria-label="Mes conversations" data-testid="bureau-conversations">
      {lignes.length === 0 ? <p className="bzn-vide">Aucune conversation ici pour l’instant.</p> : null}
      {lignes.map((c) => <Ligne key={c.id} classe="bzn-conv" testId={'conversation-' + c.id}>
        {c.vignette
          ? <img className="bzn-vignette" src={'/bureau-vignette-' + c.vignette + '.jpg'} alt="" width={44} height={44} />
          : <span className="bzn-vignette is-vide" aria-hidden="true"><Ic nom="bulle" className="bzn-bulle" /></span>}
        <span className="bzn-textes">
          <span className="bzn-t">{c.epinglee ? <Ic nom="epingle" className="bzn-epingle" epaisseur={2} /> : null}{c.epinglee ? <span className="bzn-cache">Épinglée, </span> : null}{c.titre}</span>
          <small>{c.ouvert} · {c.nature}</small>
        </span>
      </Ligne>)}
    </section>
  </div>;
}
