// chat-plus.tsx : le bouton + (même balisage que l'original), le bouton d'appel (.cp-live, caché par barres-ios26.css)
// et les feuilles « + » et appel, fermées dans la démo.
import {Icon} from '../verbatim/personal/icons.js';
import {useT} from './i18n-proxy.js';
export function PlusButton({onOpen, open = false}: {readonly onOpen: () => void; readonly open?: boolean}) {
  const t = useT();
  return <button type="button" className="cp-plus" data-testid="plus-open" aria-label={t(open ? 'Fermer le menu' : 'Ajouter')} aria-haspopup="dialog" aria-expanded={open} onClick={onOpen}><Icon name={open ? 'close' : 'plus'} size={20} stroke={2} /></button>;
}
export function LiveButton({onOpen, face = false}: {readonly onOpen: () => void; readonly face?: boolean}) {
  return <button type="button" className={'cp-live' + (face ? ' cp-live-face' : '')} data-testid="live-open" aria-label="Appeler Fuzti" onClick={onOpen}><Icon name="phone" size={19} stroke={2.1} /></button>;
}
export function AddSheet(_: {readonly open: boolean; readonly onClose: () => void; readonly onFiles: unknown; readonly onNotice: unknown}) { return null; }
export function LiveVoice(_: {readonly open: boolean; readonly onClose: () => void; readonly history?: unknown}) { return null; }
