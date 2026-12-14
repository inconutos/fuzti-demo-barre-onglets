// Petit serveur statique de dist/ pour Playwright (aucune dépendance).
import {createServer} from 'node:http';
import {readFile} from 'node:fs/promises';
import {extname, join, normalize} from 'node:path';
import {fileURLToPath} from 'node:url';

const racine = join(fileURLToPath(new URL('.', import.meta.url)), 'dist');
const TYPES = {'.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.css': 'text/css; charset=utf-8', '.png': 'image/png', '.svg': 'image/svg+xml'};
const port = Number(process.env.PORT || 4173);
createServer(async (req, res) => {
  const chemin = normalize(decodeURIComponent(new URL(req.url, 'http://x').pathname)).replace(/^(\.\.[/\\])+/, '');
  const fichier = join(racine, chemin.endsWith('/') ? chemin + 'index.html' : chemin);
  try {
    const corps = await readFile(fichier);
    res.writeHead(200, {'content-type': TYPES[extname(fichier)] ?? 'application/octet-stream'});
    res.end(corps);
  } catch {
    res.writeHead(404).end('absent');
  }
}).listen(port, '127.0.0.1', () => console.log(`http://127.0.0.1:${port}/`));
