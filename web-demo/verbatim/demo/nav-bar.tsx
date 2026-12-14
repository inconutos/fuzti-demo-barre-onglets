'use client';
import Link from 'next/link';
import {useCallback, useEffect, useLayoutEffect, useRef, useState, useSyncExternalStore, type CSSProperties, type MouseEvent as ReactMouseEvent} from 'react';
import {Icon, type IconName} from '../personal/icons.js';
import type {Chrome} from './copy.js';
import {useT} from './i18n.js';
import {lensTravelMs} from './liquid-lens.js';
import {keyboardOverlap} from './viewport-overlap.js';
import {useSafeRouter} from './safe-router.js';
import {reseauEconome} from './lien-demande.js';
import {FuztyLiquidDrop, FuztyNavLens} from './liquid-nav.js';
import {readReglages, SERVER_REGLAGES, subscribeReglages} from './reglages.js';
import {readProfile, SERVER_PROFILE, subscribeProfile} from './profile-local.js';
import {chargerFils, type Http} from '../personal/messages/client.js';

const httpNavigateur: Http = (url, init) => fetch(url, {...init, credentials: 'same-origin'});

/** 14/12 (règle du fondateur, comme iOS) : le badge de Messages compte les messages non lus des vrais fils du compte.
 *  En exploration (exemples) ou sans session, rien n'est demandé ni affiché : pas de chiffre inventé. */
export function useNonLus(actif: boolean, cle: string | undefined, http: Http = httpNavigateur): number {
  const [n, setN] = useState(0);
  useEffect(() => {
    if (!actif) { setN(0); return; }
    let vivant = true;
    const charger = () => { void chargerFils(http).then((r) => { if (vivant) setN(r.ok ? r.valeur.reduce((t, f) => t + Math.max(0, f.nonLus || 0), 0) : 0); }).catch(() => undefined); };
    charger();
    window.addEventListener('focus', charger);
    return () => { vivant = false; window.removeEventListener('focus', charger); };
  }, [actif, cle, http]);
  return n;
}

/** 13 nov. (décision du propriétaire) : initiales du vrai nom (2 lettres au plus), ou rien. */
export function initialesDe(nom: string): string {
  return nom.trim().split(/\s+/).filter(Boolean).slice(0, 2).map((m) => (m.match(/\p{L}|\p{N}/u)?.[0] ?? '').toUpperCase()).join('');
}

/** L'onglet Profil : « MS » d'exemple pour l'invité seulement ; un compte réel a ses initiales, sinon un avatar neutre. */
export function NavMoi({exemples, testId = 'nav-initiales'}: {readonly exemples: boolean; readonly testId?: string}) {
  const nom = useSyncExternalStore(subscribeProfile, () => readProfile().displayName, () => SERVER_PROFILE.displayName);
  if (exemples) return <img className="fz-navbar-me" src="/demo/initiales/ms.svg" alt="" width={24} height={24} />;
  const ini = initialesDe(nom ?? '');
  return ini ? <span className="fz-navbar-me fz-navbar-initiales" data-testid={testId} aria-hidden="true">{ini}</span>
    : <img className="fz-navbar-me" src="/demo/initiales/vide.svg" alt="" width={24} height={24} />;
}

/**
 * The one bottom bar of the platform, used by DemoShell on every page. Fixed at the bottom, glass in the theme's colours
 * (nav-bar.css, then liquid-nav.css).
 * 06/11, Fuzty Liquid Navigation — two distinct elements (the founder's art direction):
 * - the light DROP belongs to Fuzty: it stays at the centre of the junction with « Parle à Fuzty » (FuztyLiquidDrop);
 * - the Liquid Glass LENS belongs to the navigation: it marks the selected tab and glides between tabs (FuztyNavLens,
 *   engine liquid-lens.ts; WhatsApp's physics, Fuzty's drawing).
 * The lens's target is the router's tab (`current`), or the tab just touched while its page loads (optimistic, cleared
 * as soon as the route changes, or after 6 s if it never does). It goes to the MEASURED centre of each icon
 * (getBoundingClientRect, re-measured on every resize), never to fixed positions. A horizontal swipe between tabs
 * (tab-swipe.ts) sends its fractional progress (event fz-nav-progress): the lens follows the finger, then lands on the
 * tab chosen or comes back.
 * Reduced motion (the system's, or Mode léger « toujours » in Réglages, as the terrace does): no glide, the lens and the
 * colour change at once, the drop stays still.
 */

