MODULE RopeTablesTest;

(* A battery of checks against RopeTables.Mod, printed as "ok - NAME" /
   "not ok - NAME" lines plus a final summary, and HALT(1) if anything
   failed, as RopeTest does.

   Most checks run a table beside a naive oracle: an array of its
   entries in their order, and for each entry a rank, so that a key's
   visible entry is the one in the array with the highest rank. Add
   gives an entry a new rank; Put gives it the rank of the entry it
   replaces, and its place in the array. The oracle is checked against
   the table's count, its First and Next, and Find for every key. *)

IMPORT Out, Ropes, RopeTables;

CONST
  MaxEnt = 12000;   (* entries one scenario may make *)
  MaxKeys = 6000;
  (* A prefix longer than Ropes.ShortLeafLength, so a key built from
     it and its number is a tree, not a single leaf. *)
  Prefix = "keykeykeykeykeykeykey-";

TYPE
  Ent = POINTER TO EntDesc;
  EntDesc = RECORD (RopeTables.EntryDesc)
    id, kn: LONGINT
  END;

VAR
  passed, failed: LONGINT;
  seed: HUGEINT;

  (* The oracle for one table *)
  ord: ARRAY MaxEnt OF Ent;   (* its entries, in their order *)
  nOrd: LONGINT;
  rank: ARRAY MaxEnt OF LONGINT;   (* by id *)
  nextRank, nextId: LONGINT;
  all: ARRAY MaxEnt OF Ent;   (* every entry made, by id *)

PROCEDURE Check(cond: BOOLEAN; name: ARRAY OF CHAR);
BEGIN
  IF cond THEN
    Out.String("ok - "); Out.String(name); Out.Ln;
    INC(passed)
  ELSE
    Out.String("not ok - "); Out.String(name); Out.Ln;
    INC(failed)
  END
END Check;

(* A pseudo-random number in [0, n) *)
PROCEDURE Random(n: LONGINT): LONGINT;
BEGIN
  seed := (seed * 1103515245 + 12345) MOD 80000000H;
  RETURN SHORT(seed DIV 65536 MOD n)
END Random;

(* Key kn as a new rope, built in one of three shapes: key 0 is NIL,
   the empty rope; the others are Prefix and the number, flat, as a
   Concat of two leaves, or right-deep. *)
PROCEDURE Key(kn: LONGINT): Ropes.Rope;
  VAR r: Ropes.Rope; s: ARRAY 64 OF CHAR;
BEGIN
  IF kn = 0 THEN RETURN NIL END;
  r := Ropes.Cat(Ropes.FromString(Prefix), Ropes.FromInt(kn));
  CASE Random(3) OF
  | 0: Ropes.ToString(r, s); r := Ropes.FromString(s)
  | 1:
  | 2: r := Ropes.Cat(Ropes.FromString("keykeykeyk"),
           Ropes.Cat(Ropes.FromString("eykeykeykey-"), Ropes.FromInt(kn)))
  END;
  RETURN r
END Key;

PROCEDURE NewEnt(kn: LONGINT): Ent;
  VAR e: Ent;
BEGIN
  NEW(e); e.id := nextId; e.kn := kn; all[nextId] := e; INC(nextId);
  RETURN e
END NewEnt;

PROCEDURE Reset;
BEGIN
  nOrd := 0; nextRank := 0; nextId := 0
END Reset;

(* The oracle's visible entry for key kn, or NIL *)
PROCEDURE Visible(kn: LONGINT): Ent;
  VAR i: LONGINT; v: Ent;
BEGIN
  v := NIL;
  FOR i := 0 TO nOrd - 1 DO
    IF (ord[i].kn = kn) & ((v = NIL) OR (rank[ord[i].id] > rank[v.id])) THEN v := ord[i] END
  END;
  RETURN v
END Visible;

PROCEDURE Position(e: Ent): LONGINT;
  VAR i: LONGINT;
BEGIN
  i := 0;
  WHILE (i < nOrd) & (ord[i] # e) DO INC(i) END;
  IF i = nOrd THEN i := -1 END;
  RETURN i
END Position;

PROCEDURE Drop(i: LONGINT);
BEGIN
  WHILE i < nOrd - 1 DO ord[i] := ord[i + 1]; INC(i) END;
  DEC(nOrd)
END Drop;

PROCEDURE OPut(t: RopeTables.Table; kn: LONGINT);
  VAR e, v: Ent;
BEGIN
  e := NewEnt(kn); v := Visible(kn);
  IF v = NIL THEN
    rank[e.id] := nextRank; INC(nextRank); ord[nOrd] := e; INC(nOrd)
  ELSE
    rank[e.id] := rank[v.id]; ord[Position(v)] := e
  END;
  RopeTables.Put(t, Key(kn), e)
END OPut;

PROCEDURE OAdd(t: RopeTables.Table; kn: LONGINT);
  VAR e: Ent;
BEGIN
  e := NewEnt(kn);
  rank[e.id] := nextRank; INC(nextRank); ord[nOrd] := e; INC(nOrd);
  RopeTables.Add(t, Key(kn), e)
END OAdd;

PROCEDURE ODelete(t: RopeTables.Table; kn: LONGINT): BOOLEAN;
  VAR v: Ent;
BEGIN
  v := Visible(kn);
  IF v # NIL THEN Drop(Position(v)) END;
  RETURN RopeTables.Delete(t, Key(kn)) = (v # NIL)
END ODelete;

PROCEDURE ORemove(e: Ent);
  VAR i: LONGINT;
BEGIN
  i := Position(e);
  IF i >= 0 THEN Drop(i) END;
  RopeTables.Remove(e)
END ORemove;

(* Whether t agrees with the oracle, for the keys 0 .. nKeys - 1 *)
PROCEDURE Agrees(t: RopeTables.Table; nKeys: LONGINT): BOOLEAN;
  VAR e: RopeTables.Entry; i, kn: LONGINT; ok: BOOLEAN;
BEGIN
  ok := t.count = nOrd;
  e := RopeTables.First(t); i := 0;
  WHILE ok & (e # NIL) DO
    ok := (i < nOrd) & (e = ord[i]) & (RopeTables.Owner(e) = t)
          & Ropes.Equal(e.key, Key(e(Ent).kn));
    e := RopeTables.Next(e); INC(i)
  END;
  ok := ok & (i = nOrd);
  kn := 0;
  WHILE ok & (kn < nKeys) DO
    ok := RopeTables.Find(t, Key(kn)) = Visible(kn);
    INC(kn)
  END;
  RETURN ok
END Agrees;

(* Whether t's load is within three quarters of its buckets *)
PROCEDURE Loaded(t: RopeTables.Table): BOOLEAN;
BEGIN
  RETURN t.count <= RopeTables.BucketCount(t) DIV 4 * 3
END Loaded;

PROCEDURE CheckEmpty;
  VAR t: RopeTables.Table;
BEGIN
  t := RopeTables.New(NIL);
  Check((t.count = 0) & (RopeTables.First(t) = NIL) & (t.parent = NIL),
    "a new table is empty");
  Check(RopeTables.BucketCount(t) = 13, "a new table has 13 buckets");
  Check((RopeTables.Find(t, NIL) = NIL) & (RopeTables.Find(t, Key(1)) = NIL)
        & (RopeTables.Lookup(t, Key(1)) = NIL), "Find and Lookup in an empty table");
  Check((RopeTables.Find(NIL, Key(1)) = NIL) & (RopeTables.Lookup(NIL, Key(1)) = NIL),
    "Find and Lookup in a NIL table give NIL");
  Check(~RopeTables.Delete(t, Key(1)) & (t.count = 0), "Delete from an empty table")
END CheckEmpty;

(* Put, Add, Delete and Remove at random over a few keys, so that most
   operations meet a key already there, often shadowed. *)
PROCEDURE CheckMix(nKeys, ops: LONGINT; name: ARRAY OF CHAR);
  VAR t: RopeTables.Table; i, every: LONGINT; ok, loaded: BOOLEAN;
BEGIN
  Reset; t := RopeTables.New(NIL); ok := TRUE; loaded := TRUE;
  every := 97 + nKeys DIV 10;
  FOR i := 1 TO ops DO
    CASE Random(8) OF
    | 0, 1, 2: OPut(t, Random(nKeys))
    | 3, 4: OAdd(t, Random(nKeys))
    | 5: ok := ODelete(t, Random(nKeys)) & ok
    | 6: IF nextId > 0 THEN ORemove(all[Random(nextId)]) END
    | 7: IF nOrd > 0 THEN ORemove(ord[Random(nOrd)]) END
    END;
    loaded := loaded & Loaded(t);
    IF i MOD every = 0 THEN ok := Agrees(t, nKeys) & ok END
  END;
  Check(ok & Agrees(t, nKeys), name);
  Check(loaded, "the load stays within three quarters of the buckets")
END CheckMix;

(* Many distinct keys, so the table grows through its bucket counts *)
PROCEDURE CheckGrowth;
  VAR t: RopeTables.Table; i, last, n, kn: LONGINT; ok, primes, loaded: BOOLEAN;
BEGIN
  Reset; t := RopeTables.New(NIL); ok := TRUE; primes := TRUE; loaded := TRUE;
  last := RopeTables.BucketCount(t); n := 0;
  FOR kn := 0 TO 4999 DO
    OPut(t, kn);
    IF RopeTables.BucketCount(t) # last THEN
      INC(n); last := RopeTables.BucketCount(t);
      CASE n OF
      | 1: primes := primes & (last = 31)
      | 2: primes := primes & (last = 61)
      | 3: primes := primes & (last = 127)
      | 4: primes := primes & (last = 251)
      | 5: primes := primes & (last = 509)
      | 6: primes := primes & (last = 1021)
      | 7: primes := primes & (last = 2039)
      | 8: primes := primes & (last = 4093)
      | 9: primes := primes & (last = 8191)
      ELSE primes := FALSE
      END;
      ok := Agrees(t, kn + 1) & ok
    END;
    loaded := loaded & Loaded(t)
  END;
  Check(ok & Agrees(t, 5000), "5000 keys put: the table agrees after each growth");
  Check(primes & (n = 9), "the buckets grow 13, 31, 61, ... 8191");
  Check(loaded, "the load stays within three quarters while growing");
  (* Shadow some of them, then grow again. *)
  FOR i := 0 TO 999 DO OAdd(t, i * 5) END;
  FOR i := 0 TO 1999 DO OAdd(t, 5000 + i) END;
  Check(Agrees(t, 7000) & (RopeTables.BucketCount(t) = 16381),
    "shadowed entries stay shadowed through growth");
  FOR i := 0 TO 999 DO ok := ODelete(t, i * 5) & ok END;
  Check(ok & Agrees(t, 7000), "deleting the shadowing entries shows the old ones")
END CheckGrowth;

(* One key added many times: each Delete shows the entry before it *)
PROCEDURE CheckShadow;
  VAR t: RopeTables.Table; i: LONGINT; ok: BOOLEAN; e: RopeTables.Entry;
    a: ARRAY 40 OF Ent;
BEGIN
  Reset; t := RopeTables.New(NIL); ok := TRUE;
  FOR i := 0 TO 39 DO OAdd(t, 7); a[i] := ord[nOrd - 1]; OPut(t, 100 + i) END;
  Check(Agrees(t, 140) & (RopeTables.Find(t, Key(7)) = a[39]),
    "Add: the last added entry is visible");
  (* Remove one in the middle; the visible one stays. *)
  ORemove(a[20]);
  Check(Agrees(t, 140) & (RopeTables.Find(t, Key(7)) = a[39]),
    "Remove of a shadowed entry leaves the visible one");
  (* Put replaces only the visible one. *)
  OPut(t, 7);
  e := RopeTables.Find(t, Key(7));
  Check(Agrees(t, 140) & (e # a[39]) & (RopeTables.Owner(a[39]) = NIL),
    "Put replaces the visible entry, not the shadowed ones");
  (* Each Delete shows the one added before, a[20] being gone. *)
  FOR i := 38 TO 0 BY -1 DO
    IF i # 20 THEN
      ok := ODelete(t, 7) & ok;
      ok := ok & (RopeTables.Find(t, Key(7)) = a[i])
    END
  END;
  Check(ok & Agrees(t, 140), "Delete shows each shadowed entry in turn");
  WHILE RopeTables.Find(t, Key(7)) # NIL DO ok := ODelete(t, 7) & ok END;
  Check(ok & Agrees(t, 140) & ~RopeTables.Delete(t, Key(7)), "until there are none")
END CheckShadow;

(* Put replacing an entry: the new one takes its place in the order, and
   the old one keeps its Next. *)
PROCEDURE CheckReplace;
  VAR t: RopeTables.Table; old, after: RopeTables.Entry; e: Ent;
BEGIN
  Reset; t := RopeTables.New(NIL);
  OPut(t, 1); OPut(t, 2); OPut(t, 3);
  old := RopeTables.Find(t, Key(2)); after := RopeTables.Next(old);
  OPut(t, 2); e := ord[1];
  Check(Agrees(t, 4) & (RopeTables.First(t) = ord[0]) & (RopeTables.Next(ord[0]) = e)
        & (RopeTables.Next(e) = after),
    "Put of a key there replaces it in its place");
  Check((RopeTables.Owner(old) = NIL) & (RopeTables.Next(old) = after),
    "the replaced entry leaves the table and keeps its Next");
  RopeTables.Put(t, Key(4), old);
  Check((RopeTables.Owner(old) = t) & (RopeTables.Next(old) = NIL) & (t.count = 4),
    "a replaced entry can go into a table again");
  RopeTables.Remove(old);
  RopeTables.Remove(old);
  Check(t.count = 3, "Remove of an entry in no table does nothing")
END CheckReplace;

(* Removing the entry a loop over First and Next is at *)
PROCEDURE CheckDeleteWhileIterating;
  VAR t: RopeTables.Table; e, next: RopeTables.Entry; i, kn: LONGINT; ok: BOOLEAN;
BEGIN
  Reset; t := RopeTables.New(NIL); ok := TRUE;
  FOR kn := 1 TO 300 DO OPut(t, kn) END;
  FOR kn := 1 TO 300 BY 3 DO OAdd(t, kn) END;
  (* Remove every entry with an even key, at it. *)
  e := RopeTables.First(t); i := 0;
  WHILE e # NIL DO
    IF ~ODD(e(Ent).kn) THEN ORemove(e(Ent)) END;
    e := RopeTables.Next(e); INC(i)
  END;
  Check((i = 400) & Agrees(t, 301), "Remove of the entry a loop is at");
  (* Delete by key, at it, the visible entry of each key added twice,
     which shows the one put before it. *)
  e := RopeTables.First(t); i := 0;
  WHILE e # NIL DO
    next := RopeTables.Next(e);
    IF (e(Ent).kn MOD 3 = 1) & (RopeTables.Find(t, e.key) = e) THEN
      ok := ODelete(t, e(Ent).kn) & ok
    END;
    e := RopeTables.Next(e); INC(i);
    ok := ok & (e = next)
  END;
  Check(ok & Agrees(t, 301), "Delete of the entry a loop is at");
  e := RopeTables.First(t);
  WHILE e # NIL DO ORemove(e(Ent)); e := RopeTables.Next(e) END;
  Check(Agrees(t, 301) & (RopeTables.First(t) = NIL), "Remove of every entry, at it")
END CheckDeleteWhileIterating;

PROCEDURE CheckClear;
  VAR p, t: RopeTables.Table; kn: LONGINT; e: RopeTables.Entry; ok: BOOLEAN;
BEGIN
  Reset; p := RopeTables.New(NIL); t := RopeTables.New(p);
  FOR kn := 0 TO 99 DO OPut(t, kn) END;
  FOR kn := 0 TO 9 DO OAdd(t, kn) END;
  e := RopeTables.First(t);
  RopeTables.Clear(t);
  Check((t.count = 0) & (RopeTables.First(t) = NIL) & (RopeTables.Find(t, Key(5)) = NIL)
        & (RopeTables.BucketCount(t) = 13) & (t.parent = p),
    "Clear empties a table and keeps its parent");
  ok := TRUE;
  WHILE e # NIL DO ok := ok & (RopeTables.Owner(e) = NIL); e := RopeTables.Next(e) END;
  Check(ok, "Clear takes every entry out");
  ok := TRUE;
  FOR kn := 0 TO 109 DO RopeTables.Put(t, Key(ord[kn].kn), ord[kn]) END;
  nOrd := 100;   (* the last ten, put again, replace the first ten *)
  FOR kn := 0 TO 9 DO ord[kn] := ord[100 + kn] END;
  Check(Agrees(t, 100), "entries cleared can go into a table again")
END CheckClear;

(* The entry Lookup should find, from linear searches *)
PROCEDURE LinearLookup(t: RopeTables.Table; key: Ropes.Rope): RopeTables.Entry;
  VAR e: RopeTables.Entry;
BEGIN
  e := NIL;
  WHILE (t # NIL) & (e = NIL) DO
    e := RopeTables.First(t);
    WHILE (e # NIL) & ~Ropes.Equal(e.key, key) DO e := RopeTables.Next(e) END;
    t := t.parent
  END;
  RETURN e
END LinearLookup;

PROCEDURE LookupAgrees(t: RopeTables.Table; nKeys: LONGINT): BOOLEAN;
  VAR kn: LONGINT; ok: BOOLEAN;
BEGIN
  ok := TRUE;
  FOR kn := 0 TO nKeys - 1 DO
    ok := ok & (RopeTables.Lookup(t, Key(kn)) = LinearLookup(t, Key(kn)))
  END;
  RETURN ok
END LookupAgrees;

PROCEDURE CheckParents;
  VAR g, m, i: RopeTables.Table; kn: LONGINT; ok: BOOLEAN;
BEGIN
  Reset;
  g := RopeTables.New(NIL); m := RopeTables.New(g); i := RopeTables.New(m);
  FOR kn := 0 TO 59 DO RopeTables.Put(g, Key(kn), NewEnt(kn)) END;
  FOR kn := 20 TO 39 DO RopeTables.Put(m, Key(kn), NewEnt(kn)) END;
  FOR kn := 30 TO 34 DO RopeTables.Put(i, Key(kn), NewEnt(kn)) END;
  FOR kn := 70 TO 79 DO RopeTables.Put(i, Key(kn), NewEnt(kn)) END;
  Check((i.parent = m) & (m.parent = g) & (g.parent = NIL), "a chain of parents");
  Check(LookupAgrees(i, 90) & LookupAgrees(m, 90) & LookupAgrees(g, 90),
    "Lookup finds a key in the nearest table that has it");
  Check((RopeTables.Owner(RopeTables.Lookup(i, Key(32))) = i)
        & (RopeTables.Owner(RopeTables.Lookup(i, Key(25))) = m)
        & (RopeTables.Owner(RopeTables.Lookup(i, Key(5))) = g)
        & (RopeTables.Lookup(i, Key(65)) = NIL),
    "Lookup from the innermost table");
  ok := TRUE;
  FOR kn := 0 TO 89 DO
    ok := ok & ((RopeTables.Find(m, Key(kn)) # NIL) = (kn >= 20) & (kn <= 39))
  END;
  Check(ok, "Find looks only in the table itself");
  FOR kn := 20 TO 34 DO IF RopeTables.Delete(m, Key(kn)) THEN END END;
  Check(LookupAgrees(i, 90) & (RopeTables.Owner(RopeTables.Lookup(i, Key(25))) = g)
        & (RopeTables.Owner(RopeTables.Lookup(i, Key(32))) = i),
    "Lookup after deleting from the middle table");
  Check((RopeTables.Lookup(NIL, Key(1)) = NIL)
        & (RopeTables.Owner(RopeTables.Lookup(g, Key(1))) = g),
    "Lookup from the outermost table")
END CheckParents;

BEGIN
  passed := 0; failed := 0; seed := 20261211;
  CheckEmpty;
  CheckMix(1, 2000, "a mix of operations on a single key agrees with the oracle");
  CheckMix(50, 4000, "a mix of operations on 50 keys agrees with the oracle");
  CheckMix(3000, 10000, "a mix of operations on 3000 keys agrees with the oracle");
  CheckGrowth;
  CheckShadow;
  CheckReplace;
  CheckDeleteWhileIterating;
  CheckClear;
  CheckParents;
  Out.Int(passed, 0); Out.String("/"); Out.Int(passed + failed, 0);
  Out.String(" tests passed."); Out.Ln;
  IF failed > 0 THEN HALT(1) END
END RopeTablesTest.
