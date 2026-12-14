// La page de démo du site : les vrais composants recopiés à l'identique (verbatim/) — FzNavBar (nav-bar.tsx),
// VoiceComposer en barre (voice-composer.tsx, qui rend ModelPill, ModelMenu, RondEnvoi et FileAttente de
// barre-fuzty.tsx) — stylés par les vraies feuilles (theme-tokens.css, barres-ios26.css, chargée en dernier).
// Autour, seulement l'échafaudage de la démo (src/base.css) : le décor terrasse.png, la pile du bas posée 8 px
// au-dessus de la barre d'onglets ou du clavier, la carte de réponse simulée (comme la démo iOS) et un clavier dessiné
// (WebKit sans écran tactile réel n'a pas de clavier) tant que le champ a le focus.
import {useEffect, useRef, useState, type FocusEvent} from 'react';
import {createRoot} from 'react-dom/client';
import './base.css';
import '../verbatim/demo/theme-tokens.css';
import './bureau.css';
import '../verbatim/demo/barres-ios26.css';
import {FzNavBar} from '../verbatim/demo/nav-bar.js';
import {VoiceComposer} from '../verbatim/demo/voice-composer.js';
import type {MessageEnFile} from '../verbatim/demo/barre-fuzty.js';
import {BureauPage} from './bureau.js';

const TEXTE = 'Avec plaisir ! Je regarde ça pour toi : je compare les meilleures options, je vérifie les prix et les délais, puis je te propose un récapitulatif clair. Tu pourras choisir en un geste.';
const LIBELLES = {home: 'Accueil', transactions: 'Bureau', messages: 'Messages', wallet: 'Wallet', profile: 'Profil'};
const PARAMS = new URLSearchParams(location.search);
/** ?test : la réponse est figée en cours d'écriture (début du texte, comme la capture iOS) jusqu'à Stop. */
const TEST = PARAMS.has('test');
/** ?clair : une page claire (comme le Bureau) : data-fz-clair sur la racine .dz, comme shell.tsx le pose sur fuzti.com
 *  pour Bureau, Wallet, Profil et leurs sous-pages ; barres-ios26.css passe alors au verre blanc laiteux, encre sombre. */
const CLAIR = PARAMS.has('clair');
/** ?bureau : la page Bureau (src/bureau.tsx, à l'identique de Bureau.swift), page claire (data-fz-clair), onglet Bureau
 *  actif, sans barre « Parle à Fuzti » (comme la démo iOS). */
const BUREAU = PARAMS.has('bureau');

/** Conversation simulée, mêmes règles que l'app (FileEnvois) : un envoi pendant une réponse rejoint la file. */
function useConversation() {
  const [question, setQuestion] = useState<string | null>(null);
  const [reponse, setReponse] = useState<string | null>(null);
  const [enCours, setEnCours] = useState(false);
  const [file, setFile] = useState<readonly MessageEnFile[]>([]);
  const minuteur = useRef<number | null>(null);
  const enCoursRef = useRef(false);
  enCoursRef.current = enCours;
  const arreterMinuteur = () => { if (minuteur.current !== null) { window.clearInterval(minuteur.current); minuteur.current = null; } };
  const demarrer = (t: string) => {
    arreterMinuteur();
    setQuestion(t);
    setEnCours(true);
    enCoursRef.current = true;
    if (TEST) { setReponse(TEXTE.slice(0, 60)); return; }
    setReponse('');
    let i = 0;
    minuteur.current = window.setInterval(() => {
      i += 1;
      setReponse(TEXTE.slice(0, i));
      if (i >= TEXTE.length) { arreterMinuteur(); setEnCours(false); enCoursRef.current = false; setFile((f) => { const [m, ...reste] = f; if (m) window.setTimeout(() => demarrer(m.texte), 0); return reste; }); }
    }, 9000 / TEXTE.length);
  };
  useEffect(() => arreterMinuteur, []);
  return {
    question, reponse, enCours, file,
    envoyer: (t: string) => { if (enCoursRef.current) setFile((f) => [...f, {id: Math.random().toString(36).slice(2), texte: t}]); else demarrer(t); },
    stop: () => { arreterMinuteur(); setEnCours(false); enCoursRef.current = false; },
    retirer: (id: string) => setFile((f) => f.filter((m) => m.id !== id)),
    maintenant: (id: string) => { if (enCoursRef.current) return; const m = file.find((x) => x.id === id); if (!m) return; setFile((f) => f.filter((x) => x.id !== id)); demarrer(m.texte); },
    fermer: () => { arreterMinuteur(); setEnCours(false); enCoursRef.current = false; setFile([]); setQuestion(null); setReponse(null); },
  };
}

