MODULE RopeTables;
(* RopeTables: hash tables keyed by ropes, from mppic's PicTables.

   A table hashes its keys with Ropes.Hash into chains (open hashing).
   Its number of buckets is a prime, the largest below a power of two,
   and it moves to the next such prime when it holds more entries than
   three quarters of its buckets. A prime, since Ropes.Hash modulo a
   power of two crowds numbered keys (fig1 .. fig4000) into a few
   buckets: they took 2.6 to 3.6 probes a lookup, and 1.1 to 1.5 with a
   prime.

   A table keeps its entries in the order they went in, which is the
   order First and Next give them. An entry is a record the caller
   extends from EntryDesc with what it needs, and it is in at most one
   table at a time.

   A key has one entry that Find sees, its visible entry. Put replaces
   it; Add shadows it, so that Find sees the new entry until it goes,
   and then the one it shadowed again: for scopes kept in one table, or
   to roll back what a speculative parse defined. Delete takes out the
   visible entry for a key, Remove a given entry, and Clear all of
   them.

   A table may have a parent: Find looks only in the table itself,
   Lookup in it and then in its parents, as a name is looked up in an
   inner scope and then in the scopes around it.

   Keys are compared with Ropes.Equal, so case matters. NIL, the empty
   rope, is a key like any other.

   Putting or adding an entry that is already in a table is misuse, and
   fails ASSERT 1, the code Ropes HALTs with for misuse. *)

IMPORT Ropes;

CONST
  NPrimes = 27;

TYPE
  Table* = POINTER TO TableDesc;
  Entry* = POINTER TO EntryDesc;
  EntryDesc* = RECORD
    key-: Ropes.Rope;
    hash: HUGEINT;
    chain: Entry;        (* the next in the same bucket *)
    prev, next: Entry;   (* the order they went in *)
    owner: Table         (* the table it is in, or NIL *)
  END;

  Buckets = POINTER TO ARRAY OF Entry;

  TableDesc* = RECORD
    parent-: Table;
    count-: LONGINT;     (* how many entries, shadowed ones too *)
    size: LONGINT;       (* the index in primes of LEN(buckets^) *)
    buckets: Buckets;
    first, last: Entry
  END;

VAR
  (* The bucket counts a table goes through: the largest prime below
     each power of two from 2^4 to 2^30. *)
  primes: ARRAY NPrimes OF LONGINT;

PROCEDURE Init(t: Table);
BEGIN
  t.count := 0; t.size := 0;
  NEW(t.buckets, primes[0]);
  t.first := NIL; t.last := NIL
END Init;

(* Makes an empty table with the parent parent, or none if it is NIL. *)
PROCEDURE New*(parent: Table): Table;
  VAR t: Table;
BEGIN
  NEW(t); t.parent := parent; Init(t);
  RETURN t
END New;

(* How many buckets t has, which says whether it has grown. *)
PROCEDURE BucketCount*(t: Table): LONGINT;
BEGIN
  RETURN LEN(t.buckets^)
END BucketCount;

PROCEDURE Index(t: Table; hash: HUGEINT): LONGINT;
BEGIN
  RETURN SHORT(hash MOD LEN(t.buckets^))
END Index;

(* Moves t to the next bucket count, if there is one, and spreads its
   entries over the new buckets. Each bucket's chain keeps its order,
   so a shadowing entry stays ahead of the one it shadows. *)
PROCEDURE Grow(t: Table);
  VAR e: Entry; j: LONGINT;
BEGIN
  IF t.size < NPrimes - 1 THEN
    INC(t.size); NEW(t.buckets, primes[t.size]);
    (* Among entries with equal keys, a chain holds them in the reverse
       of their order, since Add puts one first in both and Put takes
       the old one's place in both. Pushing each entry, in order, on its
       new chain keeps that. *)
    e := t.first;
    WHILE e # NIL DO
      j := Index(t, e.hash);
      e.chain := t.buckets[j]; t.buckets[j] := e;
      e := e.next
    END
  END
END Grow;

PROCEDURE FindHashed(t: Table; key: Ropes.Rope; hash: HUGEINT): Entry;
  VAR e: Entry;
