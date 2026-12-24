------------------------------ MODULE Updates ------------------------------
(***************************************************************************)
(* How Coach replaces its web app, and goes back from one that does not    *)
(* start. The files and the commands are those of src-tauri/src/builds.rs, *)
(* and the page is src/Builds/updates.ts.                                  *)
(*                                                                         *)
(* Left out: signatures, NATIVE_API_VERSION, new APKs, and the debug APK,  *)
(* which asks before it updates.                                           *)
(***************************************************************************)
EXTENDS Naturals

CONSTANTS
    Newest,   \* Main releases the builds 1..Newest. The APK has build 0.
    Hurried   \* Whether someone acts before a page has confirmed its start.

VARIABLES
    broken,     \* the builds that do not start
    released,   \* the newest build on the server
    candidate, starting, current, failed,   \* the files; None when missing
    installed,  \* Builds.installed in Rust: the build behind any preview
    preview,    \* whether Builds.preview is set
    page,       \* what the WebView shows, which lags behind Rust
    seenStuck   \* the builds that got stuck; only the properties use it

vars == <<broken, released, candidate, starting, current, failed,
          installed, preview, page, seenStuck>>
files == <<candidate, starting, current, failed>>

None == 0
Builds == 1..Newest
Max(S) == CHOOSE x \in S : \A y \in S : x >= y
NewestSeen == Max({candidate, starting, current, failed, 0})

\* "reloading" is a page that asked to be replaced, but still runs.
States == {"closed", "loading", "started", "stuck", "reloading"}
Closed == [state |-> "closed", ofPreview |-> FALSE, confirmed |-> FALSE]
Loading(ofPreview) ==
    [state |-> "loading", ofPreview |-> ofPreview, confirmed |-> FALSE]

TypeOK ==
    /\ broken \subseteq Builds
    /\ released \in 0..Newest
    /\ {candidate, starting, current, failed, installed} \subseteq 0..Newest
    /\ preview \in BOOLEAN
    /\ seenStuck \subseteq Builds
    /\ page \in [state : States, ofPreview : BOOLEAN, confirmed : BOOLEAN]

Init ==
    /\ broken \in SUBSET Builds
    /\ released = 0
    /\ candidate = None /\ starting = None /\ current = None /\ failed = None
    /\ installed = None
    /\ preview = FALSE
    /\ page = Closed
    /\ seenStuck = {}

---------------------------------------------------------------------------
(* The commands in Rust. Each holds the lock, so each is one step.         *)

ShowInstalled ==
    /\ preview' = FALSE
    /\ failed' = IF starting # None THEN starting ELSE failed
    /\ starting' = candidate
    /\ candidate' = None
    /\ installed' = IF candidate # None THEN candidate ELSE current
    /\ UNCHANGED current

ConfirmStarted ==
    IF preview \/ starting = None
    THEN UNCHANGED files
    ELSE /\ current' = starting
         /\ starting' = None
         /\ UNCHANGED <<candidate, failed>>

---------------------------------------------------------------------------
(* What happens.                                                           *)

Settled == page.state = "stuck" \/ (page.state = "started" /\ page.confirmed)
MayAct == Settled \/ (Hurried /\ page.state # "closed")
\* updates.ts listens for links and taps before it confirms.
Listening == page.state \in {"started", "reloading"}

Release ==
    /\ released < Newest
    /\ released' = released + 1
    /\ UNCHANGED <<broken, files, installed, preview, page, seenStuck>>

Open ==
    /\ page = Closed
    /\ ShowInstalled
    /\ page' = Loading(FALSE)
    /\ UNCHANGED <<broken, released, seenStuck>>

\* By the person, by Android, or by a crash.
Close ==
    /\ MayAct
    /\ page' = Closed
    /\ UNCHANGED <<broken, released, files, installed, preview, seenStuck>>

Load ==
    /\ page.state = "loading"
    /\ IF ~page.ofPreview /\ installed \in broken
       THEN /\ page' = [page EXCEPT !.state = "stuck"]
            /\ seenStuck' = seenStuck \cup {installed}
       ELSE /\ page' = [page EXCEPT !.state = "started"]
            /\ UNCHANGED seenStuck
    /\ UNCHANGED <<broken, released, files, installed, preview>>

\* Also by a page that asked for a reload before it got this far.
Confirm ==
    /\ Listening /\ ~page.confirmed
    /\ ConfirmStarted
    /\ page' = [page EXCEPT !.confirmed = TRUE]
    /\ UNCHANGED <<broken, released, installed, preview, seenStuck>>

Reload ==
    /\ page.state = "reloading"
    /\ page' = Loading(preview)
    /\ UNCHANGED <<broken, released, files, installed, preview, seenStuck>>

CanDownload ==
    /\ Listening /\ page.confirmed
    /\ ~page.ofPreview
    /\ released > NewestSeen

Download ==
    /\ CanDownload
    /\ candidate' = released
    /\ UNCHANGED <<broken, released, starting, current, failed,
                   installed, preview, page, seenStuck>>

\* The app is closed while it writes the file, which is then unreadable.
DownloadCutOff ==
    /\ CanDownload
    /\ candidate' = None
    /\ page' = Closed
    /\ UNCHANGED <<broken, released, starting, current, failed,
                   installed, preview, seenStuck>>

OpenPreview ==
    /\ MayAct /\ Listening
    /\ preview' = TRUE
    /\ page' = [page EXCEPT !.state = "reloading"]
    /\ UNCHANGED <<broken, released, files, installed, seenStuck>>

LeavePreview ==
    /\ MayAct /\ Listening
    /\ page.ofPreview
    /\ ShowInstalled
    /\ page' = [page EXCEPT !.state = "reloading"]
    /\ UNCHANGED <<broken, released, seenStuck>>

Next ==
    \/ Release \/ Open \/ Close \/ Load \/ Confirm \/ Reload
    \/ Download \/ DownloadCutOff \/ OpenPreview \/ LeavePreview

\* The app is opened and closed again and again, and some download succeeds.
Fairness ==
    /\ WF_vars(Open) /\ WF_vars(Load) /\ WF_vars(Confirm) /\ WF_vars(Reload)
    /\ SF_vars(Close) /\ SF_vars(Download)

Spec == Init /\ [][Next]_vars /\ Fairness

---------------------------------------------------------------------------
(* What must hold.                                                         *)

\* Coach would never start again: a stuck page cannot download the next one.
NeverKeepsABrokenBuild == current \notin broken

NeverGetsStuckTwice ==
    page.state = "loading" /\ ~page.ofPreview => installed \notin seenStuck

OnlyBrokenBuildsFail == failed # None => failed \in broken

NeverGoesBackFromAWorkingBuild == [][current' >= current]_vars

GetsTheNewestBuild ==
    (released = Newest /\ Newest \notin broken) ~> (current = Newest)
=============================================================================
