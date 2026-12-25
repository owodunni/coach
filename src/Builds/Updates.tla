------------------------------ MODULE Updates ------------------------------
(***************************************************************************)
(* How Coach replaces its web app, and goes back from one that does not    *)
(* start. The files and the commands are those of src-tauri/src/builds.rs, *)
(* and the page is src/Builds/updates.ts.                                  *)
(*                                                                         *)
(* Left out: signatures, NATIVE_API_VERSION, new APKs, and the debug APK,  *)
(* which asks before it updates. Also a start that Rust fails to confirm,  *)
(* and Android clearing the cache, where the files are: a broken build may *)
(* then be tried again.                                                    *)
(***************************************************************************)
EXTENDS Naturals

\* Main releases the builds 1..Newest. The APK has build 0.
CONSTANT Newest

\* How often Coach is closed while the same build starts.
CONSTANT EarlyCloses

\* The builds that do not start.
VARIABLE broken

\* The newest build on the server.
VARIABLE released

\* The files, or None.
VARIABLES candidate, starting, current, unfinished, failed

\* Builds.installed in Rust: the build behind any preview.
VARIABLE installed

\* Whether Builds.preview is set.
VARIABLE preview

\* What the WebView shows, which lags behind Rust.
VARIABLE page

\* How often each build was closed while it started.
VARIABLE closedEarly

\* How often each build got stuck. Only for the promises.
VARIABLE timesStuck

startedFiles == << starting, current, unfinished, failed >>
files == << candidate, startedFiles >>
history == << closedEarly, timesStuck >>
vars == << broken, released, files, installed, preview, page, history >>

None == 0
Builds == 1 .. Newest
Max(S) == CHOOSE x \in S: \A y \in S: x >= y
\* Not the unfinished one: it may be downloaded for a second try.
NewestSeen == Max({ candidate, starting, current, failed })

\* "reloading" is a page that asked to be replaced, but still runs.
States == { "closed", "loading", "started", "stuck", "reloading" }
Closed == [ state |-> "closed", ofPreview |-> FALSE, confirmed |-> FALSE ]
Loading(ofPreview) ==
  [ state |-> "loading", ofPreview |-> ofPreview, confirmed |-> FALSE ]

TypeOK ==
  /\ broken \subseteq Builds
  /\ released \in 0 .. Newest
  /\ { candidate, starting, current, unfinished, failed, installed } \subseteq
       0 .. Newest
  /\ preview \in BOOLEAN
  /\ page \in [state:States, ofPreview:BOOLEAN, confirmed:BOOLEAN ]
  /\ closedEarly \in [Builds -> 0 .. EarlyCloses]
  /\ timesStuck \in [Builds -> Nat]

Init ==
  /\ broken \in SUBSET Builds
  /\ released = 0
  /\ candidate = None /\ starting = None /\ current = None
  /\ unfinished = None /\ failed = None
  /\ installed = None
  /\ preview = FALSE
  /\ page = Closed
  /\ closedEarly = [build \in Builds |-> 0]
  /\ timesStuck = [build \in Builds |-> 0]

---------------------------------------------------------------------------

\* The commands in Rust. Each holds the lock, so each is one step.
\*
\* Rust cannot tell a build that got stuck from one that was closed early.
GiveUpOnStarting ==
  IF starting \in { None, unfinished }
  THEN /\ failed' = IF starting = None THEN failed ELSE starting
       /\ UNCHANGED unfinished
  ELSE /\ unfinished' = starting
       /\ UNCHANGED failed

ShowInstalled ==
  /\ preview' = FALSE
  /\ GiveUpOnStarting
  /\ starting' = candidate
  /\ candidate' = None
  /\ installed' = IF candidate # None THEN candidate ELSE current
  /\ UNCHANGED current

ConfirmStarted ==
  IF starting = None
  THEN UNCHANGED files
  ELSE /\ current' = starting
       /\ starting' = None
       /\ UNCHANGED << candidate, unfinished, failed >>

---------------------------------------------------------------------------

\* What happens.
Release ==
  /\ released < Newest
  /\ released' = released + 1
  /\ UNCHANGED << broken, files, installed, preview, page, history >>

Open ==
  /\ page = Closed
  /\ ShowInstalled
  /\ page' = Loading(FALSE)
  /\ UNCHANGED << broken, released, history >>

