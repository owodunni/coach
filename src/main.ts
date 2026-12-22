import { connectBackend } from "./backend.ts";
import { Elm } from "./Main.elm";
import "./style.css";

const app = Elm.Main.init({ node: document.getElementById("app") });

connectBackend(app.ports);
