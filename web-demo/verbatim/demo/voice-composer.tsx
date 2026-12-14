'use client';
import {useEffect, useRef, useState, type FormEvent, type MouseEvent, type PointerEvent} from 'react';
import {PastillesCompletion} from '../personal/agit/pastilles-completion.js';
import {Icon} from '../personal/icons.js';
import {useLang} from './lang-switch.js';
import {AddSheet, LiveButton, LiveVoice, PlusButton} from './chat-plus.js';
import {FileAttente, ModelMenu, ModelPill, RondEnvoi, useBordsBarreOnglets, type MessageEnFile} from './barre-fuzty.js';
import {noteMimeType, startDictation, voiceCopy} from './voice-path.js';
import {BarreVerre} from './barre-vivante.js';
import {couperPistes, erreurMicro, surveillerMicro} from '../voix/liberer-micro.js';

/** Hold this long on the mic for a voice note; a shorter tap starts dictation. */
const HOLD_MS = 450;

/**
 * The single microphone from the Fuzty chat.
 * Short tap: dictation (« Dictée en cours… »), tap again to send.
 * Long press: voice note (« Note vocale en cours… »), release to keep it.
 */
export function VoiceComposer({value, onChange, onSend, onNote, onNotice, onFiles, placeholder, label, history, barre = false, completion = false, sansModele = false, inviteSaisie, enCours = false, onStop, file = [], annulerFile, envoyerFile}: {
  readonly value: string;
  readonly onChange: (value: string) => void;
  readonly onSend: (text: string) => void;
  readonly onNote: (id: string, url: string) => void;
  readonly onNotice: (text: string | null) => void;
  readonly placeholder: string;
  readonly label: string;
  readonly onFiles: (kind: 'Photo' | 'Document', files: FileList | null) => void;
  readonly history?: () => readonly {readonly role: 'user' | 'assistant'; readonly text: string}[];
  /** La barre vivante de l'Accueil (même verre, même rebord aurore, mêmes animations) : le grand chat. */
  readonly barre?: boolean;
  readonly completion?: boolean;
  /** Conversation entre personnes (Messages) : aucun choix de modèle ni de moteur interne dans la barre de saisie. */
  readonly sansModele?: boolean;
  /** 14/12 (grand chat, comme iOS) : l'invite clavier ouvert (« Écris à Fuzti… », « Continue avec Fuzti… »). */
  readonly inviteSaisie?: string;
  /** Une réponse de Fuzti est en cours : champ vide, le rond devient Stop ; un envoi rejoint la file d'attente. */
  readonly enCours?: boolean;
  readonly onStop?: () => void;
  /** La file d'attente (au-dessus de la barre) : les messages envoyés pendant une réponse. */
  readonly file?: readonly MessageEnFile[];
  readonly annulerFile?: (id: string) => void;
  readonly envoyerFile?: (id: string) => void;
}) {
  const lang = useLang();
  const voice = voiceCopy(lang);
  const [mode, setMode] = useState<'idle' | 'dictate' | 'note'>('idle');
  const [plus, setPlus] = useState(false);
  const [models, setModels] = useState(false);
  const [focus, setFocus] = useState(false);
  const inputRef = useRef<HTMLInputElement | null>(null);
  const formRef = useRef<HTMLFormElement | null>(null);
  useBordsBarreOnglets(formRef, barre);
  const [live, setLive] = useState(false);
  const valueRef = useRef(value);
  valueRef.current = value;
  const onChangeRef = useRef(onChange);
  onChangeRef.current = onChange;
  const onSendRef = useRef(onSend);
  onSendRef.current = onSend;
  const onNoteRef = useRef(onNote);
  onNoteRef.current = onNote;
  const onNoticeRef = useRef(onNotice);
  onNoticeRef.current = onNotice;
  const voiceRef = useRef(voice);
  voiceRef.current = voice;
  const langRef = useRef(lang);
  langRef.current = lang;
  const recRef = useRef<MediaRecorder | null>(null);
  const stopDictRef = useRef<(() => void) | null>(null);
  const sendOnEndRef = useRef(false);
  const releasedRef = useRef(false);
  const pressRef = useRef<{timer: number | null; long: boolean}>({timer: null, long: false});
  // Leaving the screen while recording or dictating: the microphone is released and nothing is emitted afterwards.
  const aliveRef = useRef(true);
  useEffect(() => {
    aliveRef.current = true;
    return () => {
      aliveRef.current = false;
      const rec = recRef.current;
      if (rec && rec.state !== 'inactive') { try { rec.stop(); } catch { /* already stopping */ } }
      stopDictRef.current?.();
    };
  }, []);

  const sendNow = () => {
    const t = valueRef.current.trim();
    if (!t) return;
    valueRef.current = '';
    onChangeRef.current('');
    onSendRef.current(t);
  };
  const startDictate = () => {
    sendOnEndRef.current = false;
    const stop = startDictation(langRef.current, (heard) => {
      const prev = valueRef.current;
      const next = prev ? prev + ' ' + heard : heard;
      valueRef.current = next;
      onChangeRef.current(next);
    }, () => onNoticeRef.current(voiceRef.current.dictationMissing), () => {
      stopDictRef.current = null;
      setMode('idle');
      if (sendOnEndRef.current) { sendOnEndRef.current = false; sendNow(); }
    });
    if (!stop) return;
    stopDictRef.current = stop;
    setMode('dictate');
    onNoticeRef.current(null);
  };
  const finishDictate = () => {
    sendOnEndRef.current = true;
    const stop = stopDictRef.current;
    if (stop) { stop(); return; }
    sendOnEndRef.current = false;
    setMode('idle');
    sendNow();
  };
  const startNote = async () => {
    releasedRef.current = false;
    if (!navigator.mediaDevices?.getUserMedia || typeof MediaRecorder === 'undefined') { setMode('idle'); onNoticeRef.current(voiceRef.current.micMissing); return; }
    let pris: MediaStream | null = null;
    let unwatch: (() => void) | null = null;
    try {
      const stream = await navigator.mediaDevices.getUserMedia({audio: true});
      pris = stream;
      if (!aliveRef.current) { couperPistes(stream); return; }
      const rec = new MediaRecorder(stream);
      const chunks: Blob[] = [];
      // Audit iOS F7 : pagehide, page cachée ou piste coupée : l'enregistrement s'arrête et onstop libère les pistes.
      unwatch = surveillerMicro(stream, () => { if (rec.state !== 'inactive') { try { rec.stop(); } catch { couperPistes(stream); } } else couperPistes(stream); });
      rec.ondataavailable = (event) => { if (event.data.size) chunks.push(event.data); };
      rec.onstop = () => {
        unwatch?.();
        couperPistes(stream);
        recRef.current = null;
        if (!aliveRef.current) return;
        setMode('idle');
        // iOS Safari records audio/mp4 and cannot play WebM: never label the note « audio/webm » by default (remarque 24).
        const type = noteMimeType(rec.mimeType, (candidate) => typeof MediaRecorder.isTypeSupported === 'function' && MediaRecorder.isTypeSupported(candidate));
        const blob = new Blob(chunks, type ? {type} : undefined);
        if (blob.size === 0) { onNoticeRef.current(voiceRef.current.micMissing); return; }
        onNoteRef.current(Date.now().toString(36), URL.createObjectURL(blob));
      };
      recRef.current = rec;
      rec.start();
      onNoticeRef.current(null);
      if (releasedRef.current) rec.stop();
    } catch (err) {
      // Échec après l'ouverture du micro : il est rendu tout de suite.
      unwatch?.();
      if (pris) { couperPistes(pris); recRef.current = null; }
      if (!aliveRef.current) return;
      setMode('idle');
      // Audit iOS F8 : un refus se règle dans les réglages du téléphone ; une absence ou une panne, non.
      onNoticeRef.current(erreurMicro(err) === 'refus' ? voiceRef.current.micDenied : voiceRef.current.micMissing);
    }
  };
  const stopNote = () => {
    releasedRef.current = true;
    const rec = recRef.current;
    if (rec && rec.state !== 'inactive') rec.stop();
  };
  const clearPress = () => { const p = pressRef.current; if (p.timer !== null) { window.clearTimeout(p.timer); p.timer = null; } };
  const onMicDown = (e: PointerEvent<HTMLButtonElement>) => {
    if (e.pointerType === 'mouse' && e.button !== 0) return;
    e.preventDefault();
    try { e.currentTarget.setPointerCapture(e.pointerId); } catch { /* older browsers */ }
    const p = pressRef.current;
    p.long = false;
    clearPress();
    if (mode !== 'idle') return;
    p.timer = window.setTimeout(() => { p.timer = null; p.long = true; setMode('note'); void startNote(); }, HOLD_MS);
  };
  const onMicUp = () => {
    const p = pressRef.current;
    clearPress();
    if (p.long) { p.long = false; stopNote(); return; }
    if (mode === 'dictate') finishDictate();
    else if (mode === 'idle') startDictate();
  };
  const onMicCancel = () => {
    const p = pressRef.current;
    clearPress();
    if (p.long) { p.long = false; stopNote(); }
  };
  const onMicKey = (e: MouseEvent<HTMLButtonElement>) => {
    if (e.detail !== 0) return;
    if (mode === 'dictate') finishDictate();
    else if (mode === 'idle') startDictate();
  };
  const send = (e: FormEvent) => { e.preventDefault(); sendNow(); };
  const deploye = barre && (focus || models) && mode === 'idle';
  return <>
    {barre ? <FileAttente file={file} enCours={enCours} annuler={(id) => annulerFile?.(id)} envoyerMaintenant={(id) => envoyerFile?.(id)} /> : null}
    <form ref={formRef} className={'lk-in' + (barre ? ' fz-barre' : '')} onSubmit={send} data-testid={barre ? 'gc-barre' : undefined} data-voice={barre && (mode !== 'idle' || live) ? 'on' : undefined} data-deploye={deploye ? 'oui' : undefined}>
      {/* 06/11 (Fuzty Liquid Navigation): the « dalle » shape, calm lower edge — the only light at the bottom is the tab
          bar's drop, which follows the active tab. */}
      {barre ? <BarreVerre voice={mode !== 'idle' || live} forme="dalle" /> : null}
      <PlusButton onOpen={() => { setModels(false); setPlus(true); }} />
      {mode === 'idle' && !sansModele ? <ModelPill open={models} onToggle={() => setModels((o) => !o)} /> : null}
      <div className={'lk-field' + (mode !== 'idle' ? ' lk-field-live' : '')}>
        <input ref={inputRef} value={value} onChange={(e) => onChange(e.target.value)} onFocus={() => setFocus(true)} onBlur={() => setFocus(false)} placeholder={mode === 'idle' ? (deploye && inviteSaisie ? inviteSaisie : placeholder) : ''} aria-label={label} />
        {mode !== 'idle' && <span className={'lk-live' + (value ? ' lk-live-off' : '')} role="status" data-testid="voice-status"><i />{mode === 'dictate' ? voice.dictating : voice.noting}</span>}
      </div>
      {/* Grand chat (comme iOS) : le micro reste, le rond d'envoi (flèche cyan) ou Stop est à sa droite. */}
      {barre
        ? <>
          <button type="button" className={'lk-mic' + (mode !== 'idle' ? ' lk-mic-on' : '')} data-testid="voice-mic" data-mode={mode} aria-pressed={mode !== 'idle'} aria-label={mode === 'dictate' ? voice.dictateSend : mode === 'note' ? voice.noting : voice.mic} onPointerDown={onMicDown} onPointerUp={onMicUp} onPointerCancel={onMicCancel} onClick={onMicKey} onContextMenu={(e) => e.preventDefault()}><Icon name="mic" size={20} stroke={2.2} /></button>
          {mode === 'idle' ? <RondEnvoi tape={value.trim().length > 0} enCours={enCours} submit testId="send" {...(onStop ? {onStop} : {})} /> : null}
          {mode === 'idle' ? <LiveButton face onOpen={() => setLive(true)} /> : null}
        </>
        : value && mode === 'idle'
        ? <button className="cp-live cp-send" data-testid="send" aria-label="Envoyer" type="submit"><Icon name="send" size={18} stroke={2.2} /></button>
        : <>
          <button type="button" className={'lk-mic' + (mode !== 'idle' ? ' lk-mic-on' : '')} data-testid="voice-mic" data-mode={mode} aria-pressed={mode !== 'idle'} aria-label={mode === 'dictate' ? voice.dictateSend : mode === 'note' ? voice.noting : voice.mic} onPointerDown={onMicDown} onPointerUp={onMicUp} onPointerCancel={onMicCancel} onClick={onMicKey} onContextMenu={(e) => e.preventDefault()}><Icon name="mic" size={20} stroke={2.2} /></button>
          {mode === 'idle' ? <LiveButton face={barre} onOpen={() => setLive(true)} /> : null}
        </>}
      {completion && mode === 'idle' && <PastillesCompletion saisie={value} envoyer={(texte) => {
        valueRef.current = texte;
        sendNow();
      }} />}
    </form>
    {sansModele ? null : <ModelMenu open={models} onClose={() => setModels(false)} onDone={() => inputRef.current?.focus()} />}
    <AddSheet open={plus} onClose={() => setPlus(false)} onFiles={onFiles} onNotice={(text) => onNotice(text)} />
    <LiveVoice open={live} onClose={() => setLive(false)} {...(history ? {history} : {})} />
  </>;
}
