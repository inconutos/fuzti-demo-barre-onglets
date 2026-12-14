// next/link : un simple <a> (aucun routeur ; un clic ne quitte pas la page de démo).
import type {AnchorHTMLAttributes, ReactNode} from 'react';
type Props = AnchorHTMLAttributes<HTMLAnchorElement> & {readonly href: string; readonly prefetch?: boolean; readonly children?: ReactNode};
export default function Link({prefetch: _prefetch, onClick, ...rest}: Props) {
  return <a {...rest} onClick={(e) => { onClick?.(e); e.preventDefault(); }} />;
}