/** The bar's drawing (`data-bar`): « glass », the owner's choice of 31/10 (it replaces the tile « a » of PR #297). */
export const NAV_DRAWING = 'glass';

export type NavKey = 'home' | 'transactions' | 'messages' | 'wallet' | 'profile';
/** 14/12 (comme iOS) : sur téléphone, les icônes de la barre d'onglets sont pleines (house.fill, briefcase.fill,
 * bubble.left.fill, wallet.bifold.fill), comme la barre d'onglets système ; barres-ios26.css les montre à la place des
 * icônes au trait. Le Bureau prend la mallette, comme l'app iOS. */
const PLEINES: Readonly<Partial<Record<NavKey, string>>> = {
  home: 'M11.36 2.77a1 1 0 0 1 1.28 0l8.5 7.08a1 1 0 0 1-.64 1.77H20V20a1.5 1.5 0 0 1-1.5 1.5H15v-6a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v6H5.5A1.5 1.5 0 0 1 4 20v-8.38h-.5a1 1 0 0 1-.64-1.77z',
  transactions: 'M9 3.5h6A1.5 1.5 0 0 1 16.5 5v1.5H19A2.5 2.5 0 0 1 21.5 9v3.25h-19V9A2.5 2.5 0 0 1 5 6.5h2.5V5A1.5 1.5 0 0 1 9 3.5zm0 1.5v1.5h6V5zM2.5 13.75h8V15a1 1 0 0 0 1 1h1a1 1 0 0 0 1-1v-1.25h8V18a2.5 2.5 0 0 1-2.5 2.5H5A2.5 2.5 0 0 1 2.5 18z',
  messages: 'M12 3.5c5.25 0 9.5 3.6 9.5 8s-4.25 8-9.5 8c-1.2 0-2.35-.18-3.4-.52l-5 1.82a.5.5 0 0 1-.66-.6l1.2-3.7C3.1 15.2 2.5 13.4 2.5 11.5c0-4.4 4.25-8 9.5-8z',
  wallet: 'M5.5 4.5h11A1.5 1.5 0 0 1 18 6v1H5.5a1 1 0 0 0 0 2h14a1.5 1.5 0 0 1 1.5 1.5v8a1.5 1.5 0 0 1-1.5 1.5h-14A2.5 2.5 0 0 1 3 17.5v-10a3 3 0 0 1 2.5-3zM16.5 13a1.25 1.25 0 1 0 0 2.5 1.25 1.25 0 0 0 0-2.5z',
};

function IconePleine({onglet}: {readonly onglet: NavKey}) {
  const d = PLEINES[onglet];
  if (!d) return null;
  return <svg className="fz-navbar-plein" aria-hidden="true" focusable="false" width={22} height={22} viewBox="0 0 24 24"><path d={d} fill="currentColor" fillRule="evenodd" /></svg>;
}

export type NavTab = {readonly href: string; readonly key: NavKey; readonly icon: IconName | 'me'};

/** The only list of tabs: Accueil, Bureau, Messages, Wallet, Profil (with the person's round photo). */
export const NAV_TABS: readonly NavTab[] = [
  {href: '/personal', key: 'home', icon: 'home'},
  {href: '/personal/transactions', key: 'transactions', icon: 'monitor'},
  {href: '/personal/messages', key: 'messages', icon: 'messages'},
  {href: '/personal/wallet', key: 'wallet', icon: 'wallet'},
  {href: '/personal/profil', key: 'profile', icon: 'me'},
];

