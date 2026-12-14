// Construit la page de démo (dist/) avec esbuild : src/main.tsx, les fichiers de verbatim/ tels quels, et pour chaque
// import relatif d'un fichier absent de ce dépôt, le bouchon de même nom dans stubs/ (« next/link » → stubs/next-link.tsx).
import {build} from 'esbuild';
import {copyFileSync, existsSync, mkdirSync, cpSync, readdirSync, statSync} from 'node:fs';
import {basename, dirname, join, resolve} from 'node:path';
import {fileURLToPath} from 'node:url';

const ici = dirname(fileURLToPath(import.meta.url));
const stubs = join(ici, 'stubs');
const EXT = ['', '.tsx', '.ts', '.jsx', '.js', '.css'];
const sansJs = (p) => p.replace(/\.js$/, '');
const estFichier = (f) => { try { return statSync(f).isFile(); } catch { return false; } };
const trouver = (base) => {
  if (estFichier(base)) return base;
  for (const e of EXT) { const f = sansJs(base) + e; if (estFichier(f)) return f; }
  return null;
};
const bouchons = {
  name: 'bouchons',
  setup(b) {
    b.onResolve({filter: /^next\/link$/}, () => ({path: join(stubs, 'next-link.tsx')}));
    b.onResolve({filter: /^\.\.?\//}, (args) => {
      const cible = resolve(args.resolveDir, args.path);
      const reel = trouver(cible);
      if (reel) return {path: reel};
      const bouchon = trouver(join(stubs, basename(sansJs(args.path))));
      if (bouchon) return {path: bouchon};
      return {errors: [{text: `Ni fichier ni bouchon pour ${args.path} (importé par ${args.importer})`}]};
    });
  },
};

mkdirSync(join(ici, 'dist'), {recursive: true});
await build({
  entryPoints: [join(ici, 'src/main.tsx')],
  bundle: true,
  outdir: join(ici, 'dist'),
  entryNames: 'app',
  format: 'esm',
  jsx: 'automatic',
  target: ['safari17'],
  minify: false,
  sourcemap: false,
  loader: {'.svg': 'dataurl', '.png': 'file'},
  define: {'process.env.NODE_ENV': '"production"'},
  external: ['/terrasse.png', '/demo/*'],
  plugins: [bouchons],
  logLevel: 'info',
});
copyFileSync(join(ici, 'src/index.html'), join(ici, 'dist/index.html'));
cpSync(join(ici, 'public'), join(ici, 'dist'), {recursive: true});
// Le décor de l'Accueil de la démo iOS, lu depuis BarreOnglets/Resources (rien n'est recopié dans le dépôt).
const terrasse = resolve(ici, '../BarreOnglets/Resources/terrasse.png');
if (existsSync(terrasse)) copyFileSync(terrasse, join(ici, 'dist/terrasse.png'));
else console.warn('terrasse.png absente : fond sombre.');
// Le Bureau (?bureau) : l'illustration et les vignettes de la page native iOS, lues depuis BarreOnglets/Resources.
const ressources = resolve(ici, '../BarreOnglets/Resources');
const bureau = existsSync(ressources) ? readdirSync(ressources).filter((f) => /^bureau-.*\.jpg$/.test(f)) : [];
for (const f of bureau) copyFileSync(join(ressources, f), join(ici, 'dist', f));
if (bureau.length === 0) console.warn('Images du Bureau absentes (BarreOnglets/Resources/bureau-*.jpg).');