function ClavierSimule() {
  const rangee = (n: number, cle: string) => <div className="demo-kb-r">{Array.from({length: n}, (_, i) => <i key={cle + i} />)}</div>;
  return <div className="demo-kb" data-testid="clavier-simule" aria-hidden="true">
    {rangee(10, 'a')}{rangee(9, 'b')}
    <div className="demo-kb-r"><i className="sp" />{Array.from({length: 7}, (_, i) => <i key={'c' + i} />)}<i className="sp" /></div>
    <div className="demo-kb-r"><i className="sp large" /><i className="espace" /><i className="sp large" /></div>
    <small>clavier simulé</small>
  </div>;
}

/** Le contenu d'une page claire façon Bureau (démo seulement) : de quoi voir le verre laiteux flouter quelque chose. */
function PageClaire() {
  const lignes = [
    {t: 'Visite — 12 rue des Lilas', s: 'Demain, 10 h 30', c: '#0A84FF'},
    {t: 'Accord de location', s: 'À signer', c: '#34C759'},
    {t: 'Preuves de revenus', s: '3 documents', c: '#FF9F0A'},
    {t: 'Deal — Studio Bastille', s: 'Offre envoyée', c: '#AF52DE'},
    {t: 'Visite — 8 avenue Foch', s: 'Vendredi, 18 h', c: '#FF375F'},
    {t: 'Dossier locataire', s: 'Complet à 80 %', c: '#30B0C7'},
    {t: 'Quittances', s: 'Novembre reçue', c: '#5856D6'},
    {t: 'État des lieux', s: 'Lundi, 9 h', c: '#FFCC00'},
    {t: 'Assurance habitation', s: 'Attestation à joindre', c: '#FF3B30'},
  ];
  return <div className="demo-clair" aria-hidden="true">
    <h1>Bureau</h1>
    {lignes.map((l) => <div key={l.t} className="demo-clair-ligne"><i style={{background: l.c}} /><span><b>{l.t}</b><small>{l.s}</small></span></div>)}
  </div>;
}

function Demo() {
  const [saisie, setSaisie] = useState('');
  const [focus, setFocus] = useState(false);
  const c = useConversation();
  const surFocus = (e: FocusEvent<HTMLDivElement>) => setFocus(e.target instanceof HTMLInputElement);
  const surBlur = () => window.setTimeout(() => setFocus(document.activeElement instanceof HTMLInputElement), 0);
  if (BUREAU) return <div className="dz" data-fz-theme="fuzty-bleu" data-fz-clair="">
    <BureauPage />
    <FzNavBar current="/personal/transactions" labels={LIBELLES} exemples={false} />
  </div>;
  return <div className="dz" data-fz-theme="fuzty-bleu" data-fz-clair={CLAIR ? '' : undefined} data-clavier={focus ? 'ouvert' : undefined}>
    {CLAIR ? <PageClaire /> : <div className="demo-decor" aria-hidden="true" />}
    <div className="demo-pile lk gc" onFocus={surFocus} onBlur={surBlur}>
      {c.reponse !== null ? <section className="demo-carte" data-testid="carte-reponse">
        <header><span>{c.question}</span><button type="button" aria-label="Fermer la réponse" onClick={c.fermer}>×</button></header>
        <p data-testid="reponse-simulee">{c.reponse || 'Fuzti réfléchit…'}</p>
      </section> : null}
      <VoiceComposer
        barre
        value={saisie}
        onChange={setSaisie}
        onSend={(t) => c.envoyer(t)}
        onNote={() => undefined}
        onNotice={() => undefined}
        onFiles={() => undefined}
        placeholder="Parle à Fuzti…"
        label="Parle à Fuzti"
        inviteSaisie={c.reponse !== null ? 'Continue avec Fuzti…' : 'Écris à Fuzti…'}
        enCours={c.enCours}
        onStop={c.stop}
        file={c.file}
        annulerFile={c.retirer}
        envoyerFile={c.maintenant}
      />
    </div>
    <FzNavBar current={CLAIR ? '/personal/transactions' : '/personal'} labels={LIBELLES} exemples={false} />
    {focus ? <ClavierSimule /> : null}
  </div>;
}

createRoot(document.getElementById('racine')!).render(<Demo />);
