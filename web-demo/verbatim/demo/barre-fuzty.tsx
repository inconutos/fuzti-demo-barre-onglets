'use client';
import {useEffect, useRef, useState, useSyncExternalStore, type RefObject} from 'react';
import {Icon, type IconName} from '../personal/icons.js';
import {EFFORTS, readPrefs, writePrefs, type ChatPrefs, type Effort} from './chat-prefs.js';
import {tryGetItem, trySetItem} from './persist.js';
import {useT} from './i18n.js';
import {IA_MODEL_LABEL, readReglages, SERVER_REGLAGES, subscribeReglages, type IaModel} from './reglages.js';

/**
 * The « Parle à Fuzty » bar's pieces (V1, section B; design-refs/B-barre-parler, states A and B):
 * the « Auto » pill that picks the model and how hard Fuzty thinks, and the « + » menu. Both open just above the bar,
 * on the left: they cover neither Fuzty nor the TV's « Voir ».
 */

const MODEL_MARK: Readonly<Record<IaModel, string>> = {'fuzty-auto': 'F', chatgpt: 'G', claude: 'C', grok: 'X', gemini: 'Ge', deepseek: 'D'};

/** The model shown in the pill: Fuzty Auto, or the one chosen if Réglages still allow it. */
export function pillModel(chosen: IaModel, allowed: readonly IaModel[]): IaModel {
  return allowed.includes(chosen) ? chosen : 'fuzty-auto';
}

/** La vitesse (feuille « Configurer ») : gardée sur cet appareil, comme le modèle et la réflexion. */
export const VITESSE_KEY = 'fz-vitesse';
export type Vitesse = 'standard' | 'rapide';
export const VITESSES: readonly {readonly id: Vitesse; readonly label: string; readonly hint: string}[] = [
  {id: 'standard', label: 'Standard', hint: 'Usage normal'},
  {id: 'rapide', label: 'Rapide', hint: 'Usage accru'},
];
export function readVitesse(): Vitesse {
  return tryGetItem(VITESSE_KEY) === 'rapide' ? 'rapide' : 'standard';
}

/** The chosen model, effort and speed, kept on this device (chat-prefs); the pill and its sheet share them. */
function useModel(open: boolean) {
  const reglages = useSyncExternalStore(subscribeReglages, readReglages, () => SERVER_REGLAGES);
  const [prefs, setPrefs] = useState<ChatPrefs | null>(null);
  const [vitesse, setVitesse] = useState<Vitesse>('standard');
  useEffect(() => { setPrefs(readPrefs()); setVitesse(readVitesse()); }, [open]);
  const model = pillModel(prefs?.model ?? 'fuzty-auto', reglages.modeles);
  const save = (next: Partial<ChatPrefs>) => {
    const merged = {...(prefs ?? readPrefs()), ...next};
    writePrefs(merged);
    setPrefs(merged);
  };
  const saveVitesse = (v: Vitesse) => { trySetItem(VITESSE_KEY, v); setVitesse(v); };
  return {allowed: reglages.modeles, model, effort: prefs?.effort ?? 'normal', vitesse, save, saveVitesse};
}

const effortLabel = (effort: Effort) => EFFORTS.find((e) => e.id === effort)?.label ?? 'Équilibré';

/**
 * 14/12 (comme iOS, BarreSaisie.swift) : la puce « Auto Équilibré » — le modèle, puis la réflexion en gris. Elle ouvre
 * la feuille « Configurer » ; le clavier se ferme dans le même geste (le champ perd le focus pendant que la feuille
 * monte), et la barre garde ses deux rangées tant que la feuille est ouverte (aria-expanded).
 */
export function ModelPill({open, onToggle}: {readonly open: boolean; readonly onToggle: () => void}) {
  const {model, effort} = useModel(open);
  const short = model === 'fuzty-auto' ? 'Auto' : IA_MODEL_LABEL[model];
  const t = useT();
  const reflexion = t(effortLabel(effort));
  return <button type="button" className={'fb-pill' + (open ? ' on' : '')} data-testid="model-pill" aria-haspopup="dialog" aria-expanded={open} aria-label={t('Configurer') + ' : ' + IA_MODEL_LABEL[model] + ', ' + reflexion} onMouseDown={(e) => e.preventDefault()} onClick={() => {
      if (!open) { const actif = document.activeElement; if (actif instanceof HTMLElement) actif.blur(); }
      onToggle();
    }}>
      <span className="fb-bolt" aria-hidden="true"><Icon name="sparkle" size={12} stroke={2} /></span><span className="fb-modele">{short}</span><span className="fb-effort">{reflexion}</span>
    </button>;
}

