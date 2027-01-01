// Audio is looked up by a hash of speaker and text: re-run scripts/voices.py after editing any spoken line.
import { duck } from "./audio";
export const key = (who: string, text: string) => {
  let h = 2166136261;
  for (const c of who + "|" + text)
    h = Math.imul(h ^ c.charCodeAt(0), 16777619);
  return (h >>> 0).toString(36);
};
const v = typeof Audio === "undefined" ? null : new Audio();
export const voiceOn = (on: boolean) => {
  if (v) v.muted = !on;
};
export function hush() {
  if (v) {
    v.onended = v.onerror = null;
    v.pause();
  }
  duck(false);
}
export function speak(who: string, text: string, end: () => void = () => {}) {
  hush();
  const data = (window as any).VOICE?.[key(who, text)];
  let once = false;
  const fin = () => {
      if (once) return;
      once = true;
      duck(false);
      end();
    },
    later = () => {
      setTimeout(fin, 2400);
    };
  if (!v || !data) {
    later();
    return;
  }
  v.src = "data:audio/mpeg;base64," + data;
  v.onended = fin;
  v.onerror = later;
  duck(true);
  v.play().catch(later);
}
export const voicePause = (p: boolean) => {
  if (!v?.src) return;
  if (p) v.pause();
  else if (!v.ended && v.onended) v.play().catch(() => {});
};
