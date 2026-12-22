import { connectBackend } from "./backend.ts";
import { Elm } from "./Main.elm";
import { connectSound } from "./sound.ts";
import "./style.css";

const app = Elm.Main.init();

connectBackend(app.ports);
connectSound(app.ports);