type Ligne = 'modele' | 'reflexion' | 'vitesse';

/**
 * La feuille « Configurer » (comme iOS : feuille compacte en verre avec sa poignée) : une liste groupée — Modèle,
 * Réflexion, Vitesse —, chaque ligne ouvre son menu (coche sur le choix) ; puis « Réinitialiser » et la grande capsule
 * « Terminé » en verre clair. Aucun champ dedans : le clavier reste fermé tant qu'elle est ouverte, et elle garde sa
 * hauteur. `onDone` : à la fermeture, le champ reprend le focus (le clavier revient).
 */
export function ModelMenu({open, onClose, onDone}: {readonly open: boolean; readonly onClose: () => void; readonly onDone?: () => void}) {
  const {allowed, model, effort, vitesse, save, saveVitesse} = useModel(open);
  const [menu, setMenu] = useState<Ligne | null>(null);
  const t = useT();
  useEffect(() => { if (!open) setMenu(null); }, [open]);
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') { if (menu) setMenu(null); else { onClose(); onDone?.(); } } };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, menu, onClose, onDone]);
  if (!open) return null;
  const fermer = () => { onClose(); onDone?.(); };
  const ligne = (id: Ligne, titre: string, icone: IconName, valeur: string, options: readonly {readonly id: string; readonly label: string; readonly hint?: string | undefined}[], choisi: string, choisir: (v: string) => void) =>
    <li className="fb-ligne">
      <button type="button" className="fb-ligne-b" data-testid={'reglage-' + id} aria-haspopup="menu" aria-expanded={menu === id} onClick={() => setMenu((m) => m === id ? null : id)}>
        <Icon name={icone} size={18} stroke={1.9} /><span className="fb-ligne-t">{t(titre)}</span><span className="fb-ligne-v">{valeur}</span><i className="fb-updown" aria-hidden="true" />
      </button>
      {menu === id ? <ul className="fb-menu" role="menu" aria-label={t(titre)}>{options.map((o) => <li key={o.id} role="none">
        <button type="button" role="menuitemradio" aria-checked={o.id === choisi} onClick={() => { choisir(o.id); setMenu(null); }}>
          <span className="fb-coche" aria-hidden="true">{o.id === choisi ? <Icon name="check" size={15} stroke={2.4} /> : null}</span>
          <span className="fb-name">{t(o.label)}{o.hint ? <small>{t(o.hint)}</small> : null}</span>
        </button>
      </li>)}</ul> : null}
    </li>;
  const modeles = allowed.map((id) => ({id, label: IA_MODEL_LABEL[id], ...(id === 'fuzty-auto' ? {hint: 'par défaut'} : {})}));
  return <>
    <div className="fb-voile" aria-hidden="true" onClick={fermer} />
    <section className="fb-sheet fb-models" role="dialog" aria-modal="true" aria-label={t('Configurer')} data-testid="model-menu" data-feuille="configurer">
      <i className="fb-anse" aria-hidden="true" />
      <h3 className="fb-sheet-t">{t('Configurer')}</h3>
      <ul className="fb-groupe">
        {ligne('modele', 'Modèle', 'sparkle', IA_MODEL_LABEL[model], modeles, model, (v) => save({model: v as IaModel}))}
        {ligne('reflexion', 'Réflexion', 'brain', t(effortLabel(effort)), EFFORTS.map((e) => ({id: e.id, label: e.label})), effort, (v) => save({effort: v as Effort}))}
        {ligne('vitesse', 'Vitesse', 'clock', t(VITESSES.find((v) => v.id === vitesse)?.label ?? 'Standard'), VITESSES, vitesse, (v) => saveVitesse(v as Vitesse))}
      </ul>
      <ul className="fb-groupe"><li className="fb-ligne"><button type="button" className="fb-ligne-b fb-reinit" data-testid="reglages-reinitialiser" onClick={() => { save({model: 'fuzty-auto', effort: 'normal'}); saveVitesse('standard'); setMenu(null); }}>{t('Réinitialiser')}</button></li></ul>
      <button type="button" className="fb-termine" data-testid="reglages-termine" onClick={fermer}>{t('Terminé')}</button>
    </section>
  </>;
}

