------------------------------- MODULE Phone -------------------------------
(***************************************************************************)
(* How the phone follows the clock of the web app, and how a press on its  *)
(* notification comes back. The web app is src/Main.elm, with              *)
(* src/Clock/phone.ts, and the phone is ClockPlugin.kt and ClockService.kt *)
(* in src-tauri/gen/android.                                               *)
(*                                                                         *)
(* Left out: the time, and with it the phone that stops by itself when the *)
(* timeline ends, and the rounds that the clock ends. Both sides know      *)
(* those beforehand, and the web app catches up to a press before it looks *)
(* which round it was for. Also a call of the old page that Tauri still    *)
(* holds when the next page has made its first.                            *)
(***************************************************************************)
EXTENDS Naturals, Sequences

\* How many calls or presses can be on their way at once.
CONSTANT OnTheirWay

\* How many rounds the athlete can end.
CONSTANT Rounds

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

\* A clock shows its round, and with it the button that ends that round.
NoClock == [ state |-> "none", round |-> 0 ]

Clocks == { NoClock } \cup [state:{ "ticking", "paused" }, round:1 .. Rounds ]

\* A press names the round that the notification showed.
Names == { "pause", "resume", "roundDone" }

TypeOK ==
  /\ page \in { "closed", "loading", "running" }
  /\ clock \in Clocks
  /\ phone \in Clocks
  /\ calls \in Seq(Clocks) /\ Len(calls) <= OnTheirWay
  /\ presses \in Seq([name:Names, round:1 .. Rounds ]) /\
       Len(presses) <= OnTheirWay

Init ==
  /\ page = "closed"
  /\ clock = NoClock
  /\ phone = NoClock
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
  /\ calls' = Append(calls, NoClock)
  /\ UNCHANGED << clock, phone, presses >>

\* The athlete starts, pauses, resumes or stops it, or ends a round, or it is over.
Change ==
  /\ page = "running" /\ CanTell
  /\ \E next \in Clocks: Become(next)
  /\ UNCHANGED << page, phone, presses >>

\* The last round ends the clock.
After(press) ==
  CASE press.name = "pause" /\ clock.state = "ticking" ->
  [clock EXCEPT !.state = "paused"]
  [] press.name = "resume" /\ clock.state = "paused" ->
  [clock EXCEPT !.state = "ticking"]
  [] press.name = "roundDone" /\ clock.state = "ticking" /\
    clock.round = press.round ->
  IF clock.round = Rounds THEN NoClock ELSE [clock EXCEPT !.round = @ + 1]
  [] OTHER-> clock

\* It may have changed since the press.
ReceivePress ==
  /\ page = "running" /\ CanTell
  /\ presses # <<>>
  /\ presses' = Tail(presses)
  /\ Become(After(Head(presses)))
  /\ UNCHANGED << page, phone >>

\* An update or a preview replaces the page.
Reload ==
  /\ page = "running"
  /\ page' = "loading"
  /\ clock' = NoClock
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
  /\ phone # NoClock /\ page # "closed"
  /\ Len(presses) < OnTheirWay
  /\ \E name \in
       IF phone.state = "ticking"
         THEN { "pause", "roundDone" }
         ELSE { "resume" }:
       presses' = Append(presses, [ name |-> name, round |-> phone.round ])
  /\ UNCHANGED << page, clock, phone, calls >>

Close ==
  /\ page # "closed"
  /\ page' = "closed"
  /\ clock' = NoClock
  /\ phone' = NoClock
  /\ presses' = <<>>
  /\ UNCHANGED calls

Next ==
  \/ Open \/ Connect \/ Change \/ Reload \/ Close
  \/ ReceiveCall \/ Press \/ ReceivePress

Spec == Init /\ [][Next]_vars

---------------------------------------------------------------------------

\* What must hold.
PhoneShowsTheClock == page = "running" /\ calls = <<>> => phone = clock

NoClockWithoutTheApp == page = "closed" => phone = NoClock

\* Two presses in a row, or one that comes late, never do the opposite or end another round.
APressDoesWhatItSays ==
  [][ReceivePress =>
    clock' = clock \/
      LET press == Head(presses)
      IN CASE press.name = "pause" -> clock' = [clock EXCEPT !.state = "paused"]
         [] press.name = "resume" -> clock' = [clock EXCEPT !.state = "ticking"]
         [] press.name = "roundDone" ->
         clock.round = press.round /\
           clock' \in { NoClock, [clock EXCEPT !.round = @ + 1] }]_vars
=============================================================================
