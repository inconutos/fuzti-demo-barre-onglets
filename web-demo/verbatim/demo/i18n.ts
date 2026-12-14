/** French is the source; English really switches the app's frame (navigation, Profil, Réglages). Other languages stay in French. */
import {useSyncExternalStore} from 'react';
import {readProfile, subscribeProfile, type DemoLang} from './profile-local.js';
import {useLangHint} from './langue-hint.js';
import {ECRANS_EN} from '../i18n/ecrans-en.js';
import {FINITION_EN} from '../i18n/finition-en.js';
import {QA_E2E_EN} from '../i18n/qa-e2e-en.js';
import {traduireMotif} from '../i18n/motifs-en.js';

const CADRE_EN: Readonly<Record<string, string>> = {
  'Réglages': 'Settings', 'Apparence': 'Appearance', 'Langue': 'Language', 'Notifications': 'Notifications', 'Sécurité': 'Security',
  'Usage': 'Usage', 'Connecteurs': 'Connectors', 'Mes données': 'My data', 'Aide': 'Help', 'À propos': 'About',
  'Thème, arrière-plan, accueil': 'Theme, background, home', 'La langue de l’app': 'The app language', 'Ce qui te prévient, et comment': 'What alerts you, and how',
  'Face ID, appareils, historique': 'Face ID, devices, history', 'Ce que tu utilises chaque jour': 'What you use each day', 'Pas encore disponibles': 'Not available yet',
  'Ce que Fuzti sait, effacer, télécharger': 'What Fuzti knows, erase, download', 'Guides et signaler un problème': 'Guides and report a problem', 'Version et nouveautés': 'Version and what’s new',
  'Thème': 'Theme', 'Arrière-plan': 'Background', 'Accueil': 'Home', 'Vue neutre': 'Neutral view', 'Une ville': 'A city', 'Ma photo': 'My photo',
  'Changer': 'Change', 'Bientôt': 'Soon', 'Chat rapide': 'Quick chat', 'Mode léger': 'Light mode',
  'Chercher une langue': 'Search a language', 'Retour': 'Back', 'Paiements': 'Payments', 'Messages': 'Messages', 'Deal Room': 'Deal Room', 'Offres': 'Offers',
  'Rappels': 'Reminders', 'Nouveautés': 'What’s new', 'Astuces de Fuzti': 'Fuzti’s tips', 'Canaux': 'Channels', 'Heures calmes': 'Quiet hours', 'De': 'From', 'À': 'To',
  'Face ID ou code': 'Face ID or passcode', 'Double vérification': 'Two-step verification', 'Appareils': 'Devices', 'Cet appareil': 'This device',
  'Historique de ce que Fuzti a fait pour toi': 'History of what Fuzti did for you', 'Par jour': 'Per day', 'Par mois': 'Per month',
  'Ce que Fuzti sait de moi': 'What Fuzti knows about me', 'Effacer l’historique': 'Clear history', 'Offres personnalisées': 'Personalised offers',
  'Télécharger mes données': 'Download my data', 'Supprimer mon compte': 'Delete my account', 'Annuler': 'Cancel', 'Version': 'Version',
  'Profil': 'Profile', 'Modifier mon profil': 'Edit my profile', 'Mon abonnement': 'My subscription', 'Inviter un ami': 'Invite a friend', 'Mon Fuzti': 'My Fuzti',
  // Connecteurs (connecteurs-data.ts) : aucun connecteur réel, chaque service dit « Non disponible ».
  'Non disponible': 'Not available',
  'Aucun de ces services n’est relié à Fuzti pour l’instant : Fuzti n’y a pas accès et ils ne s’activent pas ici.': 'None of these services is linked to Fuzti yet: Fuzti has no access to them and they cannot be turned on here.',
  'Lire et préparer tes mails.': 'Read and draft your emails.', 'Voir et créer tes rendez-vous.': 'See and create your appointments.',
  'Retrouver tes documents.': 'Find your documents.', 'Mails et agenda.': 'Email and calendar.', 'Tes fichiers Microsoft.': 'Your Microsoft files.',
  'Les messages de ton équipe.': 'Your team’s messages.', 'Répondre à tes clients.': 'Reply to your customers.', 'Tes notes et tes listes.': 'Your notes and lists.',
  'Tes fichiers.': 'Your files.', 'Ton code.': 'Your code.', 'Tes visuels.': 'Your visuals.',
  'Gmail, Agenda et Drive ne sont pas encore reliés à Fuzti : ils ne s’activent pas ici.': 'Gmail, Calendar and Drive are not linked to Fuzti yet: they cannot be turned on here.',
  // Langue (RD-03) : le wolof est un aperçu non évalué (langue-stable.ts).
  'Aperçu, non évalué': 'Preview, not evaluated',
  'Wolof : aperçu, non évalué. Fuzti peut essayer de te répondre en wolof dans le chat, sans garantie. Les écrans restent en français pour l’instant.': 'Wolof: preview, not evaluated. Fuzti may try to answer you in Wolof in the chat, with no guarantee. The screens stay in French for now.',
  'Cette langue n’est pas encore disponible : l’app reste en français pour l’instant.': 'This language is not available yet: the app stays in French for now.',
  // Profil › Réseaux et Mes IA : aucun branchement réel, « Non disponible » (profil-data.ts, tes-ia.ts).
  'Aucun réseau ne peut encore être relié à Fuzti : rien n’apparaît sur ton profil public.': 'No network can be linked to Fuzti yet: nothing appears on your public profile.',
  'Importer tes conversations demande un assistant relié : ce n’est pas encore disponible.': 'Importing your conversations needs a linked assistant: this is not available yet.',
  'Fuzti Auto est recommandé.': 'Fuzti Auto is recommended.',
  'Elle rejoint ta liste, « Non disponible » tant qu’aucun assistant ne peut être relié.': 'It joins your list, “Not available” until an assistant can be linked.',
  'Se déconnecter': 'Sign out', 'Réseaux': 'Networks', 'Mes assistants': 'My assistants', 'Réseaux et assistants': 'Networks and assistants', '+ Ajouter un assistant': '+ Add an assistant', 'Ajouter un assistant': 'Add an assistant', 'Chercher un assistant': 'Search an assistant', 'Aucun autre assistant pour le moment.': 'No other assistant for now.', 'Voir mon profil public': 'See my public profile',
  // CH-21→26 : les leçons gardées par Fuzti IA, visibles et effaçables dans « Ce que Fuzti sait de moi ».
  'Sur cet appareil, et ce que Fuzti a appris de tes conversations.': 'On this device, and what Fuzti learned from your conversations.',
  'Ce que Fuzti a appris de tes conversations': 'What Fuzti learned from your conversations',
  'Gardé par le service Fuzti IA, seulement quand tu l’as accepté.': 'Kept by the Fuzti AI service, only when you agreed.',
  'Chargement…': 'Loading…', 'Impossible de lire ce que Fuzti a appris pour l’instant.': 'Can’t read what Fuzti learned right now.',
  'Fuzti n’a rien appris de tes conversations.': 'Fuzti hasn’t learned anything from your conversations.',
  'Aucune discussion avec Fuzti IA sur cet appareil pour l’instant. Tes leçons apparaîtront ici après une conversation, si tu l’acceptes.': 'No conversation with Fuzti AI on this device yet. Your lessons will appear here after a conversation, if you agree.',
  'Oublier': 'Forget', 'Oublier cette leçon': 'Forget this lesson', 'Oublier tout ce que Fuzti a appris': 'Forget everything Fuzti learned',
  'Oublier tout ce que Fuzti a appris ?': 'Forget everything Fuzti learned?', 'Confirmer': 'Confirm', 'Oui, oublier': 'Yes, forget',
  'Les leçons gardées par Fuzti IA seront effacées. C’est définitif.': 'The lessons kept by Fuzti AI will be erased. This can’t be undone.',
  'Cette leçon est oubliée.': 'This lesson is forgotten.', 'Fuzti a oublié tout ce qu’il avait appris.': 'Fuzti forgot everything it had learned.',
  'Impossible d’oublier pour l’instant. Réessaie.': 'Can’t forget right now. Try again.',
  // 14/12 : la barre de saisie commune (deux rangées, feuille « Configurer », Stop, file d'attente), comme iOS.
  'Configurer': 'Configure', 'Réinitialiser': 'Reset', 'Terminé': 'Done', 'Vitesse': 'Speed', 'Standard': 'Standard',
  'Usage normal': 'Normal usage', 'Usage accru': 'Higher usage', 'Arrêter la réponse': 'Stop the response',
  'Mettre en file d’attente': 'Add to queue', 'En attente': 'Queued', 'Retirer de la file d’attente': 'Remove from queue',
  'Écris à Fuzti…': 'Write to Fuzti…', 'Continue avec Fuzti…': 'Continue with Fuzti…',
};

/** P22 : le cadre (navigation, Profil, Réglages) et les écrans principaux (src/i18n/ecrans-en.ts). */
const EN: Readonly<Record<string, string>> = {...FINITION_EN, ...QA_E2E_EN, ...ECRANS_EN, ...CADRE_EN};

/** L'anglais d'un texte français : la table exacte d'abord, puis les règles des textes composés (motifs-en.ts). */
function enDe(fr: string): string {
  return EN[fr] ?? traduireMotif(fr, enDe) ?? fr;
}

export function translate(lang: DemoLang, fr: string): string {
  return lang === 'en' ? enDe(fr) : fr;
}

export function useLang(): DemoLang {
  const hint = useLangHint();
  return useSyncExternalStore(subscribeProfile, () => readProfile().lang, () => hint);
}

export function useT(): (fr: string) => string {
  const lang = useLang();
  return (fr: string) => translate(lang, fr);
}
