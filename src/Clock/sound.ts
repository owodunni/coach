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

/** For a browser. On a phone, `phone.ts` leaves the sound to Android. */
export function connectSound(ports: Ports): void {
  // Created at the first cue: browsers keep audio silent until a tap.
  let context: AudioContext | undefined;

  const play = (cue: Cue): void => {
    context ??= new AudioContext();
    // A browser may suspend audio when it goes to the background.
    void context.resume();
    beep(context, tones[cue]);
  };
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
