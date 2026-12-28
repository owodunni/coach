import type { Ports } from "../Main.elm";

type Tone = Parameters<Parameters<Ports["playTone"]["subscribe"]>[0]>[0];

export function connectSound(ports: Ports): void {
  let context: AudioContext | undefined;

  const wake = (): void => {
    // Refused until a tap, or while the phone is in a call.
    context?.resume().catch(() => undefined);
  };
  const play = (tone: Tone): void => {
    // A tone that waits for the audio to wake would come too late, with others on top.
    if (context?.state === "running") {
      beep(context, tone);
    } else {
      wake();
    }
  };
  // An iPhone only lets a tap start audio. Every tap, because a call may have stopped it.
  document.addEventListener("click", () => {
    context ??= new AudioContext();
    wake();
  });
  document.addEventListener("visibilitychange", wake);
  ports.playTone.subscribe(play);
  ports.reachTone.subscribe(play);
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