/** The tab a path belongs to: its own, or the closest parent; Deal Rooms and the Bureau's pages belong to Bureau. */
export function navTabOf(path: string): string | undefined {
  if (/^\/personal\/(deal|visite|preuves|accord|bureau)(\/|$)/.test(path)) return '/personal/transactions';
  if (path.startsWith('/personal/liens')) return '/personal/messages';
  // Pages reached from Profil or Réglages (R2, and Fuzty Plus from « Mon abonnement »): the Profil tab stays lit.
  if (/^\/personal\/(confiance|pas-de-pub|a-propos|plus)(\/|$)/.test(path)) return '/personal/profil';
  if (/^\/personal\/(mon-fuzty|connecteurs|donnees|reglages)(\/|$)/.test(path)) return '/personal/profil';
  if (/^\/personal\/(change|bourse|paiements)(\/|$)/.test(path)) return '/personal/wallet';
  return NAV_TABS.find((tab) => path === tab.href || (tab.key !== 'home' && path.startsWith(tab.href + '/')))?.href;
}

export function FzSidebar({current, labels, exemples}: {
  readonly current: string | undefined;
  readonly labels: Pick<Chrome, NavKey>;
  readonly exemples: boolean;
}) {
  const t = useT();
  return <nav className="fz-sidebar" aria-label={t('Navigation principale')}>
    {NAV_TABS.map((tab) => <Link key={tab.href} href={tab.href} title={labels[tab.key]}
      aria-current={tab.href === current ? 'page' : undefined}>
      {tab.icon === 'me' ? <NavMoi exemples={exemples} testId="sidebar-initiales" /> : <Icon name={tab.icon} size={22} stroke={1.6} />}
      <span>{labels[tab.key]}</span>
    </Link>)}
  </nav>;
}

/** The event tab-swipe.ts sends while a swipe moves between tabs (pos: fractional tab index). */
export const NAV_PROGRESS_EVENT = 'fz-nav-progress';
export type NavProgressDetail = {readonly pos: number; readonly swiping: boolean};

/** Where the drop goes: the centres of the icons and what bounds them, in the drop's own frame (px). */
type Measure = {readonly centers: readonly number[]; readonly width: number; readonly radius: number; readonly iconY: number};
const NO_MEASURE: Measure = {centers: [], width: 0, radius: 0, iconY: 0};
const sameMeasure = (a: Measure, b: Measure) => a.width === b.width && a.radius === b.radius && a.iconY === b.iconY && a.centers.length === b.centers.length && a.centers.every((x, i) => x === b.centers[i]);
const round1 = (n: number) => Math.round(n * 10) / 10;

/** Reduced motion: the system's setting, or Fuzty's own « Mode léger » set to always (Réglages), as on the terrace. */
function useStill(): boolean {
  const reglages = useSyncExternalStore(subscribeReglages, readReglages, () => SERVER_REGLAGES);
  const [system, setSystem] = useState(false);
  useEffect(() => {
    if (typeof window === 'undefined' || !window.matchMedia) return;
    const mq = window.matchMedia('(prefers-reduced-motion: reduce)');
    const apply = () => setSystem(mq.matches);
    apply();
    mq.addEventListener?.('change', apply);
    return () => mq.removeEventListener?.('change', apply);
  }, []);
  return system || reglages.modeLeger === 'toujours';
}

