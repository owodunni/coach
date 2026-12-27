------------------------------ MODULE Library ------------------------------
(***************************************************************************)
(* Two requests that change the library at the same moment. The rules are  *)
(* in logic.ts, and the reading and writing in repository.ts.              *)
(*                                                                         *)
(* A request reads what is around the item, checks that, and writes.       *)
(* Others can write in between, so what it checked may be out of date.     *)
(*                                                                         *)
(* Left out: changing an item, which is like adding one with other needs.  *)
(* A block of another kind can also break the workouts that use it.        *)
(* logic.ts checks those too, and the revision guards that in the same way.*)
(* Of two changes to the same item, the last one stays.                    *)
(***************************************************************************)
EXTENDS Naturals

CONSTANT Requests

\* Whether a write is refused when the revision is not the one that was read.
CONSTANT ComparesRevision

\* The ids of the items in the database.
VARIABLE library

\* The number in the table `revision`. Every write raises it.
VARIABLE revision

\* What each request knows, and how far it is.
VARIABLE requests

vars == << library, revision, requests >>

Items == { "group", "equipment", "exercise", "block", "workout" }
Needs(item) == CASE item = "group" -> {}
               [] item = "equipment" -> { "group" }
               [] item = "exercise" -> { "equipment" }
               [] item = "block" -> { "exercise" }
               [] item = "workout" -> { "block" }
Readable(items) == \A item \in items: Needs(item) \subseteq items
\* Only what is around the item is checked, as adding one breaks no other.
MayPut(items, item) == Needs(item) \subseteq items
MayDelete(items, item) == \A other \in items: item \notin Needs(other)

Methods == { "PUT", "DELETE" }
Allowed(request) ==
  IF request.method = "PUT"
  THEN MayPut(request.read, request.item)
  ELSE MayDelete(request.read, request.item)
After(items, request) ==
  IF request.method = "PUT"
  THEN items \union { request.item }
  ELSE items \ { request.item }

Init ==
  /\ library \in {items \in SUBSET Items: Readable(items)}
  /\ revision = 0
  /\ requests \in
       [Requests
       ->
       [state:{ "sent" },
         method:Methods,
         item:Items,
         read:{ {} },
         revision:{ 0 }
       ]]

\* One batch, so that no write comes between the tables.
Read(r) ==
  /\ requests[r].state = "sent"
  /\ requests' =
       [requests EXCEPT
       ![r].state =
       "read",
       ![r].read =
       library,
       ![r].revision =
       revision]
  /\ UNCHANGED << library, revision >>

Answer(r, state) == requests' = [requests EXCEPT ![r].state = state]

RefuseUnreadable(r) ==
  /\ requests[r].state = "read"
  /\ ~Allowed(requests[r])
  /\ Answer(r, "unreadable")
  /\ UNCHANGED << library, revision >>

Write(r) ==
  /\ requests[r].state = "read"
  /\ Allowed(requests[r])
  /\ ComparesRevision => requests[r].revision = revision
  /\ library' = After(library, requests[r])
  /\ revision' = revision + 1
  /\ Answer(r, "done")

RefuseOutdated(r) ==
  /\ requests[r].state = "read"
  /\ Allowed(requests[r])
  /\ ComparesRevision
  /\ requests[r].revision # revision
  /\ Answer(r, "outdated")
  /\ UNCHANGED << library, revision >>

Answered == \A r \in Requests: requests[r].state \notin { "sent", "read" }

Next ==
  \/ \E r \in Requests:
       Read(r) \/ RefuseUnreadable(r) \/ Write(r) \/ RefuseOutdated(r)
  \/ Answered /\ UNCHANGED vars

Spec == Init /\ [][Next]_vars /\ WF_vars(Next)

(***************************************************************************)
(* The promises                                                            *)
(***************************************************************************)
\* The app can read and run everything in the library.
LibraryIsReadable == Readable(library)

\* A request is only told to try again when another one got through.
SomeoneGetsThrough ==
  ( \E r \in Requests: requests[r].state = "outdated" ) =>
    \E r \in Requests: requests[r].state = "done"

EveryoneGetsAnAnswer == <>Answered
=============================================================================