BEGIN
  e := t.buckets[Index(t, hash)];
  WHILE (e # NIL) & ~((e.hash = hash) & Ropes.Equal(e.key, key)) DO e := e.chain END;
  RETURN e
END FindHashed;

(* The visible entry for key in t itself; NIL if there is none, or if
   t is NIL. *)
PROCEDURE Find*(t: Table; key: Ropes.Rope): Entry;
BEGIN
  IF t = NIL THEN RETURN NIL END;
  RETURN FindHashed(t, key, Ropes.Hash(key))
END Find;

(* The visible entry for key in t or, if there is none, in its nearest
   parent that has one; NIL if none has. *)
PROCEDURE Lookup*(t: Table; key: Ropes.Rope): Entry;
  VAR e: Entry; hash: HUGEINT;
BEGIN
  hash := Ropes.Hash(key); e := NIL;
  WHILE (t # NIL) & (e = NIL) DO e := FindHashed(t, key, hash); t := t.parent END;
  RETURN e
END Lookup;

(* Takes e out of its table's bucket chain. *)
PROCEDURE Unchain(t: Table; e: Entry);
  VAR p: Entry; i: LONGINT;
BEGIN
  i := Index(t, e.hash);
  IF t.buckets[i] = e THEN t.buckets[i] := e.chain
  ELSE
    p := t.buckets[i];
    WHILE p.chain # e DO p := p.chain END;
    p.chain := e.chain
  END;
  e.chain := NIL
END Unchain;

(* Puts e at the head of its bucket's chain, where Find meets it first,
   and last in the order. *)
PROCEDURE Link(t: Table; key: Ropes.Rope; e: Entry; hash: HUGEINT);
  VAR i: LONGINT;
BEGIN
  IF t.count >= LEN(t.buckets^) DIV 4 * 3 THEN Grow(t) END;
  e.key := key; e.hash := hash;
  e.prev := t.last; e.next := NIL;
  IF t.last = NIL THEN t.first := e ELSE t.last.next := e END;
  t.last := e;
  i := Index(t, hash);
  e.chain := t.buckets[i]; t.buckets[i] := e;
  e.owner := t;
  INC(t.count)
END Link;

(* Puts e into t under key. If t already has a visible entry for key, e
   takes its place, in its chain and in the order, and the old entry
   leaves the table, keeping its Next as Delete does; otherwise e goes
   last. e must not be in a table. *)
PROCEDURE Put*(t: Table; key: Ropes.Rope; e: Entry);
  VAR old, p: Entry; hash: HUGEINT; i: LONGINT;
BEGIN
  ASSERT(e.owner = NIL, 1);
  hash := Ropes.Hash(key);
  old := FindHashed(t, key, hash);
  IF old = NIL THEN Link(t, key, e, hash)
  ELSE
    e.key := key; e.hash := hash;
    i := Index(t, hash);
    IF t.buckets[i] = old THEN t.buckets[i] := e
    ELSE
      p := t.buckets[i];
      WHILE p.chain # old DO p := p.chain END;
      p.chain := e
    END;
    e.chain := old.chain; old.chain := NIL;
    e.prev := old.prev; e.next := old.next;
    IF e.prev = NIL THEN t.first := e ELSE e.prev.next := e END;
    IF e.next = NIL THEN t.last := e ELSE e.next.prev := e END;
    old.prev := NIL; old.owner := NIL;
    e.owner := t
  END
END Put;

(* Puts e into t under key, last in the order, as the visible entry for
   key. An entry t already had for key stays, shadowed, and is visible
   again when e leaves t. e must not be in a table. *)
PROCEDURE Add*(t: Table; key: Ropes.Rope; e: Entry);
BEGIN
  ASSERT(e.owner = NIL, 1);
  Link(t, key, e, Ropes.Hash(key))
END Add;

(* Takes e out of the table it is in, if it is in one. Its Next stays
   as it was, so a loop over First and Next may remove the entry it is
   at, though not the one after it. *)
PROCEDURE Remove*(e: Entry);
  VAR t: Table;
BEGIN
  t := e.owner;
  IF t # NIL THEN
    Unchain(t, e);
    IF e.prev = NIL THEN t.first := e.next ELSE e.prev.next := e.next END;
    IF e.next = NIL THEN t.last := e.prev ELSE e.next.prev := e.prev END;
    e.prev := NIL; e.owner := NIL;
    DEC(t.count)
  END
END Remove;

(* Takes the visible entry for key out of t itself, as Remove does, and
   says whether there was one. An entry it shadowed becomes visible. *)
PROCEDURE Delete*(t: Table; key: Ropes.Rope): BOOLEAN;
  VAR e: Entry;
BEGIN
  e := Find(t, key);
  IF e # NIL THEN Remove(e) END;
  RETURN e # NIL
END Delete;

(* Takes every entry out of t, which goes back to the size of a new
   table. Its parent stays. *)
PROCEDURE Clear*(t: Table);
  VAR e, next: Entry;
BEGIN
  e := t.first;
  WHILE e # NIL DO
    next := e.next;
    e.chain := NIL; e.prev := NIL; e.next := NIL; e.owner := NIL;
    e := next
  END;
  Init(t)
END Clear;

(* t's first entry, in the order they went in; NIL if it is empty. *)
PROCEDURE First*(t: Table): Entry;
BEGIN
  RETURN t.first
END First;

(* The entry after e in its table, or NIL after the last. *)
PROCEDURE Next*(e: Entry): Entry;
BEGIN
  RETURN e.next
END Next;

(* The table e is in, or NIL. *)
PROCEDURE Owner*(e: Entry): Table;
BEGIN
  RETURN e.owner
END Owner;

BEGIN
  primes[0] := 13; primes[1] := 31; primes[2] := 61; primes[3] := 127;
  primes[4] := 251; primes[5] := 509; primes[6] := 1021; primes[7] := 2039;
  primes[8] := 4093; primes[9] := 8191; primes[10] := 16381;
  primes[11] := 32749; primes[12] := 65521; primes[13] := 131071;
  primes[14] := 262139; primes[15] := 524287; primes[16] := 1048573;
  primes[17] := 2097143; primes[18] := 4194301; primes[19] := 8388593;
  primes[20] := 16777213; primes[21] := 33554393; primes[22] := 67108859;
  primes[23] := 134217689; primes[24] := 268435399; primes[25] := 536870909;
  primes[26] := 1073741789
END RopeTables.
