import { keepUpToDate, tellRunningBuilds } from "./Builds/updates.ts";
import { connectSound } from "./Clock/sound.ts";
import { connectStorage, loadSaved } from "./Library/storage.ts";
import { Elm } from "./Main.elm";
import { connectLook, lookAtStart } from "./Settings/wear.ts";
import "./style.css";

async function start(): Promise<void> {
  const app = Elm.Main.init({
    flags: { look: lookAtStart(), saved: await loadSaved() },
  });

  connectSound(app.ports);
  connectLook(app.ports);
  connectStorage(app.ports);
  keepUpToDate(app.ports);
  await tellRunningBuilds(app.ports);
}

void start();
