MODULE RopesUtf8Test;

(* Checks of RopesUtf8, built with poc only (pocGNUmakefile), since
   RopesUtf8 uses pounicode.

     RopesUtf8Test       a battery of checks, printed as "ok - NAME" or
                         "not ok - NAME" lines and then "N/M tests
                         passed."; HALT(1) if any failed
     RopesUtf8Test hex   for each line of standard input, a string in
                         hexadecimal (capitals), a line "LOWER UPPER" of
                         Lower and Upper of it in hexadecimal, as
                         ova_fmt's test/utf8_case_check prints them for
                         Ova_Fmt.Utf8_Case; tests/data/utf8-case.hex
                         and tests/data/utf8-case.expected compare the
                         two

   The battery's oracle maps a flat copy of the rope a code point at a
   time with Utf8.Decode and Encode, through Unicode for Lower, Upper
   and Fold and through Utf8Strings' ...Runes for the ...Full forms, where RopesUtf8 decodes leaf by
   leaf and carries an unfinished sequence over to the next leaf.  So
   the ropes are cut inside every multi-byte character, and built in
   left-deep, right-deep and balanced trees. *)

IMPORT Args, Out, Ropes, RopesUtf8, Utf8, Unicode, Utf8Strings;

CONST
  lower = 0; upper = 1; fold = 2; lowerFull = 3; upperFull = 4; foldFull = 5;
  Max = 16384;  (* UpperFull can triple a text: U+0390, two bytes, gives six *)
  (* More than Ropes.ShortLeafLength, so Cat keeps the leaves apart. *)
  Pad = "AbCdEfGhIjKlMnOpQrStU";

TYPE
  Bytes = RECORD
    s: ARRAY Max OF CHAR;
    n: LONGINT
  END;

VAR
  passed, failed: LONGINT;
  seed: LONGINT;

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

(* ---- Building test strings ---- *)

PROCEDURE Clear(VAR b: Bytes);
BEGIN b.n := 0
END Clear;

PROCEDURE AddByte(VAR b: Bytes; x: INTEGER);
BEGIN b.s[b.n] := CHR(x); INC(b.n)
END AddByte;

PROCEDURE AddStr(VAR b: Bytes; s: ARRAY OF CHAR);
  VAR i: LONGINT;
