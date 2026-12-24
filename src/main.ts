import { keepUpToDate, tellRunningBuilds } from "./Builds/updates.ts";
import { connectSound } from "./Clock/sound.ts";
import { Elm } from "./Main.elm";
import { connectLook, lookAtStart } from "./Settings/wear.ts";
import "./style.css";

const app = Elm.Main.init({ flags: lookAtStart() });

connectSound(app.ports);
connectLook(app.ports);
keepUpToDate(app.ports);
void tellRunningBuilds(app.ports);
