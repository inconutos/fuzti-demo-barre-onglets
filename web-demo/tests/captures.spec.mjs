// Les quatre états, comme le test XCUITest iOS (00-accueil, 12-clavier-ouvert, 13a-feuille-configurer,
// 13e-message-en-file), menés par de vraies interactions : site-repos.png, site-clavier.png, site-configurer.png,
// site-stop-file.png dans captures/.
import {test, expect} from '@playwright/test';

const DOSSIER = process.env.FZ_CAPTURES || 'captures';

async function ouvrir(page) {
  await page.goto('/?test');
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

test('stop-file', async ({page}) => {
  await ouvrir(page);
  await clavierEtTexte(page);
  await page.getByTestId('send').tap();
  await expect(page.getByTestId('bouton-stop')).toBeVisible();
  const champ = page.getByLabel('Parle à Fuzti', {exact: true});
  await expect(champ).toBeFocused();
  await champ.pressSequentially('Et pour demain ?');
  await page.getByTestId('send').tap();
  await expect(page.getByTestId('file-message')).toHaveCount(1);
  await expect(page.getByTestId('bouton-stop')).toBeVisible();
  await capturer(page, 'stop-file');
});
