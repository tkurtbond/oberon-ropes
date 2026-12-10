MODULE RopesUtf8;

(* Unicode case mapping of ropes that hold UTF-8 text, beside Ropes,
   which stays ASCII-only (its LowercaseAscii, CompareNoCase and the
   rest).  Lower, Upper and Fold map rope to rope; CompareFold and
   EqualFold compare by Fold.

   The mapping is simple, one code point to one, through pounicode's
   Unicode.ToLower, ToUpper and Fold: UnicodeData.txt's fields 12 and
   13 and CaseFolding.txt's statuses C and S, of the UCD version
   given by version.  So "ß" stays "ß" in upper case, and the result
   has as many characters as r, though not always as many bytes: the
   Kelvin sign (three bytes) lowers to "k" (one).  Ova_Fmt.Utf8_Case,
   in the Ada ova_fmt, maps the same way from the same UCD.

   LowerFull, UpperFull and FoldFull map in full, through pounicode's
   Utf8Strings.LowerRunes, UpperRunes and FoldRunes: a character may
   become several ("ß" upper-cases to "SS"), but each is mapped alone,
   with SpecialCasing.txt's unconditional lines only, no final sigma
   and no language's rule.  That is what Haskell's Data.Text does, and
   so pandoc; and because no mapping looks at a character's neighbours,
   the leaves can be mapped one at a time.

   Lowering and folding differ for a few characters: final sigma "ς"
   lowers to itself but folds to "σ", and "ϐ" lowers to itself but
   folds to "β".  A program that must
   match one that lowers, as ova_fmt_po matches the Ada ova_fmt,
   compares Lower's results with Ropes.Compare, not with CompareFold.

   Invalid UTF-8 passes through unchanged, byte for byte, and only
   well-formed sequences (the Unicode Standard's Table 3-7) are
   mapped.  pounicode's Utf8.Decode decides what is well formed.

   A rope's leaves are walked with Ropes.IterateChunks, never copied
   whole with ToChars, and a character split between two leaves is
   decoded whole: the bytes of an unfinished sequence are held over to
   the next leaf.  A rope that the mapping leaves unchanged is
   returned as itself.

   pounicode is poc-only (its tables are poc structured constants, and
   it uses read-only parameters and SYSTEM.INT32), so this module is
   too: pocGNUmakefile builds it as its own library, ropesutf8, and
   the ropes library and the voc build don't need pounicode. *)

IMPORT Ropes, Utf8, Unicode, Utf8Strings;

CONST
  version* = Unicode.version;  (* the UCD version of the mappings *)

  lower = 0; upper = 1; fold = 2; lowerFull = 3; upperFull = 4; foldFull = 5;

VAR
  (* The state of one Map, which IterateChunks' visitor can reach only
     through module variables.  Map is never re-entered: the visitor
     calls nothing that calls Map. *)
  how: INTEGER;            (* lower, upper, fold or a ...Full *)
  out: Ropes.Builder;
  changed: BOOLEAN;        (* whether any byte put in out differs *)
  pend: ARRAY Utf8.maxSize OF CHAR;  (* an unfinished sequence *)
  np: LONGINT;             (* pend[0 .. np-1] *)

(* r mapped by how, into m[0 .. n-1]; returns n *)
PROCEDURE MapRune(r: Utf8.Rune; VAR m: ARRAY OF Utf8.Rune): INTEGER;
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

(* Decides pend's first rune or invalid subpart, while pend holds
   enough bytes to: puts the mapped rune, or the invalid bytes as they
   are, in out, and drops them from pend. *)
PROCEDURE Drain;
  VAR i, k, j: LONGINT; r: Utf8.Rune; ok: BOOLEAN; n, x: INTEGER;
    m: ARRAY Utf8Strings.longestMapping OF Utf8.Rune;
    enc: ARRAY Utf8.maxSize OF CHAR;
BEGIN
  WHILE (np > 0) & Utf8.Full(pend, 0, np) DO
    (* Full: Decode reads no further than pend[np-1] *)
    i := 0; ok := Utf8.Decode(pend, i, r);
    IF ok THEN
      n := MapRune(r, m);
      IF (n = 1) & (m[0] = r) THEN
        FOR k := 0 TO i - 1 DO Ropes.PutChar(out, pend[k]) END
      ELSE
        FOR x := 0 TO n - 1 DO
          j := 0; ok := Utf8.Encode(m[x], enc, j); ASSERT(ok);
          FOR k := 0 TO j - 1 DO Ropes.PutChar(out, enc[k]) END
        END;
        changed := TRUE
      END
    ELSE
      FOR k := 0 TO i - 1 DO Ropes.PutChar(out, pend[k]) END
    END;
    FOR k := i TO np - 1 DO pend[k - i] := pend[k] END;
    DEC(np, i)
  END
END Drain;

PROCEDURE Chunk(VAR chunk: ARRAY OF CHAR): BOOLEAN;
  VAR i: LONGINT; ch: CHAR; n: INTEGER;
    m: ARRAY Utf8Strings.longestMapping OF Utf8.Rune;
BEGIN
  FOR i := 0 TO LEN(chunk) - 1 DO
    ch := chunk[i];
    IF (np = 0) & (ch < 80X) THEN
      (* ASCII, the common case, without the decoder or the encoder: every
         mapping takes an ASCII character to one *)
      n := MapRune(ORD(ch), m); ASSERT((n = 1) & (m[0] < 80H));
      IF m[0] # ORD(ch) THEN changed := TRUE; Ropes.PutChar(out, CHR(m[0]))
      ELSE Ropes.PutChar(out, ch)
      END
    ELSE
      pend[np] := ch; INC(np);
      Drain
    END
  END;
  RETURN TRUE
END Chunk;

PROCEDURE Map(r: Ropes.Rope; kind: INTEGER): Ropes.Rope;
  VAR k: LONGINT;
BEGIN
  how := kind; changed := FALSE; np := 0;
  Ropes.StartBuilder(out);
  Ropes.IterateChunks(r, Chunk);
  (* What is left is the start of a sequence that the rope ended in the
     middle of: invalid, so it passes through. *)
  FOR k := 0 TO np - 1 DO Ropes.PutChar(out, pend[k]) END;
  np := 0;
  IF changed THEN r := Ropes.Built(out) END;
  Ropes.StartBuilder(out);  (* let the collector have what it built *)
  RETURN r
END Map;

(* r with each character lowered: Unicode.ToLower. *)
PROCEDURE Lower*(r: Ropes.Rope): Ropes.Rope;
BEGIN RETURN Map(r, lower)
END Lower;

(* r with each character raised: Unicode.ToUpper. *)
PROCEDURE Upper*(r: Ropes.Rope): Ropes.Rope;
BEGIN RETURN Map(r, upper)
END Upper;

(* r with each character case-folded: Unicode.Fold. *)
PROCEDURE Fold*(r: Ropes.Rope): Ropes.Rope;
BEGIN RETURN Map(r, fold)
END Fold;

(* r with each character lowered in full, a character alone:
   Utf8Strings.LowerRunes.  "İ" (U+0130) becomes "i" and U+0307, and
   "Σ" always "σ", never the final "ς", as Haskell's Data.Text.toLower
   and so pandoc lower it.  No language's rule applies. *)
PROCEDURE LowerFull*(r: Ropes.Rope): Ropes.Rope;
BEGIN RETURN Map(r, lowerFull)
END LowerFull;

(* r with each character raised in full, a character alone:
   Utf8Strings.UpperRunes.  "ß" becomes "SS" and "ŉ" "ʼN", as Haskell's
   Data.Text.toUpper and so pandoc raise them. *)
PROCEDURE UpperFull*(r: Ropes.Rope): Ropes.Rope;
BEGIN RETURN Map(r, upperFull)
END UpperFull;

(* r with each character case-folded in full, a character alone:
   Utf8Strings.FoldRunes, CaseFolding.txt's statuses C and F.  "ß" and
   "ẞ" become "ss", as Haskell's Data.Text.toCaseFold folds them. *)
PROCEDURE FoldFull*(r: Ropes.Rope): Ropes.Rope;
BEGIN RETURN Map(r, foldFull)
END FoldFull;

(* -1, 0 or 1 as Fold(a) is before, the same as, or after Fold(b),
   byte by byte, as Ropes.Compare orders them.  UTF-8's byte order is
   code-point order, so this is code-point order after folding. *)
PROCEDURE CompareFold*(a, b: Ropes.Rope): INTEGER;
BEGIN RETURN Ropes.Compare(Fold(a), Fold(b))
END CompareFold;

(* Whether Fold(a) and Fold(b) are the same. *)
PROCEDURE EqualFold*(a, b: Ropes.Rope): BOOLEAN;
BEGIN RETURN CompareFold(a, b) = 0
END EqualFold;

END RopesUtf8.
