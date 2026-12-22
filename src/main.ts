import { connectSound } from "./Clock/sound.ts";
import { Elm } from "./Main.elm";
import "./style.css";

const app = Elm.Main.init();

connectSound(app.ports);
