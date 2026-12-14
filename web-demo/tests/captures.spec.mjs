// Les quatre états sur le décor sombre de l'Accueil, comme le test XCUITest iOS (00-accueil, 12-clavier-ouvert, 13a-feuille-configurer,
// 13e-message-en-file), menés par de vraies interactions : site-repos.png, site-clavier.png, site-configurer.png,
// site-stop-file.png dans captures/. Même suite d'interactions que le test iOS : « Bonjour Fuzti » tapé, puce → feuille
// Configurer (capture), puis Réflexion « Approfondi » et Terminé avant la réponse (la puce montre « Auto Approfondi »),
// envoi de « Bonjour Fuzti », puis « Et pour demain ? » mis en file pendant la réponse (capture).
import {test, expect} from '@playwright/test';

const DOSSIER = process.env.FZ_CAPTURES || 'captures';

async function ouvrir(page, url = '/?test') {
  await page.goto(url);
  await expect(page.locator('nav.fz-navbar')).toBeVisible();
  await expect(page.locator('form.lk-in.fz-barre')).toBeVisible();
  await page.evaluate(() => document.fonts?.ready);
  // L'image du décor est chargée avant la capture (le verre floute ce qu'il y a derrière).
  await page.evaluate(() => new Promise((ok) => { const i = new Image(); i.onload = i.onerror = () => ok(null); i.src = '/terrasse.png'; }));
}

async function capturer(page, etat) {
  // Le temps que les barres s'alignent (useBordsBarreOnglets, toutes les 700 ms) et que la feuille finisse de monter.
  await page.waitForTimeout(900);
  await page.screenshot({path: `${DOSSIER}/site-${etat}.png`, animations: 'disabled', caret: 'hide'});
}

async function clavierEtTexte(page) {
  const champ = page.getByLabel('Parle à Fuzti', {exact: true});
  await champ.tap();
  await expect(champ).toBeFocused();
  await champ.pressSequentially('Bonjour Fuzti');
  await expect(page.getByTestId('model-pill')).toBeVisible();
  await expect(page.getByTestId('send')).toBeVisible();
  await expect(page.getByTestId('clavier-simule')).toBeVisible();
}

test('repos', async ({page}) => {
  await ouvrir(page);
  await expect(page.getByTestId('model-pill')).toBeHidden();
  await expect(page.getByTestId('nav-badge-messages')).toHaveText('3');
  await capturer(page, 'repos');
});

test('clavier', async ({page}) => {
  await ouvrir(page);
  await clavierEtTexte(page);
  await expect(page.locator('form.fz-barre')).toHaveAttribute('data-deploye', 'oui');
  await capturer(page, 'clavier');
});

test('configurer', async ({page}) => {
  await ouvrir(page);
  await clavierEtTexte(page);
  await page.getByTestId('model-pill').tap();
  await expect(page.getByTestId('model-menu')).toBeVisible();
  await expect(page.getByTestId('reglages-termine')).toBeVisible();
  for (const id of ['reglage-modele', 'reglage-reflexion', 'reglage-vitesse', 'reglages-reinitialiser']) await expect(page.getByTestId(id)).toBeVisible();
  await expect(page.getByTestId('clavier-simule')).toBeHidden();
  await capturer(page, 'configurer');
});

// Comme iOS (13b, 13c) : la ligne Réflexion ouvre son menu, « Approfondi » est choisi, puis Terminé ferme la feuille.
async function reflexionApprofondi(page) {
  await page.getByTestId('model-pill').tap();
  await expect(page.getByTestId('model-menu')).toBeVisible();
  await page.getByTestId('reglage-reflexion').tap();
  await page.getByRole('menuitemradio', {name: 'Approfondi'}).tap();
  await expect(page.getByTestId('reglage-reflexion')).toContainText('Approfondi');
  await expect(page.getByTestId('clavier-simule')).toBeHidden();
  await page.getByTestId('reglages-termine').tap();
  await expect(page.getByTestId('model-menu')).toBeHidden();
  await expect(page.getByTestId('model-pill')).toHaveAttribute('aria-label', /Approfondi/);
}

