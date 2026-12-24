------------------------------- MODULE Phone -------------------------------
(***************************************************************************)
(* How the phone follows the clock of the web app, and how a press on its  *)
(* notification comes back. The web app is src/Main.elm, with              *)
(* src/Clock/phone.ts, and the phone is ClockPlugin.kt and ClockService.kt *)
(* in src-tauri/gen/android.                                               *)
(*                                                                         *)
(* Left out: the time, and with it the phone that stops by itself when the *)
(* timeline ends. Also a call of the old page that Tauri still holds when   *)
(* the next page has made its first.                                       *)
(***************************************************************************)
EXTENDS Naturals, Sequences

\* How many calls or presses can be on their way at once.
CONSTANT OnTheirWay

\* The web app, which is closed, loading or running.
VARIABLE page

\* The clock of the web app.
VARIABLE clock

\* The clock that the phone shows, beeps for and stays awake for.
VARIABLE phone

\* What the web app told the phone. phone.ts waits for each call to be done
\* before it makes the next, because Tauri does not promise their order.
VARIABLE calls

\* What was pressed on the notification.
VARIABLE presses

vars == << page, clock, phone, calls, presses >>

Clocks == { "none", "ticking", "paused" }

TypeOK ==
  /\ page \in { "closed", "loading", "running" }
  /\ clock \in Clocks
  /\ phone \in Clocks
  /\ calls \in Seq(Clocks) /\ Len(calls) <= OnTheirWay
  /\ presses \in Seq({ "pause", "resume" }) /\ Len(presses) <= OnTheirWay

Init ==
  /\ page = "closed"
  /\ clock = "none"
  /\ phone = "none"
  /\ calls = <<>>
  /\ presses = <<>>

---------------------------------------------------------------------------

\* The web app.
CanTell == Len(calls) < OnTheirWay

Become(next) ==
  /\ clock' = next
  /\ calls' = IF next = clock THEN calls ELSE Append(calls, next)

Open ==
  /\ page = "closed"
  /\ page' = "loading"
  /\ UNCHANGED << clock, phone, calls, presses >>

\* A new page has no clock, but the phone may still have that of the last one.
Connect ==
  /\ page = "loading" /\ CanTell
  /\ page' = "running"
  /\ calls' = Append(calls, "none")
  /\ UNCHANGED << clock, phone, presses >>

\* The athlete starts, pauses, resumes or stops it, or it is over.
Change ==
  /\ page = "running" /\ CanTell
  /\ \E next \in Clocks: Become(next)
  /\ UNCHANGED << page, phone, presses >>

\* It may have changed since the press.
ReceivePress ==
  /\ page = "running" /\ CanTell
  /\ presses # <<>>
  /\ presses' = Tail(presses)
  /\ Become(CASE Head(presses) = "pause" /\ clock = "ticking" -> "paused"
            [] Head(presses) = "resume" /\ clock = "paused" -> "ticking"
            [] OTHER-> clock)
  /\ UNCHANGED << page, phone >>

\* An update or a preview replaces the page.
Reload ==
  /\ page = "running"
  /\ page' = "loading"
  /\ clock' = "none"
  /\ presses' = <<>>
  /\ UNCHANGED << phone, calls >>

---------------------------------------------------------------------------

\* The phone.
\*
\* A call can arrive after the app was closed. Then nobody could stop the clock.
ReceiveCall ==
  /\ calls # <<>>
  /\ calls' = Tail(calls)
  /\ phone' = IF page = "closed" THEN phone ELSE Head(calls)
  /\ UNCHANGED << page, clock, presses >>

Press ==
  /\ phone # "none" /\ page # "closed"
  /\ Len(presses) < OnTheirWay
  /\ presses' = Append(presses, IF phone = "ticking" THEN "pause" ELSE "resume")
  /\ UNCHANGED << page, clock, phone, calls >>

Close ==
  /\ page # "closed"
  /\ page' = "closed"
  /\ clock' = "none"
  /\ phone' = "none"
  /\ presses' = <<>>
  /\ UNCHANGED calls

Next ==
  \/ Open \/ Connect \/ Change \/ Reload \/ Close
  \/ ReceiveCall \/ Press \/ ReceivePress

Spec == Init /\ [][Next]_vars

---------------------------------------------------------------------------

\* What must hold.
PhoneShowsTheClock == page = "running" /\ calls = <<>> => phone = clock

NoClockWithoutTheApp == page = "closed" => phone = "none"

\* Two presses in a row, or one that comes late, never do the opposite.
APressDoesWhatItSays ==
  [][ReceivePress =>
    clock' = clock \/
      clock' = IF Head(presses) = "pause" THEN "paused" ELSE "ticking"]_vars
=============================================================================