BEGIN
  i := 0;
  WHILE (i < LEN(s)) & (s[i] # 0X) DO b.s[b.n] := s[i]; INC(b.n); INC(i) END
END AddStr;

PROCEDURE AddRune(VAR b: Bytes; r: LONGINT);
  VAR ok: BOOLEAN;
BEGIN ok := Utf8.Encode(r, b.s, b.n); ASSERT(ok)
END AddRune;

PROCEDURE ToRope(VAR b: Bytes; start, len: LONGINT): Ropes.Rope;
BEGIN RETURN Ropes.FromSubchars(b.s, start, len)
END ToRope;

(* r's bytes into b *)
PROCEDURE FromRope(r: Ropes.Rope; VAR b: Bytes);
BEGIN
  b.n := Ropes.Length(r);
  ASSERT(b.n <= Max);
  Ropes.Blit(r, 0, b.s, 0, b.n)
END FromRope;

PROCEDURE Same(VAR a, b: Bytes): BOOLEAN;
  VAR i: LONGINT;
BEGIN
  IF a.n # b.n THEN RETURN FALSE END;
  FOR i := 0 TO a.n - 1 DO
    IF a.s[i] # b.s[i] THEN RETURN FALSE END
  END;
  RETURN TRUE
END Same;

(* Whether r holds exactly b's bytes *)
PROCEDURE Holds(r: Ropes.Rope; VAR b: Bytes): BOOLEAN;
  VAR c: Bytes;
BEGIN
  FromRope(r, c);
  RETURN Same(c, b)
END Holds;

(* ---- The oracle ---- *)

(* r mapped by how, into m[0 .. n-1]; returns n *)
PROCEDURE MapRune(r: Utf8.Rune; how: INTEGER; VAR m: ARRAY OF Utf8.Rune): INTEGER;
  VAR n: INTEGER;
BEGIN
  n := 1;
  CASE how OF
    lower: m[0] := Unicode.ToLower(r)
  | upper: m[0] := Unicode.ToUpper(r)
  | fold: m[0] := Unicode.Fold(r)
  | lowerFull: n := Utf8Strings.LowerRunes(r, m)
  | upperFull: n := Utf8Strings.UpperRunes(r, m)
  | foldFull: n := Utf8Strings.FoldRunes(r, m)
  END;
  RETURN n
END MapRune;

(* src mapped a code point at a time, flat, into dst *)
PROCEDURE Oracle(VAR src: Bytes; how: INTEGER; VAR dst: Bytes);
  VAR i, j, k: LONGINT; r: Utf8.Rune; ok: BOOLEAN; n, x: INTEGER;
    flat: ARRAY Max + 1 OF CHAR;
    m: ARRAY Utf8Strings.longestMapping OF Utf8.Rune;
BEGIN
  FOR k := 0 TO src.n - 1 DO flat[k] := src.s[k] END;
  flat[src.n] := 0X;  (* never a continuation byte, so it ends a scan *)
  Clear(dst); i := 0;
  WHILE i < src.n DO
    j := i;
    IF Utf8.Decode(flat, j, r) THEN
      n := MapRune(r, how, m);
      FOR x := 0 TO n - 1 DO ok := Utf8.Encode(m[x], dst.s, dst.n); ASSERT(ok) END
    ELSE
      FOR k := i TO j - 1 DO AddByte(dst, ORD(flat[k])) END
    END;
    i := j
  END
END Oracle;

PROCEDURE Mapped(r: Ropes.Rope; how: INTEGER): Ropes.Rope;
BEGIN
  CASE how OF
    lower: RETURN RopesUtf8.Lower(r)
  | upper: RETURN RopesUtf8.Upper(r)
  | fold: RETURN RopesUtf8.Fold(r)
  | lowerFull: RETURN RopesUtf8.LowerFull(r)
  | upperFull: RETURN RopesUtf8.UpperFull(r)
  | foldFull: RETURN RopesUtf8.FoldFull(r)
  END
END Mapped;

(* Whether each mapping of r gives what the oracle gives for b, r's
   bytes. *)
PROCEDURE Agrees(r: Ropes.Rope; VAR b: Bytes): BOOLEAN;
  VAR how: INTEGER; want: Bytes;
BEGIN
  FOR how := lower TO foldFull DO
    Oracle(b, how, want);
    IF ~Holds(Mapped(r, how), want) THEN RETURN FALSE END
  END;
  RETURN TRUE
END Agrees;

(* ---- Named cases ---- *)

PROCEDURE Is(r: Ropes.Rope; VAR want: Bytes; name: ARRAY OF CHAR);
BEGIN Check(Holds(r, want), name)
END Is;

PROCEDURE CheckNamed;
  VAR a, w: Bytes; r: Ropes.Rope;
BEGIN
  Check(RopesUtf8.version = "18.0.0", "version is the UCD's, 18.0.0");
  Check(RopesUtf8.Lower(NIL) = NIL, "Lower(NIL) is NIL");
  Check(RopesUtf8.Upper(NIL) = NIL, "Upper(NIL) is NIL");

  Clear(a); AddStr(a, "Sofía Weiß — Σκιά");
  Clear(w); AddStr(w, "SOFÍA WEIß — ΣΚΙΆ");
  Is(RopesUtf8.Upper(ToRope(a, 0, a.n)), w, "Upper: accents, Greek and an em dash; ß stays ß");
  Clear(w); AddStr(w, "sofía weiß — σκιά");
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: the same name");

  Clear(a); AddStr(a, "ΣΑΣ");
  Clear(w); AddStr(w, "σασ");
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: Σ lowers to σ, never ς (simple mapping)");
  Clear(a); AddStr(a, "ς");
  Clear(w); AddStr(w, "ς");
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: final ς stays ς");
  Clear(w); AddStr(w, "σ");
  Is(RopesUtf8.Fold(ToRope(a, 0, a.n)), w, "Fold: final ς folds to σ");
  Clear(a); AddRune(a, 3D0H);
  Clear(w); AddRune(w, 3B2H);
  Is(RopesUtf8.Fold(ToRope(a, 0, a.n)), w, "Fold: ϐ folds to β");
  Clear(w); AddRune(w, 3D0H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: ϐ stays ϐ");

  Clear(a); AddRune(a, 212AH);
  Clear(w); AddStr(w, "k");
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: the Kelvin sign, three bytes, lowers to k, one");
  Clear(a); AddRune(a, 250H);
  Clear(w); AddRune(w, 2C6FH);
  Is(RopesUtf8.Upper(ToRope(a, 0, a.n)), w, "Upper: U+0250, two bytes, raises to U+2C6F, three");
  Clear(a); AddRune(a, 10400H);
  Clear(w); AddRune(w, 10428H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: a four-byte capital, U+10400");

  Clear(a); AddByte(a, 0C3H); AddByte(a, 41H); AddByte(a, 0A9H);
  Clear(w); AddByte(w, 0C3H); AddByte(w, 61H); AddByte(w, 0A9H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: a lead byte cut off by A, and a lone continuation, pass through");
  Clear(a); AddByte(a, 0C0H); AddByte(a, 0C1H); AddByte(a, 81H); AddByte(a, 0F5H); AddByte(a, 0FFH);
  Is(RopesUtf8.Upper(ToRope(a, 0, a.n)), a, "Upper: C0, C1, F5 and FF pass through");
  Clear(a); AddByte(a, 0E0H); AddByte(a, 83H); AddByte(a, 81H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), a, "Lower: E0 83 81, an overlong A, passes through");
  Clear(a); AddByte(a, 0EDH); AddByte(a, 0A0H); AddByte(a, 80H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), a, "Lower: a surrogate, ED A0 80, passes through");
  Clear(a); AddByte(a, 0F4H); AddByte(a, 90H); AddByte(a, 80H); AddByte(a, 80H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), a, "Lower: F4 90 80 80, past U+10FFFF, passes through");
  Clear(a); AddStr(a, "Ab"); AddByte(a, 0E2H); AddByte(a, 80H);
  Clear(w); AddStr(w, "ab"); AddByte(w, 0E2H); AddByte(w, 80H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: a sequence cut off by the rope's end passes through");
  Clear(a); AddByte(a, 0C9H); AddByte(a, 0C3H); AddByte(a, 89H);
  Clear(w); AddByte(w, 0C9H); AddByte(w, 0C3H); AddByte(w, 0A9H);
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: Latin-1 É passes through, then UTF-8 É lowers");

  r := Ropes.FromString("abc é 123");
  Check(RopesUtf8.Lower(r) = r, "Lower: a rope it leaves unchanged is returned as itself");
  Check(RopesUtf8.Upper(r) # r, "Upper: a rope it changes is a new rope");

  Clear(a); AddStr(a, "ΣΑΣ"); Clear(w); AddStr(w, "σας");
  Check(RopesUtf8.EqualFold(ToRope(a, 0, a.n), ToRope(w, 0, w.n)), "EqualFold: ΣΑΣ and σας");
  Check(~Ropes.Equal(RopesUtf8.Lower(ToRope(a, 0, a.n)), RopesUtf8.Lower(ToRope(w, 0, w.n))),
    "Lower: ΣΑΣ and σας differ, by final ς");
  Check(RopesUtf8.CompareFold(Ropes.FromString("éclair"), Ropes.FromString("Élan")) = -1,
    "CompareFold: éclair before Élan");
  Check(RopesUtf8.CompareFold(Ropes.FromString("Élan"), Ropes.FromString("éclair")) = 1,
    "CompareFold: Élan after éclair");
  Check(RopesUtf8.CompareFold(NIL, NIL) = 0, "CompareFold: NIL and NIL");
  Check(~RopesUtf8.EqualFold(Ropes.FromString("Straße"), Ropes.FromString("STRASSE")),
    "EqualFold: simple folding, so ß is not ss");

  Check(RopesUtf8.LowerFull(NIL) = NIL, "LowerFull(NIL) is NIL");
  Check(RopesUtf8.UpperFull(NIL) = NIL, "UpperFull(NIL) is NIL");
  Check(RopesUtf8.FoldFull(NIL) = NIL, "FoldFull(NIL) is NIL");
  Clear(a); AddStr(a, "Straße"); Clear(w); AddStr(w, "STRASSE");
  Is(RopesUtf8.UpperFull(ToRope(a, 0, a.n)), w, "UpperFull: ß raises to SS");
  Clear(w); AddStr(w, "strasse");
  Is(RopesUtf8.FoldFull(ToRope(a, 0, a.n)), w, "FoldFull: ß folds to ss");
  Clear(a); AddRune(a, 1E9EH); Clear(w); AddStr(w, "ß");
  Is(RopesUtf8.LowerFull(ToRope(a, 0, a.n)), w, "LowerFull: ẞ lowers to ß");
  Clear(w); AddStr(w, "ss");
  Is(RopesUtf8.FoldFull(ToRope(a, 0, a.n)), w, "FoldFull: ẞ folds to ss");
  Clear(a); AddStr(a, "ΣΑΣ"); Clear(w); AddStr(w, "σασ");
  Is(RopesUtf8.LowerFull(ToRope(a, 0, a.n)), w, "LowerFull: Σ lowers to σ, never the final ς");
  Clear(a); AddRune(a, 130H); AddStr(a, "STANBUL");
  Clear(w); AddStr(w, "i"); AddRune(w, 307H); AddStr(w, "stanbul");
  Is(RopesUtf8.LowerFull(ToRope(a, 0, a.n)), w, "LowerFull: İ lowers to i and U+0307, as no language's rule applies");
  Clear(w); AddStr(w, "istanbul");
  Is(RopesUtf8.Lower(ToRope(a, 0, a.n)), w, "Lower: İ lowers to i alone (simple mapping)");
  Clear(a); AddStr(a, "ißi"); Clear(w); AddStr(w, "ISSI");
  Is(RopesUtf8.UpperFull(ToRope(a, 0, a.n)), w, "UpperFull: i raises to I, as no language's rule applies");
  Clear(a); AddRune(a, 149H); AddRune(a, 0FB03H); AddRune(a, 390H);
  Clear(w); AddRune(w, 2BCH); AddStr(w, "NFFI"); AddRune(w, 399H); AddRune(w, 308H); AddRune(w, 301H);
  Is(RopesUtf8.UpperFull(ToRope(a, 0, a.n)), w, "UpperFull: ŉ, ﬃ and ΐ raise to two and three characters");
  Clear(a); AddStr(a, "ä"); AddByte(a, 0FFH); AddStr(a, "ß"); AddByte(a, 0C3H);
  Clear(w); AddStr(w, "Ä"); AddByte(w, 0FFH); AddStr(w, "SS"); AddByte(w, 0C3H);
  Is(RopesUtf8.UpperFull(ToRope(a, 0, a.n)), w, "UpperFull: FF and a cut-off C3 pass through");
  r := Ropes.FromString("ABC É 123");
  Check(RopesUtf8.UpperFull(r) = r, "UpperFull: a rope it leaves unchanged is returned as itself");
  Check(RopesUtf8.LowerFull(r) # r, "LowerFull: a rope it changes is a new rope")
END CheckNamed;

(* ---- Splits ---- *)

(* The samples to cut: every kind of character the mapping treats
   differently, and invalid sequences. *)
PROCEDURE Sample(k: INTEGER; VAR b: Bytes);
BEGIN
  Clear(b);
  CASE k OF
    0: AddStr(b, "Sofía Weiß — Σκιά, ÆØÅ æøå")
  | 1: AddRune(b, 212AH); AddRune(b, 250H); AddRune(b, 2C6FH); AddRune(b, 10400H); AddRune(b, 10428H);
       AddRune(b, 1E9EH); AddRune(b, 3C2H); AddRune(b, 3D0H); AddRune(b, 130H); AddRune(b, 131H);
       AddRune(b, 149H); AddRune(b, 0FB03H); AddRune(b, 390H); AddRune(b, 1F80H); AddRune(b, 3A3H)
  | 2: AddByte(b, 0E2H); AddByte(b, 82H); AddStr(b, "Éx"); AddByte(b, 0F0H); AddByte(b, 90H);
       AddByte(b, 80H); AddRune(b, 10400H); AddByte(b, 0EDH); AddByte(b, 0A0H); AddByte(b, 80H);
       AddByte(b, 0C0H); AddByte(b, 0AFH); AddStr(b, "Ω"); AddByte(b, 0F4H); AddByte(b, 90H);
       AddByte(b, 80H); AddByte(b, 80H); AddStr(b, "Ж"); AddByte(b, 0FFH); AddByte(b, 0CEH)
  END
END Sample;

(* Every rope of Pad, a sample and Pad cut once, and cut twice *)
PROCEDURE CheckSplits;
  VAR k: INTEGER; b, s: Bytes; i, j, bad1, bad2, ropes: LONGINT; r: Ropes.Rope;
BEGIN
  bad1 := 0; bad2 := 0; ropes := 0;
  FOR k := 0 TO 2 DO
    Sample(k, s);
    Clear(b); AddStr(b, Pad);
    FOR i := 0 TO s.n - 1 DO AddByte(b, ORD(s.s[i])) END;
    AddStr(b, Pad);
    FOR i := 1 TO b.n - 1 DO
      r := Ropes.Cat(ToRope(b, 0, i), ToRope(b, i, b.n - i));
      IF ~Agrees(r, b) THEN INC(bad1) END;
      FOR j := i + 1 TO b.n - 1 DO
        r := Ropes.Cat(Ropes.Cat(ToRope(b, 0, i), ToRope(b, i, j - i)), ToRope(b, j, b.n - j));
        IF ~Agrees(r, b) THEN INC(bad2) END;
        INC(ropes)
      END
    END
  END;
  Check(bad1 = 0, "Lower, Upper, Fold and the three ...Full of ropes cut once, at every byte, agree with the oracle");
  Check(bad2 = 0, "Lower, Upper, Fold and the three ...Full of ropes cut twice, at every pair of bytes, agree with the oracle");
  Check(ropes > 5000, "cut twice: more than 5,000 ropes")
END CheckSplits;

(* ---- Tree shapes ---- *)

PROCEDURE Random(n: LONGINT): LONGINT;
BEGIN
  (* small enough not to overflow a 32-bit LONGINT *)
  seed := (seed * 25173 + 13849) MOD 65536;
  RETURN seed MOD n
END Random;

(* A long random string of the characters and bytes in the samples *)
PROCEDURE RandomText(VAR b: Bytes; len: LONGINT);
  VAR s: ARRAY 3 OF Bytes; k, i, n: LONGINT;
BEGIN
  FOR k := 0 TO 2 DO Sample(SHORT(k), s[k]) END;
  Clear(b);
  WHILE b.n < len DO
    k := Random(4);
    IF k = 3 THEN AddByte(b, ORD("A") + SHORT(Random(26)))
    ELSE
      i := Random(s[k].n); n := 1 + Random(6);
      WHILE (n > 0) & (i < s[k].n) DO AddByte(b, ORD(s[k].s[i])); INC(i); DEC(n) END
    END
  END
END RandomText;

(* b cut into pieces of 17 to 40 bytes: left-deep if left, else
   right-deep *)
PROCEDURE Deep(VAR b: Bytes; left: BOOLEAN): Ropes.Rope;
  VAR r: Ropes.Rope; i, n: LONGINT;
BEGIN
  r := NIL;
  IF left THEN
    i := 0;
    WHILE i < b.n DO
      n := 17 + Random(24); IF n > b.n - i THEN n := b.n - i END;
      r := Ropes.Cat(r, ToRope(b, i, n)); INC(i, n)
    END
  ELSE
    i := b.n;
    WHILE i > 0 DO
      n := 17 + Random(24); IF n > i THEN n := i END;
      r := Ropes.Cat(ToRope(b, i - n, n), r); DEC(i, n)
    END
  END;
  RETURN r
END Deep;

PROCEDURE CheckShapes;
  VAR b: Bytes; t, bad: INTEGER; l, rd: Ropes.Rope;
BEGIN
  seed := 1; bad := 0;
  FOR t := 1 TO 20 DO
    RandomText(b, 2000 + Random(2000));
    l := Deep(b, TRUE); rd := Deep(b, FALSE);
    IF ~Agrees(l, b) OR ~Agrees(rd, b) OR ~Agrees(Ropes.Balance(l), b) THEN INC(bad) END
  END;
  Check(bad = 0, "Lower, Upper, Fold and the three ...Full of 20 random texts, left-deep, right-deep and balanced, agree with the oracle")
END CheckShapes;

(* ---- hex mode ---- *)

PROCEDURE HexValue(ch: CHAR): INTEGER;
BEGIN
  IF (ch >= "0") & (ch <= "9") THEN RETURN ORD(ch) - ORD("0") END;
  RETURN ORD(ch) - ORD("A") + 10
END HexValue;

PROCEDURE WriteHex(r: Ropes.Rope);
  VAR b: Bytes; i: LONGINT;

  PROCEDURE Digit(x: INTEGER): CHAR;
  BEGIN
    IF x < 10 THEN RETURN CHR(ORD("0") + x) END;
    RETURN CHR(ORD("A") + x - 10)
  END Digit;

BEGIN
  FromRope(r, b);
  FOR i := 0 TO b.n - 1 DO
    Out.Char(Digit(ORD(b.s[i]) DIV 16)); Out.Char(Digit(ORD(b.s[i]) MOD 16))
  END
END WriteHex;

PROCEDURE Hex;
  VAR line, r: Ropes.Rope; h, b: Bytes; i: LONGINT;
BEGIN
  WHILE Ropes.ReadLine(line) DO
    FromRope(line, h); Clear(b);
    i := 0;
    WHILE i + 1 < h.n DO
      AddByte(b, 16 * HexValue(h.s[i]) + HexValue(h.s[i + 1])); INC(i, 2)
    END;
    r := ToRope(b, 0, b.n);
    WriteHex(RopesUtf8.Lower(r)); Out.Char(" "); WriteHex(RopesUtf8.Upper(r)); Out.Ln
  END;
  Out.Flush
END Hex;

PROCEDURE Main;
  VAR arg: ARRAY 16 OF CHAR;
BEGIN
  IF Args.argc > 1 THEN
    Args.Get(1, arg);
    IF arg = "hex" THEN Hex; RETURN END;
    Out.String("usage: RopesUtf8Test [hex]"); Out.Ln; Out.Flush; HALT(2)
  END;
  passed := 0; failed := 0;
  CheckNamed;
  CheckSplits;
  CheckShapes;
  Out.Int(passed, 0); Out.String("/"); Out.Int(passed + failed, 0);
  Out.String(" tests passed."); Out.Ln; Out.Flush;
  IF failed > 0 THEN HALT(1) END
END Main;

BEGIN
  Main
END RopesUtf8Test.
