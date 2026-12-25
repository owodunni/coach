import type { Cue, Ports } from "../Main.elm";

interface Tone {
  readonly hertz: number;
  readonly seconds: number;
}

export const tones: Readonly<Record<Cue, Tone>> = {
  countdown: { hertz: 660, seconds: 0.15 },
  go: { hertz: 1320, seconds: 0.7 },
  rest: { hertz: 440, seconds: 0.7 },
  finished: { hertz: 1320, seconds: 1.5 },
};

export function connectSound(ports: Ports): void {
  let context: AudioContext | undefined;

  const wake = (): void => {
    // Refused until a tap, or while the phone is in a call.
    context?.resume().catch(() => undefined);
  };
  const play = (cue: Cue): void => {
    // A tone that waits for the audio to wake would come too late, with others on top.
    if (context?.state === "running") {
      beep(context, tones[cue]);
    } else {
      wake();
    }
  };
  // An iPhone only lets a tap start audio, and cues come from the time. At every tap,
  // because a call or another app may have stopped it.
  document.addEventListener(
    "click",
    () => {
      context ??= new AudioContext();
      wake();
    },
    { capture: true },
  );
  document.addEventListener("visibilitychange", () => {
    if (document.visibilityState === "visible") {
      wake();
    }
  });
  ports.playCue.subscribe(play);
  ports.reachCue.subscribe(play);
}

function beep(context: AudioContext, { hertz, seconds }: Tone): void {
  const oscillator = context.createOscillator();
  const volume = context.createGain();
  const end = context.currentTime + seconds;
  oscillator.frequency.value = hertz;
  volume.gain.value = 0.8;
  // Fading out avoids a click when the tone stops.
  volume.gain.setValueAtTime(0.8, end - 0.05);
  volume.gain.linearRampToValueAtTime(0, end);
  oscillator.connect(volume).connect(context.destination);
  oscillator.start();
  oscillator.stop(end);
}