export function FzNavBar({current, labels, variant = NAV_DRAWING, theme = 'fuzty-bleu', exemples = true, homeLensFallback = false}: {readonly current: string | undefined; readonly labels: Pick<Chrome, NavKey>; readonly variant?: string; readonly theme?: string; readonly exemples?: boolean; readonly homeLensFallback?: boolean}) {
  // Keep the mobile lens at its original resting tab on screens outside the five tabs.
  const lensTab = current ?? (homeLensFallback ? '/personal' : undefined);
  const at = NAV_TABS.findIndex((tab) => tab.href === lensTab);
  // Owner t1802u (01/11): « la navigation entre les pages est extrêmement lente » : the tabs are prefetched.
  // 07/12 (t3826u, accord du propriétaire 07:55 Dakar) : plus tous d'un coup au démarrage. Chaque onglet se précharge
  // à la demande (doigt posé, souris, focus) ; au repos, 4 s après le chargement, les autres onglets viennent UN PAR UN
  // (un toutes les 2,5 s, quand le téléphone est libre), et jamais sur réseau lent ou en économie de données.
  const router = useSafeRouter();
  const precharger = useCallback((href: string) => { try { router.prefetch(href); } catch { /* facultatif */ } }, [router]);
  useEffect(() => {
    let timer = 0; let annule = false;
    const idle = (cb: () => void) => { const ric = (window as Window & {requestIdleCallback?: (cb: () => void, o?: {timeout: number}) => number}).requestIdleCallback; if (ric) ric(cb, {timeout: 3000}); else cb(); };
    const reste = NAV_TABS.map((tab) => tab.href).filter((href) => href !== current);
    const suivant = () => { if (annule || reste.length === 0 || document.hidden) return; idle(() => { if (annule) return; precharger(reste.shift()!); timer = window.setTimeout(suivant, 2500); }); };
    const go = () => { if (!reseauEconome()) timer = window.setTimeout(suivant, 4000); };
    if (document.readyState === 'complete') go(); else window.addEventListener('load', go, {once: true});
    return () => { annule = true; window.clearTimeout(timer); window.removeEventListener('load', go); };
  }, [current, precharger]);

  const still = useStill();
  const navRef = useRef<HTMLElement | null>(null);
  // Keep both capsules above the visible viewport's lower edge. The scene stays steady.
  useEffect(() => {
    const root = navRef.current?.closest<HTMLElement>('.dz');
    const viewport = window.visualViewport;
    if (!root || !viewport) return;
    const place = () => {
      const overlap = keyboardOverlap(window.innerHeight, viewport.height, viewport.offsetTop);
      root.style.setProperty('--fz-viewport-overlap', `${overlap}px`);
      root.toggleAttribute('data-viewport-obscured', overlap > 0);
    };
    viewport.addEventListener('resize', place);
    viewport.addEventListener('scroll', place);
    window.addEventListener('resize', place);
    place();
    return () => {
      viewport.removeEventListener('resize', place);
      viewport.removeEventListener('scroll', place);
      window.removeEventListener('resize', place);
      root.style.removeProperty('--fz-viewport-overlap');
      root.removeAttribute('data-viewport-obscured');
    };
  }, []);
  // The tab just touched, while its page loads. The route stays the truth: it is dropped as soon as the route changes.
  const [pending, setPending] = useState<number | null>(null);
  const [progress, setProgress] = useState<number | null>(null);
  // The last change came from a swipe: the drop is already under the finger, the icon lights up at once.
  const [swiped, setSwiped] = useState(false);
  useEffect(() => { setPending(null); }, [current]);
  useEffect(() => {
    if (pending === null) return;
    const timer = window.setTimeout(() => setPending(null), 6000);
    return () => window.clearTimeout(timer);
  }, [pending]);
  const target = pending ?? at;
  // The previous target (React's « store information from previous renders »): it sets the glide's length.
  const [track, setTrack] = useState<{target: number; previous: number | null}>({target, previous: null});
  if (track.target !== target) setTrack({target, previous: track.target});

  const [measure, setMeasure] = useState<Measure>(NO_MEASURE);
  const remeasure = useCallback(() => {
    const nav = navRef.current;
    const frame = nav?.querySelector<HTMLElement>('.fz-liquid');
    if (!nav || !frame) return;
    const box = frame.getBoundingClientRect();
    const icons = [...nav.querySelectorAll<HTMLElement>('.fz-navbar-ic')];
    if (!box.width || icons.length !== NAV_TABS.length) return;
    const rects = icons.map((icon) => icon.getBoundingClientRect());
    const next: Measure = {
      centers: rects.map((r) => round1(r.left + r.width / 2 - box.left)),
      width: round1(box.width),
      radius: round1(parseFloat(getComputedStyle(nav).borderTopLeftRadius) || 0),
      iconY: round1((rects[0] ? rects[0].top + rects[0].height / 2 : 0) - nav.getBoundingClientRect().top),
    };
    setMeasure((cur) => (sameMeasure(cur, next) ? cur : next));
  }, []);
  useLayoutEffect(() => {
    remeasure();
    const nav = navRef.current;
    if (!nav) return;
    const ro = typeof ResizeObserver !== 'undefined' ? new ResizeObserver(() => remeasure()) : null;
    ro?.observe(nav);
    window.addEventListener('resize', remeasure);
    window.addEventListener('orientationchange', remeasure);
    window.visualViewport?.addEventListener('resize', remeasure);
    void document.fonts?.ready.then(() => remeasure());
    return () => { ro?.disconnect(); window.removeEventListener('resize', remeasure); window.removeEventListener('orientationchange', remeasure); window.visualViewport?.removeEventListener('resize', remeasure); };
  }, [remeasure]);

  // A swipe between tabs (tab-swipe.ts): the lens follows the finger; on release, the tab it lands on is the target.
  useEffect(() => {
    const nav = navRef.current;
    if (!nav) return;
    const on = (e: Event) => {
      const d = (e as CustomEvent<NavProgressDetail>).detail;
      if (!d || !Number.isFinite(d.pos)) return;
      if (d.swiping) { setProgress(d.pos); return; }
      setProgress(null);
      setSwiped(true);
      const landed = Math.round(d.pos);
      setPending(landed !== at && landed >= 0 && landed < NAV_TABS.length ? landed : null);
    };
    nav.addEventListener(NAV_PROGRESS_EVENT, on);
    return () => nav.removeEventListener(NAV_PROGRESS_EVENT, on);
  }, [at]);

  const onTab = (i: number) => (e: ReactMouseEvent<HTMLAnchorElement>) => {
    if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
    setSwiped(false);
    setPending(i !== at ? i : null);
  };

  // The icon of the target takes its colour as the lens arrives, not before; the previous one goes neutral at once.
  const from = track.previous;
  const a = from !== null ? measure.centers[from] : undefined;
  const b = measure.centers[target];
  const trip = a === undefined || b === undefined ? 0 : Math.abs(b - a);
  const lightDelay = still || swiped || progress !== null || trip < 1 ? 0 : Math.round(lensTravelMs(trip) * 0.55);
  const tabsOf = useCallback(() => [...(navRef.current?.querySelectorAll<HTMLElement>('.fz-navbar-tab') ?? [])], []);

  const tNav = useT();
  const nonLus = useNonLus(!exemples, current);
  return <nav ref={navRef} className="fz-navbar" data-bar={variant} data-liquid="on" aria-label={tNav('Navigation principale')} style={{'--nav-pos': at, '--nav-on-i': at, '--nav-light-delay': lightDelay + 'ms'} as CSSProperties}>
    <FuztyLiquidDrop reducedMotion={still} theme={theme} width={measure.width} radius={measure.radius} />
    <FuztyNavLens activeTab={target} navigationProgress={progress} reducedMotion={still} centers={measure.centers} iconY={measure.iconY} width={measure.width} tabs={tabsOf} />
    {NAV_TABS.map((tab, i) => <Link key={tab.href} className="fz-navbar-tab" href={tab.href} prefetch={false} onPointerEnter={() => precharger(tab.href)} onTouchStart={() => precharger(tab.href)} onFocus={() => precharger(tab.href)} onClick={onTab(i)} aria-current={tab.href === current ? 'page' : undefined} data-on={i === target ? '' : undefined} style={{'--lit': i === target ? 1 : 0} as CSSProperties}>
      <span className="fz-navbar-ic">{tab.icon === 'me' ? <NavMoi exemples={exemples} /> : <><Icon name={tab.icon} size={22} stroke={1.6} /><IconePleine onglet={tab.key} /></>}{tab.key === 'messages' && nonLus > 0 ? <b className="fz-navbar-badge" data-testid="nav-badge-messages" aria-hidden="true">{nonLus > 99 ? '99+' : nonLus}</b> : null}</span>
      <span className="fz-navbar-t">{labels[tab.key]}{tab.key === 'messages' && nonLus > 0 ? <span className="fz-navbar-sr">{', ' + tNav(nonLus === 1 ? '1 message non lu' : '{n} messages non lus').replace('{n}', String(nonLus))}</span> : null}</span>
    </Link>)}
  </nav>;
}
