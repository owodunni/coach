------------------------------ MODULE Results ------------------------------
(***************************************************************************)
(* How the results of your blocks are saved while you train. The results   *)
(* are those of src/Workouts/Results.elm, Clock.Page says when there is    *)
(* more to save, Main asks for it, and src/Library/storage.ts writes one   *)
(* file after the other.                                                   *)
(*                                                                         *)
(* Left out: what is in a result, and a second tab of the web app. Each    *)
(* tab saves all the results it knows, so the last one wins, as with       *)
(* everything else that the app saves.                                     *)
(***************************************************************************)
EXTENDS Naturals, Sequences

\* The blocks you do are 1..Blocks, one after the other.
CONSTANT Blocks

\* How often there is more to save of one block: a round, a pause, a load.
CONSTANT Changes

\* How much of each block is in the file. 0 is nothing.
VARIABLE saved

\* Whether this version of the app can read the file.
VARIABLE readable

\* The same as saved, in the model of Main.
VARIABLE known

\* What storage.ts still has to write, the oldest first.
VARIABLE waiting

\* The block on the clock, or 0.
VARIABLE onClock

\* The last block that was on it.
VARIABLE lastBlock

VARIABLE open

\* Whether the last write failed, which the app says.
VARIABLE failed

vars == << saved, readable, known, waiting, onClock, lastBlock, open, failed >>

AllBlocks == 1 .. Blocks
Results == [AllBlocks -> 0 .. Changes]
Nothing == [block \in AllBlocks |-> 0]

TypeOK ==
  /\ saved \in Results
  /\ readable \in BOOLEAN
  /\ known \in Results
  /\ waiting \in Seq(Results)
  /\ onClock \in 0 .. Blocks
  /\ lastBlock \in 0 .. Blocks
  /\ open \in BOOLEAN
  /\ failed \in BOOLEAN

Init ==
  /\ saved = Nothing
  /\ readable \in BOOLEAN
  /\ known = Nothing
  /\ waiting = <<>>
  /\ onClock = 0
  /\ lastBlock = 0
  /\ open = TRUE
  /\ failed = FALSE

StartBlock ==
  /\ open
  /\ lastBlock < Blocks
  /\ onClock' = lastBlock + 1
  /\ lastBlock' = lastBlock + 1
  /\ UNCHANGED << saved, readable, known, waiting, open, failed >>

\* It replaces the result that started at the same time.
SaveResult ==
  /\ open
  /\ readable
  /\ onClock # 0
  /\ known[onClock] < Changes
  /\ known' = [known EXCEPT ![onClock] = @ + 1]
  /\ waiting' = Append(waiting, known')
  /\ UNCHANGED << saved, readable, onClock, lastBlock, open, failed >>

Write ==
  /\ open
  /\ waiting # <<>>
  /\ saved' = Head(waiting)
  /\ waiting' = Tail(waiting)
  /\ failed' = FALSE
  /\ UNCHANGED << readable, known, onClock, lastBlock, open >>

FailToWrite ==
  /\ open
  /\ waiting # <<>>
  /\ waiting' = Tail(waiting)
  /\ failed' = TRUE
  /\ UNCHANGED << saved, readable, known, onClock, lastBlock, open >>

\* At any moment, also by Android.
Close ==
  /\ open
  /\ open' = FALSE
  /\ known' = Nothing
  /\ waiting' = <<>>
  /\ onClock' = 0
  /\ failed' = FALSE
  /\ UNCHANGED << saved, readable, lastBlock >>

Open ==
  /\ ~open
  /\ open' = TRUE
  /\ known' = IF readable THEN saved ELSE Nothing
  /\ UNCHANGED << saved, readable, waiting, onClock, lastBlock, failed >>

Next ==
  \/ StartBlock
  \/ SaveResult
  \/ Write
  \/ FailToWrite
  \/ Close
  \/ Open

Spec == Init /\ [][Next]_vars

\* What was saved of a block stays, and never becomes less.
NothingIsLost == [][\A block \in AllBlocks: saved'[block] >= saved[block]]_vars

\* An older build may not understand it, and a newer one can.
WhatCannotBeReadStays == [][~readable => UNCHANGED saved]_vars

\* Also after a write that failed, once another one succeeds. The app also says so
\* when it cannot read the file.
EverythingIsSavedUnlessTheAppSaysSo ==
  open /\ readable /\ waiting = <<>> /\ ~failed => saved = known
=============================================================================