test('stop-file', async ({page}) => {
  await ouvrir(page);
  await clavierEtTexte(page);
  await reflexionApprofondi(page);
  const champ = page.getByLabel('Parle à Fuzti', {exact: true});
  // iOS : `if !clavier.exists { champ.tap() }` (ici le champ reprend normalement le focus à Terminé).
  if (!(await champ.evaluate((e) => e === document.activeElement))) await champ.tap();
  await expect(champ).toHaveValue('Bonjour Fuzti');
  await page.getByTestId('send').tap();
  await expect(page.getByTestId('bouton-stop')).toBeVisible();
  await expect(champ).toBeFocused();
  await champ.pressSequentially('Et pour demain ?');
  await page.getByTestId('send').tap();
  await expect(page.getByTestId('file-message')).toHaveCount(1);
  await expect(page.getByTestId('file-message')).toContainText('Et pour demain ?');
  await expect(page.getByTestId('carte-reponse')).toContainText('Bonjour Fuzti');
  await expect(page.getByTestId('model-pill')).toContainText('Approfondi');
  await expect(page.getByTestId('bouton-stop')).toBeVisible();
  await capturer(page, 'stop-file');
});

// Cinquième état, propre au site : une page claire (Bureau ; shell.tsx pose data-fz-clair sur la racine .dz) où
// barres-ios26.css passe les deux barres au verre blanc laiteux, encre sombre (#1d1d1f) et onglet actif #0058B8.
// site-clair.png (pour la colonne iPhone de la parité : 01-onglet-bureau.png si l'artefact iOS l'a).
test('clair', async ({page}) => {
  await ouvrir(page, '/?test&clair');
  await expect(page.locator('.dz')).toHaveAttribute('data-fz-clair', '');
  const onglet = (nom) => page.locator('nav.fz-navbar .fz-navbar-tab', {hasText: nom});
  await expect(onglet('Bureau')).toHaveAttribute('data-on', '');
  await expect(onglet('Bureau')).toHaveCSS('color', 'rgb(0, 88, 184)');
  await expect(onglet('Accueil')).toHaveCSS('color', 'rgb(29, 29, 31)');
  await expect(page.getByLabel('Parle à Fuzti', {exact: true})).toHaveCSS('color', 'rgb(29, 29, 31)');
  await capturer(page, 'clair');
});

// Le Bureau (?bureau, src/bureau.tsx), à l'identique de la page native iOS (Bureau.swift) : page claire
// (data-fz-clair), onglet Bureau actif, pas de barre « Parle à Fuzti ». site-bureau.png (haut de page) et
// site-bureau-bas.png (défilé jusqu'en bas : « Mes conversations » et la dernière ligne au-dessus de la barre d'onglets).
async function ouvrirBureau(page) {
  await page.goto('/?bureau');
  await expect(page.locator('nav.fz-navbar')).toBeVisible();
  await expect(page.locator('.dz')).toHaveAttribute('data-fz-clair', '');
  await expect(page.getByRole('heading', {level: 1, name: 'Bureau'})).toBeVisible();
  await expect(page.locator('nav.fz-navbar .fz-navbar-tab', {hasText: 'Bureau'})).toHaveAttribute('data-on', '');
  await expect(page.locator('form.lk-in')).toHaveCount(0);
  await expect(page.getByTestId('bureau-transactions')).toBeVisible();
  await page.evaluate(() => document.fonts?.ready);
  // Les images (illustration, vignettes) sont décodées avant la capture.
  await page.evaluate(() => Promise.all([...document.images].map((i) => (i.complete ? null : new Promise((ok) => { i.onload = i.onerror = () => ok(null); })))));
}

test('bureau', async ({page}) => {
  await ouvrirBureau(page);
  for (const id of ['bureau-illustration', 'bureau-biens', 'bureau-fichiers', 'bureau-creations', 'bureau-favoris']) await expect(page.getByTestId(id)).toBeVisible();
  await capturer(page, 'bureau');
});

test('bureau-bas', async ({page}) => {
  await ouvrirBureau(page);
  await page.getByTestId('bureau').evaluate((e) => e.scrollTo(0, e.scrollHeight));
  await expect(page.getByTestId('bureau-tri')).toBeAttached();
  // La dernière conversation est entièrement au-dessus de la barre d'onglets.
  const derniere = await page.getByTestId('conversation-voyage').boundingBox();
  const barre = await page.locator('nav.fz-navbar').boundingBox();
  expect(derniere && barre && derniere.y + derniere.height <= barre.y + 1).toBeTruthy();
  await capturer(page, 'bureau-bas');
});