/**
 * Le rond à droite du micro (comme iOS) : la flèche d'envoi sur l'accent cyan dès qu'il y a du texte ; champ vide
 * pendant une réponse de Fuzti, le carré Stop. Rien sinon.
 */
export function RondEnvoi({tape, enCours, onSend, onStop, submit = false, testId = 'bouton-envoyer'}: {
  readonly tape: boolean;
  readonly enCours: boolean;
  readonly onSend?: () => void;
  readonly onStop?: () => void;
  readonly submit?: boolean;
  readonly testId?: string;
}) {
  const t = useT();
  if (tape) return <button type={submit ? 'submit' : 'button'} className="fb-rond" data-testid={testId} data-rond="envoyer" aria-label={t(enCours ? 'Mettre en file d’attente' : 'Envoyer')} onMouseDown={(e) => e.preventDefault()} {...(onSend ? {onClick: onSend} : {})}><Icon name="arrow-up" size={17} stroke={2.6} /></button>;
  if (enCours) return <button type="button" className="fb-rond" data-testid="bouton-stop" data-rond="stop" aria-label={t('Arrêter la réponse')} onMouseDown={(e) => e.preventDefault()} onClick={onStop}><i className="fb-carre" aria-hidden="true" /></button>;
  return null;
}

export type MessageEnFile = {readonly id: string; readonly texte: string};

/** Les messages écrits pendant une réponse : une petite ligne de verre chacun (texte tronqué, croix pour l'annuler). */
export function FileAttente({file, enCours, annuler, envoyerMaintenant}: {
  readonly file: readonly MessageEnFile[];
  readonly enCours: boolean;
  readonly annuler: (id: string) => void;
  readonly envoyerMaintenant: (id: string) => void;
}) {
  const t = useT();
  if (file.length === 0) return null;
  return <ul className="fb-file" data-testid="file-attente">{file.map((m) => <li key={m.id} className="fb-file-l" data-testid="file-message">
      <button type="button" className="fb-file-t" aria-label={t('En attente') + ' : ' + m.texte} onClick={() => { if (!enCours) envoyerMaintenant(m.id); }}>
        <Icon name={enCours ? 'clock' : 'arrow-up'} size={13} stroke={2} /><span>{m.texte}</span>
      </button>
      <button type="button" className="fb-file-x" data-testid="file-annuler" aria-label={t('Retirer de la file d’attente')} onClick={() => annuler(m.id)}><Icon name="close" size={13} stroke={2.2} /></button>
    </li>)}</ul>;
}

/**
 * 14/12 (run 10, comme l'iPhone) : sur téléphone, la barre de saisie a exactement les bords et la largeur de la barre
 * d'onglets (21 px, 360 px sur 402 px), au repos comme clavier ouvert, quel que soit son conteneur. Les bords sont lus
 * sur la barre d'onglets (getBoundingClientRect) et recopiés sur la barre de saisie (marge gauche et largeur, en px).
 */
export function useBordsBarreOnglets(ref: RefObject<HTMLElement | null>, actif = true) {
  useEffect(() => {
    const el = ref.current;
    if (!el || !actif || typeof window === 'undefined') return;
    const telephone = window.matchMedia('(max-width: 767.98px)');
    let image = 0;
    const effacer = () => { for (const p of ['margin-left', 'margin-right', 'width', 'max-width', 'align-self', 'justify-self']) el.style.removeProperty(p); };
    const aligner = () => {
      image = 0;
      const nav = document.querySelector<HTMLElement>('nav.fz-navbar');
      if (!telephone.matches || !nav) { effacer(); return; }
      const n = nav.getBoundingClientRect();
      if (n.width < 40) { effacer(); return; }
      const b = el.getBoundingClientRect();
      const marge = parseFloat(getComputedStyle(el).marginLeft) || 0;
      el.style.setProperty('margin-left', Math.round((marge + n.left - b.left) * 100) / 100 + 'px', 'important');
      el.style.setProperty('margin-right', '0px', 'important');
      el.style.setProperty('width', n.width + 'px', 'important');
      el.style.setProperty('max-width', 'none', 'important');
      el.style.setProperty('align-self', 'flex-start', 'important');
      el.style.setProperty('justify-self', 'start', 'important');
    };
    const plusTard = () => { if (!image) image = window.requestAnimationFrame(aligner); };
    aligner();
    const suivi = new ResizeObserver(plusTard);
    const nav = document.querySelector('nav.fz-navbar');
    if (nav) suivi.observe(nav);
    if (el.parentElement) suivi.observe(el.parentElement);
    window.addEventListener('resize', plusTard);
    window.visualViewport?.addEventListener('resize', plusTard);
    telephone.addEventListener('change', plusTard);
    // Le clavier et la feuille changent la mise en page sans toujours redimensionner : un contrôle léger reste actif.
    const veille = window.setInterval(aligner, 700);
    return () => {
      window.cancelAnimationFrame(image);
      window.clearInterval(veille);
      suivi.disconnect();
      window.removeEventListener('resize', plusTard);
      window.visualViewport?.removeEventListener('resize', plusTard);
      telephone.removeEventListener('change', plusTard);
      effacer();
    };
  }, [ref, actif]);
}

