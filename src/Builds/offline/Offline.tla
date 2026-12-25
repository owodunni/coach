------------------------------ MODULE Offline ------------------------------
(***************************************************************************)
(* How a browser keeps the web app to start it without a network, and      *)
(* replaces it with a newer build. The worker is worker.ts, and the        *)
(* browser decides when it installs and activates.                         *)
(*                                                                         *)
(* Left out: going back to an older build on the server, a browser that    *)
(* clears its storage, and pages from before the first worker.             *)
(***************************************************************************)
EXTENDS Naturals

\* The server gets the builds 1..Newest.
CONSTANT Newest

\* The build on the server.
VARIABLE released

\* The build of each worker, or None.
VARIABLES active, waiting, installing

\* The builds that the two files came from which the installing worker has so far.
VARIABLE downloaded

\* The numbers in the names of the caches there are.
VARIABLE names

\* The builds whose files are in each cache.
VARIABLE caches

\* Whether the app is open. It then shows the active build.
VARIABLE isOpen

vars ==
  << released, active, waiting, installing, downloaded, names, caches, isOpen >>

None == 0
Builds == 1 .. Newest
Files == { "page", "code" }

TypeOK ==
  /\ released \in Builds
  /\ { active, waiting, installing } \subseteq 0 .. Newest
  /\ downloaded \in [Files -> 0 .. Newest]
  /\ names \subseteq Builds
  /\ caches \in [Builds -> SUBSET Builds]
  /\ isOpen \in BOOLEAN

Init ==
  /\ released = 1
  /\ active = None /\ waiting = None /\ installing = None
  /\ downloaded = [file \in Files |-> None]
  /\ names = {}
  /\ caches = [build \in Builds |-> {}]
  /\ isOpen = FALSE

Release ==
  /\ released < Newest
  /\ released' = released + 1
  /\ UNCHANGED << active,
        waiting,
        installing,
        downloaded,
        names,
        caches,
        isOpen
     >>

\* The browser looks for another worker when the app is opened.
StartInstall ==
  /\ installing = None
  /\ released \notin { active, waiting }
  /\ installing' = released
  /\ names' = names \union { released }
  /\ downloaded' = [file \in Files |-> None]
  /\ UNCHANGED << released, active, waiting, caches, isOpen >>

\* A file comes from whichever build is on the server by now.
Download(file) ==
  /\ installing /= None
  /\ downloaded[file] = None
  /\ downloaded' = [downloaded EXCEPT ![file] = released]
  /\ UNCHANGED << released,
        active,
        waiting,
        installing,
        names,
        caches,
        isOpen
     >>

\* The network fails, or the browser stops the worker.
FailInstall ==
  /\ installing /= None
  /\ installing' = None
  /\ UNCHANGED << released,
        active,
        waiting,
        downloaded,
        names,
        caches,
        isOpen
     >>

\* The hash of a file is wrong, because it is from another build.
RefuseFile ==
  /\ \E file \in Files: downloaded[file] \notin { None, installing }
  /\ FailInstall

\* Files put in a cache that was deleted since are lost. A worker that was already
\* waiting never runs.
FinishInstall ==
  /\ installing /= None
  /\ \A file \in Files: downloaded[file] = installing
  /\ caches' =
       [caches EXCEPT
       ![installing] =
       IF installing \in names THEN {downloaded[file]: file \in Files} ELSE {}]
  /\ waiting' = installing
  /\ installing' = None
  /\ UNCHANGED << released, active, downloaded, names, isOpen >>

\* It can happen while the next worker installs.
Activate ==
  /\ waiting /= None
  /\ ~isOpen
  /\ active' = waiting
  /\ waiting' = None
  /\ names' = {build \in names: build >= waiting}
  /\ caches' =
       [build \in Builds |-> IF build < waiting THEN {} ELSE caches[build]
       ]
  /\ UNCHANGED << released, installing, downloaded, isOpen >>

Open ==
  /\ ~isOpen
  /\ active /= None
  /\ isOpen' = TRUE
  /\ UNCHANGED << released,
        active,
        waiting,
        installing,
        downloaded,
        names,
        caches
     >>

Close ==
  /\ isOpen
  /\ isOpen' = FALSE
  /\ UNCHANGED << released,
        active,
        waiting,
        installing,
        downloaded,
        names,
        caches
     >>

Next ==
  \/ Release
  \/ StartInstall
  \/ \E file \in Files: Download(file)
  \/ RefuseFile
  \/ FailInstall
  \/ FinishInstall
  \/ Activate
  \/ Open
  \/ Close

\* The app is closed now and then.
Spec ==
  /\ Init
  /\ [][Next]_vars
  /\ WF_vars(StartInstall)
  /\ \A file \in Files: WF_vars(Download(file))
  /\ WF_vars(RefuseFile)
  /\ WF_vars(FinishInstall)
  /\ SF_vars(Activate)
  /\ WF_vars(Close)

---------------------------------------------------------------------------

WhatRunsIsKept ==
  \A build \in { active, waiting } \ { None }: caches[build] = { build }

NeverMixesBuilds == \A build \in Builds: caches[build] \subseteq { build }

NeverChangesUnderAnOpenApp == [][isOpen => active' = active]_vars

NeverGoesBack == [][active' >= active]_vars

\* Unless the network keeps failing.
GetsTheNewestBuild ==
  []<>( released = Newest ) =>
    <>[]( active = Newest ) \/ []<><<FailInstall>>_vars

=============================================================================
