import { keepForOffline } from "./Builds/offline.ts";
import { keepUpToDate, tellRunningBuilds } from "./Builds/updates.ts";
import { followVideos } from "./Clock/followAlong.ts";
import { defineFloats } from "./UI/floats.ts";
import { connectPhone, isOnPhone } from "./Clock/phone.ts";
import { keepScreenOn } from "./Clock/screen.ts";
import { connectSound } from "./Clock/sound.ts";
import { connectStorage, loadSaved } from "./Library/storage.ts";
import { Elm } from "./Main.elm";
import { defineHoldsPlace } from "./Preferences/holdPlace.ts";
import { colourBars, connectLook, lookAtStart } from "./Settings/wear.ts";
import "./style.css";
import { behaveLikeIos } from "./UI/ios.ts";
import { tellNearEnd } from "./UI/nearEnd.ts";
import { defineSearchBar } from "./UI/searchBar.ts";
import { defineSwipeAway } from "./UI/swipeAway.ts";

async function start(): Promise<void> {
  tellNearEnd();
  followVideos();
  defineFloats();
  defineSearchBar();
  defineHoldsPlace();
  defineSwipeAway();
  const app = Elm.Main.init({
    flags: {
      look: lookAtStart(),
      saved: await loadSaved(),
      window: { width: window.innerWidth, height: window.innerHeight },
    },
  });

  if (isOnPhone) {
    connectPhone(app.ports);
  } else {
    connectSound(app.ports);
    keepScreenOn(app.ports);
  }
  behaveLikeIos();
  connectLook(app.ports);
  if (isOnPhone) {
    colourBars(app.ports);
  }
  connectStorage(app.ports);
  keepUpToDate(app.ports);
  keepForOffline(app.ports);
  await tellRunningBuilds(app.ports);
}

void start();