type PlusItem = {readonly id: string; readonly icon: IconName; readonly label: string; readonly hint?: string; readonly href?: string};

/** State A: the « + » menu. « Créer avec Fuzty » replaces « Studio ». */
export const PLUS_ITEMS: readonly PlusItem[] = [
  {id: 'camera', icon: 'camera', label: 'Appareil photo'},
  {id: 'photos', icon: 'image', label: 'Photos et vidéos'},
  {id: 'fichiers', icon: 'document', label: 'Fichiers', hint: 'PDF, Word, Excel'},
  {id: 'connecteurs', icon: 'plug', label: 'Connecteurs', hint: 'brancher tes apps et IA', href: '/personal/connecteurs'},
  {id: 'plugins', icon: 'tools', label: 'Plugins', hint: 'ajouter des fonctions toutes prêtes', href: '/personal/connecteurs'},
  {id: 'creer', icon: 'sparkle', label: 'Créer avec Fuzti', hint: 'images, vidéos, documents', href: '/personal/lowkey?q=' + encodeURIComponent('Crée avec moi')},
];

export function PlusMenu({open, onClose, onFiles, onQuick}: {
  readonly open: boolean;
  readonly onClose: () => void;
  readonly onQuick?: () => void;
  readonly onFiles: (kind: 'Photo' | 'Document', files: FileList | null) => void;
}) {
  const camera = useRef<HTMLInputElement | null>(null);
  const photos = useRef<HTMLInputElement | null>(null);
  const files = useRef<HTMLInputElement | null>(null);
  const t = useT();
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === 'Escape') onClose(); };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open, onClose]);
  const pick = (kind: 'Photo' | 'Document') => (e: {currentTarget: HTMLInputElement}) => { onFiles(kind, e.currentTarget.files); e.currentTarget.value = ''; onClose(); };
  const click = (id: string) => {
    if (id === 'camera') camera.current?.click();
    else if (id === 'photos') photos.current?.click();
    else if (id === 'fichiers') files.current?.click();
  };
  return <>
    <input ref={camera} type="file" accept="image/*" capture="environment" className="fb-file" aria-label={t('Ouvrir l’appareil photo')} onChange={pick('Photo')} />
    <input ref={photos} type="file" accept="image/*,video/*" multiple className="fb-file" aria-label={t('Choisir des photos')} onChange={pick('Photo')} />
    <input ref={files} type="file" accept=".pdf,.doc,.docx,.xls,.xlsx,application/pdf" multiple className="fb-file" aria-label={t('Choisir un fichier')} onChange={pick('Document')} />
    {open ? <section className="fb-pop fb-plus" role="dialog" aria-label={t('Ajouter')} data-testid="plus-menu">
      <ul>{onQuick ? <li><button type="button" data-item="actions-rapides" onClick={() => { onClose(); onQuick(); }}><span className="fb-ico"><Icon name="sparkle" size={16} stroke={1.9} /></span><span className="fb-name">{t('Actions rapides')}</span></button></li> : null}{PLUS_ITEMS.map((item) => <li key={item.id}>
        {item.href
          ? <a href={item.href} data-item={item.id}><span className="fb-ico"><Icon name={item.icon} size={16} stroke={1.9} /></span><span className="fb-name">{t(item.label)}{item.hint ? <small>{t(item.hint)}</small> : null}</span></a>
          : <button type="button" data-item={item.id} onClick={() => click(item.id)}><span className="fb-ico"><Icon name={item.icon} size={16} stroke={1.9} /></span><span className="fb-name">{t(item.label)}{item.hint ? <small>{t(item.hint)}</small> : null}</span></button>}
      </li>)}</ul>
    </section> : null}
  </>;
}
