------------------------------ MODULE Offline ------------------------------
(***************************************************************************)
(* How a browser keeps the web app to start it without a network, and      *)
(* replaces it with a newer build. The worker is worker.ts, and the        *)
(* browser decides when it installs and activates.                         *)
(*                                                                         *)
(* Left out: going back to an older build on the server, a browser that    *)
(* clears its storage, pages from before the first worker, and a tab that  *)
(* is still loading its files while another one restarts.                  *)
(***************************************************************************)
EXTENDS Naturals

\* The server gets the builds 1..Newest.
CONSTANT Newest

\* The tabs that can show the app at the same time.
CONSTANT Tabs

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

\* The build that each tab runs, or None when it is closed.
VARIABLE pages

\* The tabs where the person accepted to restart, until they reload.
VARIABLE restarting

vars ==
  << released,
     active,
     waiting,
     installing,
     downloaded,
     names,
     caches,
     pages,
     restarting
  >>

None == 0
Builds == 1 .. Newest
Files == { "page", "code" }

TypeOK ==
  /\ released \in Builds
  /\ { active, waiting, installing } \subseteq 0 .. Newest
  /\ downloaded \in [Files -> 0 .. Newest]
  /\ names \subseteq Builds
  /\ caches \in [Builds -> SUBSET Builds]
  /\ pages \in [Tabs -> 0 .. Newest]
  /\ restarting \subseteq Tabs

Init ==
  /\ released = 1
  /\ active = None /\ waiting = None /\ installing = None
  /\ downloaded = [file \in Files |-> None]
  /\ names = {}
  /\ caches = [build \in Builds |-> {}]
  /\ pages = [tab \in Tabs |-> None]
  /\ restarting = {}

Release ==
  /\ released < Newest
  /\ released' = released + 1
  /\ UNCHANGED << active,
        waiting,
        installing,
        downloaded,
        names,
        caches,
        pages,
        restarting
     >>

\* The browser looks for another worker when the app is opened.
StartInstall ==
  /\ installing = None
  /\ released \notin { active, waiting }
  /\ installing' = released
  /\ names' = names \union { released }
  /\ downloaded' = [file \in Files |-> None]
  /\ UNCHANGED << released, active, waiting, caches, pages, restarting >>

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
        pages,
        restarting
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
        pages,
        restarting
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
  /\ UNCHANGED << released, active, downloaded, names, pages, restarting >>

IsOpen(tab) == pages[tab] /= None

ActivateWaiting ==
  /\ active' = waiting
  /\ waiting' = None
  /\ names' = {build \in names: build >= waiting}
  /\ caches' =
       [build \in Builds |-> IF build < waiting THEN {} ELSE caches[build]
       ]
  /\ UNCHANGED << released, installing, downloaded >>

\* It can happen while the next worker installs.
Activate ==
  /\ waiting /= None
  /\ \A tab \in Tabs: ~IsOpen(tab)
  /\ ActivateWaiting
  /\ UNCHANGED << pages, restarting >>

workers ==
  << released, active, waiting, installing, downloaded, names, caches >>

Open(tab) ==
  /\ ~IsOpen(tab)
  /\ active /= None
  /\ pages' = [pages EXCEPT ![tab] = active]
  /\ UNCHANGED << workers, restarting >>

Close(tab) ==
  /\ IsOpen(tab)
  /\ pages' = [pages EXCEPT ![tab] = None]
  /\ restarting' = restarting \ { tab }
  /\ UNCHANGED workers

\* The browser itself is closed, with every tab.
Quit ==
  /\ \E tab \in Tabs: IsOpen(tab)
  /\ pages' = [tab \in Tabs |-> None]
  /\ restarting' = {}
  /\ UNCHANGED workers

\* Another tab may have restarted since this one was told. Nothing waits then.
AcceptRestart(tab) ==
  /\ IsOpen(tab)
  /\ tab \notin restarting
  /\ waiting /= None \/ pages[tab] /= active
  /\ restarting' = restarting \union { tab }
  /\ IF waiting /= None THEN ActivateWaiting ELSE UNCHANGED workers
  /\ UNCHANGED pages

Reload(tab) ==
  /\ tab \in restarting
  /\ pages' = [pages EXCEPT ![tab] = active]
  /\ restarting' = restarting \ { tab }
  /\ UNCHANGED workers

Next ==
  \/ Release
  \/ StartInstall
  \/ \E file \in Files: Download(file)
  \/ RefuseFile
  \/ FailInstall
  \/ FinishInstall
  \/ Activate
  \/ Quit
  \/ \E tab \in Tabs: Open(tab)
  \/ \E tab \in Tabs: Close(tab)
  \/ \E tab \in Tabs: AcceptRestart(tab)
  \/ \E tab \in Tabs: Reload(tab)

\* The app is closed in every tab now and then.
Spec ==
  /\ Init
  /\ [][Next]_vars
  /\ WF_vars(StartInstall)
  /\ \A file \in Files: WF_vars(Download(file))
  /\ WF_vars(RefuseFile)
  /\ WF_vars(FinishInstall)
  /\ SF_vars(Activate)
  /\ WF_vars(Quit)

---------------------------------------------------------------------------

WhatRunsIsKept ==
  \A build \in { active, waiting } \ { None }: caches[build] = { build }

NeverMixesBuilds == \A build \in Builds: caches[build] \subseteq { build }

NeverChangesUnderAnOpenTab ==
  [][\A tab \in Tabs:
    IsOpen(tab) /\ pages'[tab] \notin { None, pages[tab] } => tab \in restarting]_vars

RestartsWithANewerBuild ==
  [][\A tab \in Tabs: Reload(tab) => pages'[tab] > pages[tab]]_vars

NeverGoesBack == [][active' >= active]_vars

\* Unless the network keeps failing.
GetsTheNewestBuild ==
  []<>( released = Newest ) =>
    <>[]( active = Newest ) \/ []<><<FailInstall>>_vars

=============================================================================
