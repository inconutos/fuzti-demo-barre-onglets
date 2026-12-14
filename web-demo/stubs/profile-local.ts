// profile-local.ts : un profil local vide, en français.
export type DemoLang = 'fr' | 'en' | 'wo';
export type Profile = {readonly lang: DemoLang; readonly displayName: string};
export const SERVER_PROFILE: Profile = {lang: 'fr', displayName: ''};
export const readProfile = (): Profile => SERVER_PROFILE;
export const subscribeProfile = (_: () => void) => () => undefined;
