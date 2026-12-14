export function couperPistes(stream: MediaStream): void { stream.getTracks().forEach((t) => t.stop()); }
export function erreurMicro(_err: unknown): 'refus' | 'absent' { return 'absent'; }
export function surveillerMicro(_stream: MediaStream, _stop: () => void): () => void { return () => undefined; }