\* By the person, by Android, or by a crash.
Close ==
  /\ page # Closed
  /\ IF starting # None /\ page.state # "stuck"
     THEN /\ closedEarly[starting] < EarlyCloses
          /\ closedEarly' = [closedEarly EXCEPT ![starting] = @ + 1]
     ELSE UNCHANGED closedEarly
  /\ page' = Closed
  /\ UNCHANGED << broken, released, files, installed, preview, timesStuck >>

Load ==
  /\ page.state = "loading"
  /\ IF ~page.ofPreview /\ installed \in broken
     THEN /\ page' = [page EXCEPT !.state = "stuck"]
          /\ timesStuck' = [timesStuck EXCEPT ![installed] = @ + 1]
     ELSE /\ page' = [page EXCEPT !.state = "started"]
          /\ UNCHANGED timesStuck
  /\ UNCHANGED << broken, released, files, installed, preview, closedEarly >>

Confirm ==
  /\ page.state = "started" /\ ~page.confirmed
  /\ ConfirmStarted
  /\ page' = [page EXCEPT !.confirmed = TRUE]
  /\ UNCHANGED << broken, released, installed, preview, history >>

\* updates.ts lets taps and links wait until the page has confirmed its
\* start, and ignores them once one of them has asked to replace the page.
MayBeReplaced == page.state = "started" /\ page.confirmed

OpenPreview ==
  /\ MayBeReplaced
  /\ preview' = TRUE
  /\ page' = [page EXCEPT !.state = "reloading"]
  /\ UNCHANGED << broken, released, files, installed, history >>

LeavePreview ==
  /\ MayBeReplaced
  /\ page.ofPreview
  /\ ShowInstalled
  /\ page' = [page EXCEPT !.state = "reloading"]
  /\ UNCHANGED << broken, released, history >>

\* The person accepts to restart, instead of waiting for the next start.
Restart ==
  /\ MayBeReplaced
  /\ ~page.ofPreview
  /\ candidate # None
  /\ ShowInstalled
  /\ page' = [page EXCEPT !.state = "reloading"]
  /\ UNCHANGED << broken, released, history >>

Reload ==
  /\ page.state = "reloading"
  /\ page' = Loading(preview)
  /\ UNCHANGED << broken, released, files, installed, preview, history >>

\* A page downloads once, and offers to restart only after that: none is still
\* downloading when its update starts.
CanDownload ==
  /\ page.state \in { "started", "reloading" } /\ page.confirmed
  /\ ~page.ofPreview
  /\ starting = None
  /\ released > NewestSeen

Download ==
  /\ CanDownload
  /\ candidate' = released
  /\ UNCHANGED startedFiles
  /\ UNCHANGED << broken, released, installed, preview, page, history >>

\* The app is closed while it writes the file, which is then unreadable.
DownloadCutOff ==
  /\ CanDownload
  /\ candidate' = None
  /\ page' = Closed
  /\ UNCHANGED startedFiles
  /\ UNCHANGED << broken, released, installed, preview, history >>

Next ==
  \/ Release \/ Open \/ Close \/ Load \/ Confirm \/ Reload
  \/ Download \/ DownloadCutOff \/ OpenPreview \/ LeavePreview \/ Restart

\* Coach is opened and closed again and again. Sometimes it stays open for long
\* enough to confirm its start, and to finish a download.
Fairness ==
  /\ WF_vars(Open) /\ WF_vars(Reload)
  /\ SF_vars(Close) /\ SF_vars(Load) /\ SF_vars(Confirm) /\ SF_vars(Download)

Spec == Init /\ [][Next]_vars /\ Fairness

---------------------------------------------------------------------------

\* What must hold.
\*
\* Coach would never start again: a stuck page cannot download the next one.
NeverKeepsABrokenBuild == current \notin broken

\* A preview that starts would confirm the update that waits behind it.
NothingStartsBehindAPreview == preview => starting = None

NeverGetsStuckThreeTimes == \A build \in Builds: timesStuck[build] <= 2

GoesBackAtTheNextStart ==
  [][Open /\ starting # None => installed' # starting]_vars

OnlyBrokenBuildsFail == failed # None => failed \in broken

NeverGoesBackFromAWorkingBuild == [][current' >= current]_vars

GetsTheNewestBuild ==
  ( released = Newest /\ Newest \notin broken ) ~> ( current = Newest )
=============================================================================
