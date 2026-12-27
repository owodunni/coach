-------------------------------- MODULE Sync --------------------------------
(***************************************************************************)
(* How the app keeps up with the library, by asking only for what changed. *)
(* The numbers are given by the triggers of the database, the pages are    *)
(* made by server/library/repository.ts, and the app reads them in         *)
(* changes.ts and storage.ts.                                              *)
(*                                                                         *)
(* Left out: going from one server to another, which starts from nothing,  *)
(* and a saved library that Elm does not take because it has no workout    *)
(* the app can read: then the app asks again from the number it had.       *)
(***************************************************************************)
EXTENDS Naturals, FiniteSets

CONSTANT Ids

\* How many changes one answer has.
CONSTANT PageSize

\* How often the library changes.
CONSTANT MostWrites

\* How often the app is closed, loses the network or starts over halfway.
CONSTANT MostInterruptions

\* Whether a restored backup gets a new series, as docs/server.md says.
CONSTANT RestoreStartsNewSeries

\* Whether the app shows the library only after the last page.
CONSTANT WaitsForLastPage

\* The database: the version of each item, or None, and the number of its last change.
VARIABLE items, numbers

\* The highest number that was given, and which series it belongs to.
VARIABLE highest, series

\* What a backup would bring back.
VARIABLE backup

\* How often something was written. It also makes every version another one.
VARIABLE writes

\* What the phone has, with the number up to which it has every change.
VARIABLE saved

\* What it has read so far, or Idle.
VARIABLE download

\* How often it was interrupted.
VARIABLE interruptions

\* Every library that the server ever had. Only for the promises.
VARIABLE wholeLibraries

server == << items, numbers, highest, series, backup, writes, wholeLibraries >>
vars == << server, saved, download, interruptions >>

None == 0
Nothing == [id \in Ids |-> None]
NewSeries == 1 + series
Idle == [ series |-> 0 ]

Init ==
  /\ items = Nothing
  /\ numbers = Nothing
  /\ highest = 0
  /\ series = 1
  /\ backup = [ items |-> items, numbers |-> numbers, highest |-> 0 ]
  /\ writes = 0
  /\ saved = [ items |-> Nothing, series |-> 0, next |-> 0 ]
  /\ download = Idle
  /\ interruptions = 0
  /\ wholeLibraries = { Nothing }

Change(id, version) ==
  /\ writes < MostWrites
  /\ writes' = writes + 1
  /\ items' = [items EXCEPT ![id] = version]
  /\ highest' = highest + 1
  /\ numbers' = [numbers EXCEPT ![id] = highest + 1]
  /\ wholeLibraries' = wholeLibraries \union { items' }
  /\ UNCHANGED << series, backup, saved, download, interruptions >>

Put(id) == Change(id, writes + 1)

\* The number stays behind, so that phones hear of it.
Delete(id) == items[id] # None /\ Change(id, None)

BackUp ==
  /\ backup' = [ items |-> items, numbers |-> numbers, highest |-> highest ]
  /\ UNCHANGED << items,
        numbers,
        highest,
        series,
        writes,
        wholeLibraries,
        saved,
        download,
        interruptions
     >>

\* It takes the numbers back too, which are then given again to something else.
Restore ==
  /\ writes < MostWrites
  /\ writes' = writes + 1
  /\ items' = backup.items
  /\ numbers' = backup.numbers
  /\ highest' = backup.highest
  /\ series' = IF RestoreStartsNewSeries THEN NewSeries ELSE series
  /\ UNCHANGED << backup, saved, download, interruptions, wholeLibraries >>

Interrupt ==
  /\ interruptions < MostInterruptions
  /\ interruptions' = interruptions + 1

Begin ==
  download' =
    [ items |-> saved.items, series |-> saved.series, next |-> saved.next ]

Start ==
  download = Idle /\ Begin /\ UNCHANGED << server, saved, interruptions >>

\* The athlete comes back while it is still downloading: that one is given up.
StartOver ==
  download # Idle /\ Interrupt /\ Begin /\ UNCHANGED << server, saved >>

\* The network fails, or Coach is closed.
Stop ==
  /\ download # Idle
  /\ Interrupt
  /\ download' = Idle
  /\ UNCHANGED << server, saved >>

\* From the start, for who has numbers of another series or from the future.
Since ==
  IF download.series = series /\ download.next <= highest
  THEN download.next
  ELSE 0
Changed == {id \in Ids: numbers[id] > Since}
\* The first of them, in the order of their numbers.
Page ==
  {id \in Changed:
    Cardinality({other \in Changed: numbers[other] < numbers[id]}) < PageSize
  }
HasMore == Page # Changed
Last(ids) ==
  CHOOSE number \in {numbers[id]: id \in ids}:
    \A id \in ids: numbers[id] <= number

Answer ==
  /\ download # Idle
  /\ LET before == IF Since = 0 THEN Nothing ELSE download.items
         read ==
           [ items |->
               [id \in Ids |-> IF id \in Page THEN items[id] ELSE before[id]
               ],
             series |-> series,
             next |-> IF Page = {} THEN Since ELSE Last(Page)
           ]
     IN /\ saved' = IF HasMore /\ WaitsForLastPage THEN saved ELSE read
        /\ download' = IF HasMore THEN read ELSE Idle
  /\ UNCHANGED << server, interruptions >>

Next ==
  \/ \E id \in Ids: Put(id) \/ Delete(id)
  \/ BackUp
  \/ Restore
  \/ Start
  \/ StartOver
  \/ Stop
  \/ Answer

Spec == Init /\ [][Next]_vars /\ WF_vars(Start) /\ WF_vars(Answer)

(***************************************************************************)
(* The promises                                                            *)
(***************************************************************************)
\* No block without its exercise: what the app has is what the server had at one moment.
LibraryIsWhole == saved.items \in wholeLibraries

\* Who is told that nothing changed has the newest.
NothingIsMissed ==
  ( saved.series = series /\ saved.next = highest ) => saved.items = items

\* When nothing changes any more, and nothing interrupts it.
CatchesUp == <>[]( saved.items = items )
=============================================================================
