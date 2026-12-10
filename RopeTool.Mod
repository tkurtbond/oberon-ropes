MODULE RopeTool;

(* Command-line demo of Ropes.Mod: each subcommand builds one or two ropes
   from its string arguments with Ropes.FromString and prints the result of
   one Ropes operation.  Built on ArgParser, following the multiple
   sub-parsers pattern in Commands.Mod: each subcommand is its own
   sub-parser with its own ArgHandler, called once per positional
   argument, so a handler accumulates arguments until it has seen enough
   to act.

   Every rope result is printed with Ropes.Write, leaf by leaf, so it is
   never cut short: until Ropes.Write existed this printed through
   Ropes.ToString into an ArgParser.MaxStringLength buffer, which silently
   truncated any result longer than that (make 5000 x printed 4095 x's). *)

IMPORT ArgParser, Files, Out, Ropes;

VAR
  parser, catParser, subParser, lenParser, fetchParser,
  cmpParser, findParser, repeatParser, insertParser, removeParser,
  rfindParser, splitParser, trimParser, trimLeftParser, trimRightParser,
  trimSetParser, trimLeftSetParser, trimRightSetParser,
  upperParser, lowerParser, capitalizeParser, uncapitalizeParser, escapedParser,
  makeParser, bigCatParser, indexCharParser, rIndexCharParser, containsParser,
  overwriteParser, headParser, tailParser, containsPatternParser,
  iterateParser, iteratorParser, linesParser, readFileParser, blitParser,
  replaceParser, replaceCharParser, countParser, countSetParser, indexSetParser, rIndexSetParser,
  nonBlankParser, rNonBlankParser, findTokenParser, translateParser, cmpNoCaseParser,
  hashParser, hashNoCaseParser, findNoCaseParser, countNoCaseParser,
  appendParser, prependParser, fromIntParser, hasPrefixParser, hasSuffixParser, matchAtParser,
  hasPrefixRopeParser, hasSuffixRopeParser, matchAtRopeParser,
  toCharsParser, joinParser, catSepParser, replaceAllParser, padLeftParser, padRightParser,
  buildParser, parseIntParser, splitLinesParser, utf8LenParser, longestRunParser, collapseParser,
  encloseParser, wrapParser, wrap8Parser, sortParser,
  wrapSetParser, padLeft8Parser, padRight8Parser: ArgParser.Parser;

  catCount: INTEGER; catA: Ropes.Rope;
  subCount: INTEGER; subS: Ropes.Rope; subStart: LONGINT;
  fetchCount: INTEGER; fetchS: Ropes.Rope;
  cmpCount: INTEGER; cmpA: Ropes.Rope;
  findCount: INTEGER; findS: Ropes.Rope; findPattern: ArgParser.String;
  repeatCount: INTEGER; repeatS: Ropes.Rope;
  insertCount: INTEGER; insertS: Ropes.Rope; insertPos: LONGINT;
  removeCount: INTEGER; removeS: Ropes.Rope; removePos: LONGINT;
  rfindCount: INTEGER; rfindS: Ropes.Rope; rfindPattern: ArgParser.String;
  splitCount: INTEGER; splitS: Ropes.Rope;
  makeCount: INTEGER; makeLen: LONGINT;
  bigCatCount: INTEGER; bigCatN1, bigCatN2: LONGINT; bigCatCh1: CHAR;
  indexCharCount: INTEGER; indexCharS: Ropes.Rope; indexCharCh: CHAR;
  rIndexCharCount: INTEGER; rIndexCharS: Ropes.Rope; rIndexCharCh: CHAR;
  containsCount: INTEGER; containsS: Ropes.Rope; containsCh: CHAR;
  overwriteCount: INTEGER; overwriteS: Ropes.Rope; overwritePos: LONGINT;
  headCount: INTEGER; headS: Ropes.Rope; headLen: LONGINT;
  tailCount: INTEGER; tailS: Ropes.Rope; tailLen: LONGINT;
  containsPatternCount: INTEGER; containsPatternS: Ropes.Rope; containsPatternPattern: ArgParser.String;
  blitCount: INTEGER; blitS: Ropes.Rope; blitSrc, blitDstStart: LONGINT; blitDst: POINTER TO ARRAY OF CHAR;
  replaceCount: INTEGER; replaceS: Ropes.Rope; replacePos, replaceLen: LONGINT;
  replaceCharCount: INTEGER; replaceCharS: Ropes.Rope; replaceCharPos: LONGINT;
  countCount: INTEGER; countS: Ropes.Rope;
  countSetCount: INTEGER; countSetS: Ropes.Rope;
  indexSetCount: INTEGER; indexSetS: Ropes.Rope; indexSetSet: Ropes.CharSet;
  rIndexSetCount: INTEGER; rIndexSetS: Ropes.Rope; rIndexSetSet: Ropes.CharSet;
  trimSetCount: INTEGER; trimSetS: Ropes.Rope; trimSetSet: Ropes.CharSet;
  stringCount: INTEGER; stringS: Ropes.Rope; stringPos: LONGINT;
  prependS: ArgParser.String;
  nonBlankCount: INTEGER; nonBlankS: Ropes.Rope;
  rNonBlankCount: INTEGER; rNonBlankS: Ropes.Rope;
  findTokenCount: INTEGER; findTokenS: Ropes.Rope; findTokenSet: Ropes.CharSet;
  translateCount: INTEGER; translateS: Ropes.Rope; translateFrom: ArgParser.String;
  cmpNoCaseCount: INTEGER; cmpNoCaseA: Ropes.Rope;
  findNoCaseCount: INTEGER; findNoCaseS: Ropes.Rope; findNoCasePattern: ArgParser.String;
  countNoCaseCount: INTEGER; countNoCaseS: Ropes.Rope;
  args: ARRAY 5 OF ArgParser.String; argCount: INTEGER;

PROCEDURE ParseInt(s: ARRAY OF CHAR): LONGINT;
  VAR val: LONGINT;
BEGIN
  IF ~ArgParser.StrToInt(s, val) THEN
    Out.String("Error: not an integer: "); Out.String(s); Out.Ln;
    HALT(1)
  END;
  RETURN val
END ParseInt;

PROCEDURE DoHelp*(): BOOLEAN;
BEGIN
  parser.Usage;
  RETURN FALSE
END DoHelp;

PROCEDURE TopArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Out.String("Error: unknown command: "); Out.String(arg); Out.Ln;
  parser.Usage;
  HALT(1);
  RETURN FALSE
END TopArgHandler;

(* --- cat A B --- *)

PROCEDURE CatArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF catCount = 0 THEN
    catA := Ropes.FromString(arg)
  ELSIF catCount = 1 THEN
    Ropes.Write(Ropes.Cat(catA, Ropes.FromString(arg))); Out.Ln
  END;
  INC(catCount);
  RETURN TRUE
END CatArgHandler;

(* --- sub S START LEN --- *)

PROCEDURE SubArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF subCount = 0 THEN
    subS := Ropes.FromString(arg)
  ELSIF subCount = 1 THEN
    subStart := ParseInt(arg)
  ELSIF subCount = 2 THEN
    Ropes.Write(Ropes.Substring(subS, subStart, ParseInt(arg))); Out.Ln
  END;
  INC(subCount);
  RETURN TRUE
END SubArgHandler;

(* --- len S --- *)

PROCEDURE LenArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Out.Int(Ropes.Length(Ropes.FromString(arg)), 0); Out.Ln;
  RETURN TRUE
END LenArgHandler;

(* --- fetch S I --- *)

PROCEDURE FetchArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF fetchCount = 0 THEN
    fetchS := Ropes.FromString(arg)
  ELSIF fetchCount = 1 THEN
    Out.Char(Ropes.Fetch(fetchS, ParseInt(arg))); Out.Ln
  END;
  INC(fetchCount);
  RETURN TRUE
END FetchArgHandler;

(* --- cmp A B --- *)

PROCEDURE CmpArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF cmpCount = 0 THEN
    cmpA := Ropes.FromString(arg)
  ELSIF cmpCount = 1 THEN
    Out.Int(Ropes.CompareString(cmpA, arg), 0); Out.Ln
  END;
  INC(cmpCount);
  RETURN TRUE
END CmpArgHandler;

(* --- find S PATTERN FROM --- *)

PROCEDURE FindArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF findCount = 0 THEN
    findS := Ropes.FromString(arg)
  ELSIF findCount = 1 THEN
    COPY(arg, findPattern)
  ELSIF findCount = 2 THEN
    Out.Int(Ropes.Find(findS, findPattern, ParseInt(arg)), 0); Out.Ln
  END;
  INC(findCount);
  RETURN TRUE
END FindArgHandler;

(* --- repeat S N --- *)

PROCEDURE RepeatArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF repeatCount = 0 THEN
    repeatS := Ropes.FromString(arg)
  ELSIF repeatCount = 1 THEN
    Ropes.Write(Ropes.Repeat(repeatS, ParseInt(arg))); Out.Ln
  END;
  INC(repeatCount);
  RETURN TRUE
END RepeatArgHandler;

(* --- insert S POS INS --- *)

PROCEDURE InsertArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF insertCount = 0 THEN
    insertS := Ropes.FromString(arg)
  ELSIF insertCount = 1 THEN
    insertPos := ParseInt(arg)
  ELSIF insertCount = 2 THEN
    Ropes.Write(Ropes.Insert(insertS, insertPos, Ropes.FromString(arg))); Out.Ln
  END;
  INC(insertCount);
  RETURN TRUE
END InsertArgHandler;

(* --- remove S POS LEN --- *)

PROCEDURE RemoveArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF removeCount = 0 THEN
    removeS := Ropes.FromString(arg)
  ELSIF removeCount = 1 THEN
    removePos := ParseInt(arg)
  ELSIF removeCount = 2 THEN
    Ropes.Write(Ropes.Remove(removeS, removePos, ParseInt(arg))); Out.Ln
  END;
  INC(removeCount);
  RETURN TRUE
END RemoveArgHandler;

(* --- rfind S PATTERN BEFORE --- *)

PROCEDURE RFindArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF rfindCount = 0 THEN
    rfindS := Ropes.FromString(arg)
  ELSIF rfindCount = 1 THEN
    COPY(arg, rfindPattern)
  ELSIF rfindCount = 2 THEN
    Out.Int(Ropes.RFind(rfindS, rfindPattern, ParseInt(arg)), 0); Out.Ln
  END;
  INC(rfindCount);
  RETURN TRUE
END RFindArgHandler;

(* --- split S SEP --- *)

PROCEDURE SplitArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR arr: Ropes.Pieces; i: LONGINT;
BEGIN
  IF splitCount = 0 THEN
    splitS := Ropes.FromString(arg)
  ELSIF splitCount = 1 THEN
    arr := Ropes.SplitArray(splitS, arg);
    FOR i := 0 TO LEN(arr^) - 1 DO Ropes.Write(arr[i]); Out.Ln END
  END;
  INC(splitCount);
  RETURN TRUE
END SplitArgHandler;

(* --- trim / triml / trimr S --- *)

PROCEDURE TrimArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.Trim(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END TrimArgHandler;

PROCEDURE TrimLeftArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.TrimLeft(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END TrimLeftArgHandler;

PROCEDURE TrimRightArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.TrimRight(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END TrimRightArgHandler;

(* --- trimset / trimlset / trimrset S CHARS --- *)

(* Takes S, then CHARS; on CHARS prints S trimmed of them as kind says:
   "b" for both ends, "l" for the left, "r" for the right. *)
PROCEDURE TrimSetArg(kind: CHAR; VAR arg: ARRAY OF CHAR);
BEGIN
  IF trimSetCount = 0 THEN
    trimSetS := Ropes.FromString(arg)
  ELSIF trimSetCount = 1 THEN
    Ropes.MakeCharSet(arg, trimSetSet);
    IF kind = "l" THEN Ropes.Write(Ropes.TrimLeftSet(trimSetS, trimSetSet))
    ELSIF kind = "r" THEN Ropes.Write(Ropes.TrimRightSet(trimSetS, trimSetSet))
    ELSE Ropes.Write(Ropes.TrimSet(trimSetS, trimSetSet))
    END;
    Out.Ln
  END;
  INC(trimSetCount)
END TrimSetArg;

PROCEDURE TrimSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  TrimSetArg("b", arg); RETURN TRUE
END TrimSetArgHandler;

PROCEDURE TrimLeftSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  TrimSetArg("l", arg); RETURN TRUE
END TrimLeftSetArgHandler;

PROCEDURE TrimRightSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  TrimSetArg("r", arg); RETURN TRUE
END TrimRightSetArgHandler;

(* --- upper / lower / capitalize / uncapitalize S --- *)

PROCEDURE UpperArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.UppercaseAscii(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END UpperArgHandler;

PROCEDURE LowerArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.LowercaseAscii(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END LowerArgHandler;

PROCEDURE CapitalizeArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.CapitalizeAscii(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END CapitalizeArgHandler;

PROCEDURE UncapitalizeArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.UncapitalizeAscii(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END UncapitalizeArgHandler;

(* --- escaped S --- *)

PROCEDURE EscapedArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.Escape(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END EscapedArgHandler;

(* --- make LEN CH --- *)

PROCEDURE MakeArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF makeCount = 0 THEN
    makeLen := ParseInt(arg)
  ELSIF makeCount = 1 THEN
    Ropes.Write(Ropes.Make(makeLen, arg[0])); Out.Ln
  END;
  INC(makeCount);
  RETURN TRUE
END MakeArgHandler;

(* --- bigcat N1 CH1 N2 CH2 --- *)

(* Prints the length of N1 copies of CH1 concatenated with N2 copies of
   CH2, built with Repeat so that even huge N1/N2 stay cheap (Repeat's
   binary doubling shares subtrees instead of copying characters).  Lets
   the overflow guard in Ropes.Mod's Cat be exercised -- and HALT(1), as
   designed, instead of silently wrapping -- without actually allocating
   anywhere near MAX(LONGINT) real characters. *)
PROCEDURE BigCatArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF bigCatCount = 0 THEN
    bigCatN1 := ParseInt(arg)
  ELSIF bigCatCount = 1 THEN
    bigCatCh1 := arg[0]
  ELSIF bigCatCount = 2 THEN
    bigCatN2 := ParseInt(arg)
  ELSIF bigCatCount = 3 THEN
    Out.Int(Ropes.Length(Ropes.Cat(Ropes.Repeat(Ropes.FromChar(bigCatCh1), bigCatN1),
                                  Ropes.Repeat(Ropes.FromChar(arg[0]), bigCatN2))), 0);
    Out.Ln
  END;
  INC(bigCatCount);
  RETURN TRUE
END BigCatArgHandler;

(* --- indexchar S CH FROM --- *)

PROCEDURE IndexCharArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF indexCharCount = 0 THEN
    indexCharS := Ropes.FromString(arg)
  ELSIF indexCharCount = 1 THEN
    indexCharCh := arg[0]
  ELSIF indexCharCount = 2 THEN
    Out.Int(Ropes.IndexChar(indexCharS, indexCharCh, ParseInt(arg)), 0); Out.Ln
  END;
  INC(indexCharCount);
  RETURN TRUE
END IndexCharArgHandler;

(* --- rindexchar S CH BEFORE --- *)

PROCEDURE RIndexCharArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF rIndexCharCount = 0 THEN
    rIndexCharS := Ropes.FromString(arg)
  ELSIF rIndexCharCount = 1 THEN
    rIndexCharCh := arg[0]
  ELSIF rIndexCharCount = 2 THEN
    Out.Int(Ropes.RIndexChar(rIndexCharS, rIndexCharCh, ParseInt(arg)), 0); Out.Ln
  END;
  INC(rIndexCharCount);
  RETURN TRUE
END RIndexCharArgHandler;

(* --- contains S CH FROM --- *)

PROCEDURE ContainsArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF containsCount = 0 THEN
    containsS := Ropes.FromString(arg)
  ELSIF containsCount = 1 THEN
    containsCh := arg[0]
  ELSIF containsCount = 2 THEN
    IF Ropes.Contains(containsS, containsCh, ParseInt(arg)) THEN
      Out.String("TRUE")
    ELSE
      Out.String("FALSE")
    END;
    Out.Ln
  END;
  INC(containsCount);
  RETURN TRUE
END ContainsArgHandler;

(* --- overwrite S POS NEW --- *)

PROCEDURE OverwriteArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF overwriteCount = 0 THEN
    overwriteS := Ropes.FromString(arg)
  ELSIF overwriteCount = 1 THEN
    overwritePos := ParseInt(arg)
  ELSIF overwriteCount = 2 THEN
    Ropes.Write(Ropes.Overwrite(overwriteS, overwritePos, Ropes.FromString(arg))); Out.Ln
  END;
  INC(overwriteCount);
  RETURN TRUE
END OverwriteArgHandler;

(* --- head S COUNT PAD --- *)

PROCEDURE HeadArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF headCount = 0 THEN
    headS := Ropes.FromString(arg)
  ELSIF headCount = 1 THEN
    headLen := ParseInt(arg)
  ELSIF headCount = 2 THEN
    Ropes.Write(Ropes.Head(headS, headLen, arg[0])); Out.Ln
  END;
  INC(headCount);
  RETURN TRUE
END HeadArgHandler;

(* --- tail S COUNT PAD --- *)

PROCEDURE TailArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF tailCount = 0 THEN
    tailS := Ropes.FromString(arg)
  ELSIF tailCount = 1 THEN
    tailLen := ParseInt(arg)
  ELSIF tailCount = 2 THEN
    Ropes.Write(Ropes.Tail(tailS, tailLen, arg[0])); Out.Ln
  END;
  INC(tailCount);
  RETURN TRUE
END TailArgHandler;

(* --- containspattern S PATTERN FROM --- *)

PROCEDURE ContainsPatternArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF containsPatternCount = 0 THEN
    containsPatternS := Ropes.FromString(arg)
  ELSIF containsPatternCount = 1 THEN
    COPY(arg, containsPatternPattern)
  ELSIF containsPatternCount = 2 THEN
    IF Ropes.ContainsPattern(containsPatternS, containsPatternPattern, ParseInt(arg)) THEN
      Out.String("TRUE")
    ELSE
      Out.String("FALSE")
    END;
    Out.Ln
  END;
  INC(containsPatternCount);
  RETURN TRUE
END ContainsPatternArgHandler;

(* --- iterate S --- *)

(* The Visitor RopeTool passes to Ropes.Iterate: print the character and
   keep going -- there is no early-stop scenario to demonstrate from a
   plain "print every character" command, so this always returns TRUE. *)
PROCEDURE PrintCharVisitor(ch: CHAR): BOOLEAN;
BEGIN
  Out.Char(ch); Out.Ln;
  RETURN TRUE
END PrintCharVisitor;

PROCEDURE IterateArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Iterate(Ropes.FromString(arg), PrintCharVisitor);
  RETURN TRUE
END IterateArgHandler;

(* --- iterator S --- *)

(* Same output as iterate above (one character per line), but walking
   with Ropes.NewIterator's Get/Incr instead of Ropes.Iterate's Visitor
   callback -- the other half of Ropes.Mod's two, separate iteration
   APIs (see the module comment there), so each gets its own command
   rather than one standing in for both. *)
PROCEDURE IteratorArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR r: Ropes.Rope; it: Ropes.Iterator; i, len: LONGINT;
BEGIN
  r := Ropes.FromString(arg);
  len := Ropes.Length(r);
  it := Ropes.NewIterator(r, 0);
  FOR i := 0 TO len - 1 DO
    Out.Char(it.Get()); Out.Ln;
    it.Incr
  END;
  RETURN TRUE
END IteratorArgHandler;

(* --- lines FILE --- *)

(* Prints a line's length, a space, and the line. *)
PROCEDURE PrintLine(line: Ropes.Rope);
BEGIN
  Out.Int(Ropes.Length(line), 0); Out.Char(" ");
  Ropes.Write(line); Out.Ln
END PrintLine;

(* The one RopeTool command that reads input, demonstrating
   Ropes.ReadLine (standard input, when FILE is "-") and
   Ropes.ReadLineRider (anything else, opened with Files.Old): each line is
   read whole, however long, without a buffer as long as the line. *)
PROCEDURE LinesArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR f: Files.File; rd: Files.Rider; line: Ropes.Rope;
BEGIN
  IF arg = "-" THEN
    WHILE Ropes.ReadLine(line) DO PrintLine(line) END
  ELSE
    f := Files.Old(arg);
    IF f = NIL THEN
      Out.String('Error: cannot open "'); Out.String(arg); Out.String('"'); Out.Ln;
      HALT(1)
    END;
    Files.Set(rd, f, 0);
    WHILE Ropes.ReadLineRider(rd, line) DO PrintLine(line) END;
    Files.Close(f)
  END;
  RETURN TRUE
END LinesArgHandler;

(* --- readfile FILE --- *)

(* Demonstrates Ropes.ReadFile: the whole file, byte for byte.  Printed
   escaped (Ropes.Escape) so that what makes a byte-exact read different
   from reading line by line -- a CR, a form feed, a 0X, whether there
   is a final line feed -- shows in the output rather than being lost to
   the terminal or to tests/run-tests.sh's trailing-white-space
   stripping. *)
PROCEDURE ReadFileArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR r: Ropes.Rope;
BEGIN
  IF ~Ropes.ReadFile(arg, r) THEN
    Out.String('Error: cannot read "'); Out.String(arg); Out.String('"'); Out.Ln;
    HALT(1)
  END;
  Out.Int(Ropes.Length(r), 0); Out.Char(" ");
  Ropes.Write(Ropes.Escape(r)); Out.Ln;
  RETURN TRUE
END ReadFileArgHandler;

(* --- blit S SRCSTART DST DSTSTART LEN --- *)

(* Demonstrates Ropes.Blit, arguments in its own order: copies LEN
   characters of S from SRCSTART into DST at DSTSTART, then prints DST,
   so the characters of DST that Blit left alone show too.  DST is
   copied into an array of exactly its own length (not an
   ArgParser.String, whose LEN is MaxStringLength + 1 whatever the
   argument's length), so Blit's LEN(dst) check is against DST itself. *)
PROCEDURE BlitArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR i, n: LONGINT;
BEGIN
  IF blitCount = 0 THEN
    blitS := Ropes.FromString(arg)
  ELSIF blitCount = 1 THEN
    blitSrc := ParseInt(arg)
  ELSIF blitCount = 2 THEN
    n := 0;
    WHILE (n < LEN(arg)) & (arg[n] # 0X) DO INC(n) END;
    NEW(blitDst, n);
    FOR i := 0 TO n - 1 DO blitDst[i] := arg[i] END
  ELSIF blitCount = 3 THEN
    blitDstStart := ParseInt(arg)
  ELSIF blitCount = 4 THEN
    Ropes.Blit(blitS, blitSrc, blitDst^, blitDstStart, ParseInt(arg));
    FOR i := 0 TO LEN(blitDst^) - 1 DO Out.Char(blitDst[i]) END;
    Out.Ln
  END;
  INC(blitCount);
  RETURN TRUE
END BlitArgHandler;

(* --- Ported back from the Ada Ropes package --- *)

(* The characters of s up to its 0X, as ASCII lower case, into t: how
   findnocase and countnocase lower their PATTERN, since FindMapped and
   CountMapped map only the rope, never the pattern. *)
PROCEDURE LowerString(s: ARRAY OF CHAR; VAR t: ARRAY OF CHAR);
  VAR i: LONGINT;
BEGIN
  i := 0;
  WHILE (i < LEN(s)) & (s[i] # 0X) & (i < LEN(t) - 1) DO t[i] := Ropes.LowerChar(s[i]); INC(i) END;
  t[i] := 0X
END LowerString;

(* --- replace S POS LEN BY --- *)

PROCEDURE ReplaceArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF replaceCount = 0 THEN
    replaceS := Ropes.FromString(arg)
  ELSIF replaceCount = 1 THEN
    replacePos := ParseInt(arg)
  ELSIF replaceCount = 2 THEN
    replaceLen := ParseInt(arg)
  ELSIF replaceCount = 3 THEN
    Ropes.Write(Ropes.Replace(replaceS, replacePos, replaceLen, Ropes.FromString(arg))); Out.Ln
  END;
  INC(replaceCount);
  RETURN TRUE
END ReplaceArgHandler;

(* --- replacechar S POS CH --- *)

(* Ropes.ReplaceChar traps (HALT) for a POS outside S, as Fetch does; the
   check here reports that as an error instead of a bare trap. *)
PROCEDURE ReplaceCharArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF replaceCharCount = 0 THEN
    replaceCharS := Ropes.FromString(arg)
  ELSIF replaceCharCount = 1 THEN
    replaceCharPos := ParseInt(arg)
  ELSIF replaceCharCount = 2 THEN
    IF (replaceCharPos < 0) OR (replaceCharPos >= Ropes.Length(replaceCharS)) THEN
      Out.String("Error: POS out of range"); Out.Ln;
      HALT(1)
    END;
    Ropes.Write(Ropes.ReplaceChar(replaceCharS, replaceCharPos, arg[0])); Out.Ln
  END;
  INC(replaceCharCount);
  RETURN TRUE
END ReplaceCharArgHandler;

(* --- count S PATTERN --- *)

PROCEDURE CountArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF countCount = 0 THEN
    countS := Ropes.FromString(arg)
  ELSIF countCount = 1 THEN
    Out.Int(Ropes.Count(countS, arg), 0); Out.Ln
  END;
  INC(countCount);
  RETURN TRUE
END CountArgHandler;

(* --- countset S CHARS --- *)

PROCEDURE CountSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR set: Ropes.CharSet;
BEGIN
  IF countSetCount = 0 THEN
    countSetS := Ropes.FromString(arg)
  ELSIF countSetCount = 1 THEN
    Ropes.MakeCharSet(arg, set);
    Out.Int(Ropes.CountSet(countSetS, set), 0); Out.Ln
  END;
  INC(countSetCount);
  RETURN TRUE
END CountSetArgHandler;

(* --- indexset S CHARS FROM / rindexset S CHARS BEFORE --- *)

PROCEDURE IndexSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF indexSetCount = 0 THEN
    indexSetS := Ropes.FromString(arg)
  ELSIF indexSetCount = 1 THEN
    Ropes.MakeCharSet(arg, indexSetSet)
  ELSIF indexSetCount = 2 THEN
    Out.Int(Ropes.IndexSet(indexSetS, indexSetSet, TRUE, ParseInt(arg)), 0); Out.Ln
  END;
  INC(indexSetCount);
  RETURN TRUE
END IndexSetArgHandler;

PROCEDURE RIndexSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF rIndexSetCount = 0 THEN
    rIndexSetS := Ropes.FromString(arg)
  ELSIF rIndexSetCount = 1 THEN
    Ropes.MakeCharSet(arg, rIndexSetSet)
  ELSIF rIndexSetCount = 2 THEN
    Out.Int(Ropes.RIndexSet(rIndexSetS, rIndexSetSet, TRUE, ParseInt(arg)), 0); Out.Ln
  END;
  INC(rIndexSetCount);
  RETURN TRUE
END RIndexSetArgHandler;

(* --- nonblank S FROM / rnonblank S BEFORE --- *)

PROCEDURE NonBlankArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF nonBlankCount = 0 THEN
    nonBlankS := Ropes.FromString(arg)
  ELSIF nonBlankCount = 1 THEN
    Out.Int(Ropes.IndexNonBlank(nonBlankS, ParseInt(arg)), 0); Out.Ln
  END;
  INC(nonBlankCount);
  RETURN TRUE
END NonBlankArgHandler;

PROCEDURE RNonBlankArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF rNonBlankCount = 0 THEN
    rNonBlankS := Ropes.FromString(arg)
  ELSIF rNonBlankCount = 1 THEN
    Out.Int(Ropes.RIndexNonBlank(rNonBlankS, ParseInt(arg)), 0); Out.Ln
  END;
  INC(rNonBlankCount);
  RETURN TRUE
END RNonBlankArgHandler;

(* --- findtoken S CHARS FROM --- *)

(* Prints START LEN: Substring(S, START, LEN) is the token. *)
PROCEDURE FindTokenArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR start, len: LONGINT;
BEGIN
  IF findTokenCount = 0 THEN
    findTokenS := Ropes.FromString(arg)
  ELSIF findTokenCount = 1 THEN
    Ropes.MakeCharSet(arg, findTokenSet)
  ELSIF findTokenCount = 2 THEN
    Ropes.FindToken(findTokenS, findTokenSet, TRUE, ParseInt(arg), start, len);
    Out.Int(start, 0); Out.Char(" "); Out.Int(len, 0); Out.Ln
  END;
  INC(findTokenCount);
  RETURN TRUE
END FindTokenArgHandler;

(* --- translate S FROM TO --- *)

PROCEDURE TranslateArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR m: Ropes.Mapping;
BEGIN
  IF translateCount = 0 THEN
    translateS := Ropes.FromString(arg)
  ELSIF translateCount = 1 THEN
    COPY(arg, translateFrom)
  ELSIF translateCount = 2 THEN
    IF ~Ropes.MakeMapping(translateFrom, arg, m) THEN
      Out.String("Error: FROM and TO must be the same length, with no character repeated in FROM"); Out.Ln;
      HALT(1)
    END;
    Ropes.Write(Ropes.Translate(translateS, m)); Out.Ln
  END;
  INC(translateCount);
  RETURN TRUE
END TranslateArgHandler;

(* --- cmpnocase A B --- *)

PROCEDURE CmpNoCaseArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF cmpNoCaseCount = 0 THEN
    cmpNoCaseA := Ropes.FromString(arg)
  ELSIF cmpNoCaseCount = 1 THEN
    Out.Int(Ropes.CompareNoCase(cmpNoCaseA, Ropes.FromString(arg)), 0); Out.Ln
  END;
  INC(cmpNoCaseCount);
  RETURN TRUE
END CmpNoCaseArgHandler;

(* --- hash S / hashnocase S --- *)

(* The same values GNAT's Ada.Strings.Hash and Hash_Case_Insensitive
   give, as the Ada Ropes package's rope_tool hash and hashci print. *)
PROCEDURE HashArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Out.Int(Ropes.Hash(Ropes.FromString(arg)), 0); Out.Ln;
  RETURN TRUE
END HashArgHandler;

PROCEDURE HashNoCaseArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Out.Int(Ropes.HashNoCase(Ropes.FromString(arg)), 0); Out.Ln;
  RETURN TRUE
END HashNoCaseArgHandler;

(* --- findnocase S PATTERN FROM / countnocase S PATTERN --- *)

(* Ropes.FindMapped and Ropes.CountMapped with Ropes.LowerChar, and PATTERN
   lowered first. *)
PROCEDURE FindNoCaseArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF findNoCaseCount = 0 THEN
    findNoCaseS := Ropes.FromString(arg)
  ELSIF findNoCaseCount = 1 THEN
    LowerString(arg, findNoCasePattern)
  ELSIF findNoCaseCount = 2 THEN
    Out.Int(Ropes.FindMapped(findNoCaseS, findNoCasePattern, ParseInt(arg), Ropes.LowerChar), 0); Out.Ln
  END;
  INC(findNoCaseCount);
  RETURN TRUE
END FindNoCaseArgHandler;

PROCEDURE CountNoCaseArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR pattern: ArgParser.String;
BEGIN
  IF countNoCaseCount = 0 THEN
    countNoCaseS := Ropes.FromString(arg)
  ELSIF countNoCaseCount = 1 THEN
    LowerString(arg, pattern);
    Out.Int(Ropes.CountMapped(countNoCaseS, pattern, Ropes.LowerChar), 0); Out.Ln
  END;
  INC(countNoCaseCount);
  RETURN TRUE
END CountNoCaseArgHandler;

(* --- append S T / prepend S R / hasprefix S P / hassuffix S P /
       matchat S POS P / hasprefixrope S P / hassuffixrope S P /
       matchatrope S POS P --- *)

PROCEDURE WriteBool(b: BOOLEAN);
BEGIN
  IF b THEN Out.String("TRUE") ELSE Out.String("FALSE") END;
  Out.Ln
END WriteBool;

(* Takes the first argument as a rope (or, for prepend, keeps it as
   the string), then, for matchat only, a position, then the last
   argument, and does what kind says: "a" append, "p" prepend, "<"
   hasprefix, ">" hassuffix, "@" matchat; "(" hasprefixrope, ")"
   hassuffixrope and "!" matchatrope, which make P a rope too. *)
PROCEDURE StringArg(kind: CHAR; VAR arg: ARRAY OF CHAR);
BEGIN
  IF stringCount = 0 THEN
    stringS := Ropes.FromString(arg)
  ELSIF (stringCount = 1) & ((kind = "@") OR (kind = "!")) THEN
    stringPos := ParseInt(arg)
  ELSIF (stringCount = 1) OR (stringCount = 2) & ((kind = "@") OR (kind = "!")) THEN
    IF kind = "a" THEN Ropes.Write(Ropes.AppendString(stringS, arg)); Out.Ln
    ELSIF kind = "p" THEN Ropes.Write(Ropes.Cat(stringS, Ropes.FromString(arg))); Out.Ln
    ELSIF kind = "<" THEN WriteBool(Ropes.HasPrefix(stringS, arg))
    ELSIF kind = ">" THEN WriteBool(Ropes.HasSuffix(stringS, arg))
    ELSIF kind = "(" THEN WriteBool(Ropes.HasPrefixRope(stringS, Ropes.FromString(arg)))
    ELSIF kind = ")" THEN WriteBool(Ropes.HasSuffixRope(stringS, Ropes.FromString(arg)))
    ELSIF kind = "!" THEN WriteBool(Ropes.MatchAtRope(stringS, stringPos, Ropes.FromString(arg)))
    ELSE WriteBool(Ropes.MatchAt(stringS, stringPos, arg))
    END
  END;
  INC(stringCount)
END StringArg;

PROCEDURE AppendArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg("a", arg); RETURN TRUE
END AppendArgHandler;

(* prepend S R prints PrependString(S, R): R is a rope, so it is the
   second argument that is made into one. *)
PROCEDURE PrependArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF stringCount = 0 THEN
    COPY(arg, prependS)
  ELSIF stringCount = 1 THEN
    Ropes.Write(Ropes.PrependString(prependS, Ropes.FromString(arg))); Out.Ln
  END;
  INC(stringCount);
  RETURN TRUE
END PrependArgHandler;

PROCEDURE HasPrefixArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg("<", arg); RETURN TRUE
END HasPrefixArgHandler;

PROCEDURE HasSuffixArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg(">", arg); RETURN TRUE
END HasSuffixArgHandler;

PROCEDURE MatchAtArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg("@", arg); RETURN TRUE
END MatchAtArgHandler;

PROCEDURE HasPrefixRopeArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg("(", arg); RETURN TRUE
END HasPrefixRopeArgHandler;

PROCEDURE HasSuffixRopeArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg(")", arg); RETURN TRUE
END HasSuffixRopeArgHandler;

PROCEDURE MatchAtRopeArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  StringArg("!", arg); RETURN TRUE
END MatchAtRopeArgHandler;

(* --- fromint N --- *)

(* s as a HUGEINT: an optional "-", then decimal digits, nothing else.
   HALTs if it is not one or is out of range.  Accumulates negatively,
   so MIN(HUGEINT) parses, and checks each step against constants
   rather than a DIV of a negative number, which voc gets wrong near
   MIN(HUGEINT). *)
PROCEDURE ParseHuge(VAR s: ARRAY OF CHAR): HUGEINT;
  VAR i: LONGINT; x, d, limit: HUGEINT; neg, ok: BOOLEAN;
BEGIN
  limit := MAX(HUGEINT) DIV 10;
  i := 0; x := 0;
  neg := s[0] = "-";
  IF neg THEN i := 1 END;
  ok := (i < LEN(s)) & (s[i] >= "0") & (s[i] <= "9");
  WHILE ok & (i < LEN(s)) & (s[i] # 0X) DO
    IF (s[i] < "0") OR (s[i] > "9") THEN
      ok := FALSE
    ELSE
      d := ORD(s[i]) - ORD("0");
      IF (x < -limit) OR (x = -limit) & (d > 8) THEN ok := FALSE
      ELSE x := x * 10 - d
      END;
      INC(i)
    END
  END;
  IF ok & ~neg & (x = MIN(HUGEINT)) THEN ok := FALSE END;
  IF ~ok THEN
    Out.String("Error: not an integer in range: "); Out.String(s); Out.Ln;
    HALT(1)
  END;
  IF neg THEN RETURN x END;
  RETURN -x
END ParseHuge;

PROCEDURE FromIntArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.FromInt(ParseHuge(arg))); Out.Ln;
  RETURN TRUE
END FromIntArgHandler;

(* --- tochars S --- *)

PROCEDURE ToCharsArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR c: Ropes.Chars;
BEGIN
  c := Ropes.ToChars(Ropes.FromString(arg));
  Out.Int(LEN(c^), 0); Out.String(" "); Out.String(c^); Out.Ln;
  RETURN TRUE
END ToCharsArgHandler;

(* --- Phase E1.3: join, catsep, replaceall, padleft, padright, build,
   parseint, splitlines, utf8len, longestrun, collapse, enclose, wrap, wrap8,
   sort; and from Phase E1.4, padleft8, padright8 and wrapset ---

   Each of these collects its arguments in args, through Collect, and
   acts once it has the last one. *)

(* Keeps arg as the next argument, and says whether it makes n. *)
PROCEDURE Collect(VAR arg: ARRAY OF CHAR; n: INTEGER): BOOLEAN;
BEGIN
  IF argCount < LEN(args) THEN COPY(arg, args[argCount]) END;
  INC(argCount);
  RETURN argCount = n
END Collect;

(* Prints each of p's n pieces on a line of its own, escaped, after a
   line with n. *)
PROCEDURE PrintPieces(p: Ropes.Pieces);
  VAR i, n: LONGINT;
BEGIN
  IF p = NIL THEN n := 0 ELSE n := LEN(p^) END;
  Out.Int(n, 0); Out.Ln;
  FOR i := 0 TO n - 1 DO Ropes.Write(Ropes.Escape(p[i])); Out.Ln END
END PrintPieces;

PROCEDURE JoinArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 5) THEN
    Ropes.Write(Ropes.Join(Ropes.SplitArray(Ropes.FromString(args[0]), args[1]),
      ParseInt(args[2]), ParseInt(args[3]), args[4])); Out.Ln
  END;
  RETURN TRUE
END JoinArgHandler;

PROCEDURE CatSepArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.CatSep(Ropes.FromString(args[0]), args[1], Ropes.FromString(args[2]))); Out.Ln
  END;
  RETURN TRUE
END CatSepArgHandler;

PROCEDURE ReplaceAllArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.ReplaceAll(Ropes.FromString(args[0]), args[1], Ropes.FromString(args[2]))); Out.Ln
  END;
  RETURN TRUE
END ReplaceAllArgHandler;

PROCEDURE PadLeftArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.PadLeft(Ropes.FromString(args[0]), ParseInt(args[1]), args[2][0])); Out.Ln
  END;
  RETURN TRUE
END PadLeftArgHandler;

PROCEDURE PadRightArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.PadRight(Ropes.FromString(args[0]), ParseInt(args[1]), args[2][0])); Out.Ln
  END;
  RETURN TRUE
END PadRightArgHandler;

(* padleft8 and padright8: padleft and padright measuring UTF-8
   characters, with PadLeftMeasured and PadRightMeasured. *)
PROCEDURE PadLeft8ArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.PadLeftMeasured(Ropes.FromString(args[0]), ParseInt(args[1]), args[2][0], Ropes.Utf8Length)); Out.Ln
  END;
  RETURN TRUE
END PadLeft8ArgHandler;

PROCEDURE PadRight8ArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.PadRightMeasured(Ropes.FromString(args[0]), ParseInt(args[1]), args[2][0], Ropes.Utf8Length)); Out.Ln
  END;
  RETURN TRUE
END PadRight8ArgHandler;

(* build CH S N R: PutChar, PutString, PutInt and PutRope, in that
   order, into one Builder, and prints what Built gives. *)
PROCEDURE BuildArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR b: Ropes.Builder;
BEGIN
  IF Collect(arg, 4) THEN
    Ropes.StartBuilder(b);
    Ropes.PutChar(b, args[0][0]);
    Ropes.PutString(b, args[1]);
    Ropes.PutInt(b, ParseHuge(args[2]));
    Ropes.PutRope(b, Ropes.FromString(args[3]));
    Ropes.Write(Ropes.Built(b)); Out.Ln
  END;
  RETURN TRUE
END BuildArgHandler;

PROCEDURE ParseIntArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR v: HUGEINT; next: LONGINT;
BEGIN
  IF Collect(arg, 2) THEN
    v := Ropes.ParseInt(Ropes.FromString(args[0]), ParseInt(args[1]), next);
    Ropes.Write(Ropes.FromInt(v)); Out.Char(" "); Out.Int(next, 0); Out.Ln
  END;
  RETURN TRUE
END ParseIntArgHandler;

PROCEDURE SplitLinesArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR r: Ropes.Rope;
BEGIN
  IF ~Ropes.ReadFile(arg, r) THEN
    Out.String('Error: cannot read "'); Out.String(arg); Out.String('"'); Out.Ln;
    HALT(1)
  END;
  PrintPieces(Ropes.Lines(r));
  RETURN TRUE
END SplitLinesArgHandler;

PROCEDURE Utf8LenArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Out.Int(Ropes.Utf8Length(Ropes.FromString(arg)), 0); Out.Ln;
  RETURN TRUE
END Utf8LenArgHandler;

PROCEDURE LongestRunArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 2) THEN
    Out.Int(Ropes.LongestRun(Ropes.FromString(args[0]), args[1][0]), 0); Out.Ln
  END;
  RETURN TRUE
END LongestRunArgHandler;

PROCEDURE CollapseArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  Ropes.Write(Ropes.CollapseBlanks(Ropes.FromString(arg))); Out.Ln;
  RETURN TRUE
END CollapseArgHandler;

PROCEDURE EncloseArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.Write(Ropes.Enclose(Ropes.FromString(args[0]), args[1], args[2])); Out.Ln
  END;
  RETURN TRUE
END EncloseArgHandler;

(* Prints p's lines, each between "|"s so that its ends show. *)
PROCEDURE PrintWrapped(p: Ropes.Pieces);
  VAR i: LONGINT;
BEGIN
  FOR i := 0 TO LEN(p^) - 1 DO
    Out.Char("|"); Ropes.Write(p[i]); Out.Char("|"); Out.Ln
  END
END PrintWrapped;

(* wrap S WIDTH prints the lines of Wrap(S, WIDTH, NIL); wrap8 measures
   with Utf8Length. *)
PROCEDURE WrapLines(measure: Ropes.Measure);
BEGIN
  PrintWrapped(Ropes.Wrap(Ropes.FromString(args[0]), ParseInt(args[1]), measure))
END WrapLines;

(* wrapset S CHARS WIDTH prints the lines of WrapSet(S, CHARS, WIDTH,
   NIL). *)
PROCEDURE WrapSetArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR set: Ropes.CharSet;
BEGIN
  IF Collect(arg, 3) THEN
    Ropes.MakeCharSet(args[1], set);
    PrintWrapped(Ropes.WrapSet(Ropes.FromString(args[0]), set, ParseInt(args[2]), NIL))
  END;
  RETURN TRUE
END WrapSetArgHandler;

PROCEDURE WrapArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 2) THEN WrapLines(NIL) END;
  RETURN TRUE
END WrapArgHandler;

PROCEDURE Wrap8ArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
BEGIN
  IF Collect(arg, 2) THEN WrapLines(Ropes.Utf8Length) END;
  RETURN TRUE
END Wrap8ArgHandler;

PROCEDURE RopeLess(a, b: Ropes.Rope): BOOLEAN;
BEGIN
  RETURN Ropes.Compare(a, b) < 0
END RopeLess;

PROCEDURE SortArgHandler*(startIdx: INTEGER; VAR arg: ARRAY OF CHAR): BOOLEAN;
  VAR p: Ropes.Pieces;
BEGIN
  IF Collect(arg, 2) THEN
    p := Ropes.SplitArray(Ropes.FromString(args[0]), args[1]);
    Ropes.Sort(p, 0, LEN(p^), RopeLess);
    Ropes.Write(Ropes.Join(p, 0, LEN(p^), args[1])); Out.Ln
  END;
  RETURN TRUE
END SortArgHandler;

BEGIN
  catCount := 0; argCount := 0;
  replaceCount := 0; replaceCharCount := 0; countCount := 0; countSetCount := 0;
  indexSetCount := 0; rIndexSetCount := 0; trimSetCount := 0; stringCount := 0; nonBlankCount := 0; rNonBlankCount := 0;
  findTokenCount := 0; translateCount := 0; cmpNoCaseCount := 0; findNoCaseCount := 0; countNoCaseCount := 0;
  subCount := 0;
  fetchCount := 0;
  cmpCount := 0;
  findCount := 0;
  repeatCount := 0;
  insertCount := 0;
  removeCount := 0;
  rfindCount := 0;
  splitCount := 0;
  makeCount := 0;
  bigCatCount := 0;
  indexCharCount := 0;
  rIndexCharCount := 0;
  containsCount := 0;
  overwriteCount := 0;
  headCount := 0;
  tailCount := 0;
  containsPatternCount := 0;
  blitCount := 0;

  catParser := ArgParser.NewParser("cat A B  Print the concatenation of A and B.", CatArgHandler);
  subParser := ArgParser.NewParser("sub S START LEN  Print the substring of S from START, LEN characters.", SubArgHandler);
  lenParser := ArgParser.NewParser("len S  Print the length of S.", LenArgHandler);
  fetchParser := ArgParser.NewParser("fetch S I  Print the character of S at index I.", FetchArgHandler);
  cmpParser := ArgParser.NewParser("cmp A B  Print -1, 0 or 1: how A compares to B.", CmpArgHandler);
  findParser := ArgParser.NewParser("find S PATTERN FROM  Print the index of PATTERN in S at or after FROM, or -1.", FindArgHandler);
  repeatParser := ArgParser.NewParser("repeat S N  Print N concatenated copies of S.", RepeatArgHandler);
  insertParser := ArgParser.NewParser("insert S POS INS  Print S with INS inserted before index POS.", InsertArgHandler);
  removeParser := ArgParser.NewParser("remove S POS LEN  Print S with LEN characters removed starting at POS.", RemoveArgHandler);
  rfindParser := ArgParser.NewParser("rfind S PATTERN BEFORE  Print the index of the last PATTERN in S at or before BEFORE, or -1.", RFindArgHandler);
  splitParser := ArgParser.NewParser("split S SEP  Print each piece of S split on SEP, one per line.", SplitArgHandler);
  trimParser := ArgParser.NewParser("trim S  Print S with leading and trailing whitespace removed.", TrimArgHandler);
  trimLeftParser := ArgParser.NewParser("triml S  Print S with leading whitespace removed.", TrimLeftArgHandler);
  trimRightParser := ArgParser.NewParser("trimr S  Print S with trailing whitespace removed.", TrimRightArgHandler);
  trimSetParser := ArgParser.NewParser(
    "trimset S CHARS  Print S with leading and trailing characters that are any of CHARS removed.",
    TrimSetArgHandler);
  trimLeftSetParser := ArgParser.NewParser(
    "trimlset S CHARS  Print S with leading characters that are any of CHARS removed.",
    TrimLeftSetArgHandler);
  trimRightSetParser := ArgParser.NewParser(
    "trimrset S CHARS  Print S with trailing characters that are any of CHARS removed.",
    TrimRightSetArgHandler);
  upperParser := ArgParser.NewParser("upper S  Print S with ASCII letters uppercased.", UpperArgHandler);
  lowerParser := ArgParser.NewParser("lower S  Print S with ASCII letters lowercased.", LowerArgHandler);
  capitalizeParser := ArgParser.NewParser("capitalize S  Print S with its first character uppercased (ASCII only).", CapitalizeArgHandler);
  uncapitalizeParser := ArgParser.NewParser("uncapitalize S  Print S with its first character lowercased (ASCII only).", UncapitalizeArgHandler);
  escapedParser := ArgParser.NewParser("escaped S  Print S with special and non-printable characters escaped.", EscapedArgHandler);
  makeParser := ArgParser.NewParser("make LEN CH  Print a rope of LEN copies of CH.", MakeArgHandler);
  bigCatParser := ArgParser.NewParser("bigcat N1 CH1 N2 CH2  Print the length of N1 copies of CH1 concatenated with N2 copies of CH2.", BigCatArgHandler);
  indexCharParser := ArgParser.NewParser("indexchar S CH FROM  Print the index of CH in S at or after FROM, or -1.", IndexCharArgHandler);
  rIndexCharParser := ArgParser.NewParser("rindexchar S CH BEFORE  Print the index of CH in S at or before BEFORE, or -1.", RIndexCharArgHandler);
  containsParser := ArgParser.NewParser("contains S CH FROM  Print TRUE or FALSE: whether CH occurs in S at or after FROM.", ContainsArgHandler);
  overwriteParser := ArgParser.NewParser("overwrite S POS NEW  Print S with the characters from POS replaced by NEW.", OverwriteArgHandler);
  headParser :=
    ArgParser.NewParser("head S COUNT PAD  Print the first COUNT characters of S, padded with PAD if COUNT exceeds Length(S).", HeadArgHandler);
  tailParser :=
    ArgParser.NewParser("tail S COUNT PAD  Print the last COUNT characters of S, padded with PAD if COUNT exceeds Length(S).", TailArgHandler);
  containsPatternParser := ArgParser.NewParser(
    "containspattern S PATTERN FROM  Print TRUE or FALSE: whether PATTERN occurs in S at or after FROM.", ContainsPatternArgHandler);
  iterateParser := ArgParser.NewParser("iterate S  Print each character of S, one per line, via Ropes.Iterate.", IterateArgHandler);
  iteratorParser :=
    ArgParser.NewParser("iterator S  Print each character of S, one per line, via Ropes.NewIterator/Get/Incr.", IteratorArgHandler);
  linesParser := ArgParser.NewParser(
    "lines FILE  Read FILE (standard input if FILE is -) and print each line's length, a space, and the line.", LinesArgHandler);
  blitParser := ArgParser.NewParser(
    "blit S SRCSTART DST DSTSTART LEN  Print DST with LEN characters of S from SRCSTART copied into it at DSTSTART.", BlitArgHandler);
  readFileParser := ArgParser.NewParser(
    "readfile FILE  Read all of FILE, byte for byte, and print its length, a space, and its contents escaped.", ReadFileArgHandler);

  replaceParser := ArgParser.NewParser(
    "replace S POS LEN BY  Print S with the LEN characters at POS replaced by BY.", ReplaceArgHandler);
  replaceCharParser := ArgParser.NewParser(
    "replacechar S POS CH  Print S with the character at POS replaced by CH.", ReplaceCharArgHandler);
  countParser := ArgParser.NewParser(
    "count S PATTERN  Print the number of non-overlapping occurrences of PATTERN in S.", CountArgHandler);
  countSetParser := ArgParser.NewParser(
    "countset S CHARS  Print the number of characters of S that are any of CHARS.", CountSetArgHandler);
  indexSetParser := ArgParser.NewParser(
    "indexset S CHARS FROM  Print the index of the first character of S at or after FROM that is any of CHARS, or -1.",
    IndexSetArgHandler);
  rIndexSetParser := ArgParser.NewParser(
    "rindexset S CHARS BEFORE  Print the index of the last character of S at or before BEFORE that is any of CHARS, or -1.",
    RIndexSetArgHandler);
  nonBlankParser := ArgParser.NewParser(
    "nonblank S FROM  Print the index of the first non-space character of S at or after FROM, or -1.", NonBlankArgHandler);
  rNonBlankParser := ArgParser.NewParser(
    "rnonblank S BEFORE  Print the index of the last non-space character of S at or before BEFORE, or -1.", RNonBlankArgHandler);
  findTokenParser := ArgParser.NewParser(
    "findtoken S CHARS FROM  Print START LEN: the first run of characters of S at or after FROM that are any of CHARS.",
    FindTokenArgHandler);
  translateParser := ArgParser.NewParser(
    "translate S FROM TO  Print S with each character in FROM replaced by the one at the same place in TO.", TranslateArgHandler);
  cmpNoCaseParser := ArgParser.NewParser(
    "cmpnocase A B  Print -1, 0 or 1: how A compares to B, ignoring ASCII case.", CmpNoCaseArgHandler);
  hashParser := ArgParser.NewParser("hash S  Print the hash of S.", HashArgHandler);
  hashNoCaseParser := ArgParser.NewParser("hashnocase S  Print the hash of S, ignoring ASCII case.", HashNoCaseArgHandler);
  findNoCaseParser := ArgParser.NewParser(
    "findnocase S PATTERN FROM  Print the index of PATTERN in S at or after FROM, ignoring ASCII case, or -1.",
    FindNoCaseArgHandler);
  countNoCaseParser := ArgParser.NewParser(
    "countnocase S PATTERN  Print the number of non-overlapping occurrences of PATTERN in S, ignoring ASCII case.",
    CountNoCaseArgHandler);
  appendParser := ArgParser.NewParser("append S T  Print S followed by T, via AppendString.", AppendArgHandler);
  prependParser := ArgParser.NewParser("prepend S R  Print S followed by R, via PrependString.", PrependArgHandler);
  fromIntParser := ArgParser.NewParser("fromint N  Print the 64-bit integer N in decimal, via FromInt.", FromIntArgHandler);
  hasPrefixParser := ArgParser.NewParser("hasprefix S P  Print TRUE or FALSE: whether S begins with P.", HasPrefixArgHandler);
  hasSuffixParser := ArgParser.NewParser("hassuffix S P  Print TRUE or FALSE: whether S ends with P.", HasSuffixArgHandler);
  matchAtParser := ArgParser.NewParser("matchat S POS P  Print TRUE or FALSE: whether P occurs in S at POS.", MatchAtArgHandler);
  hasPrefixRopeParser := ArgParser.NewParser("hasprefixrope S P  Print TRUE or FALSE: hasprefix with P as a rope.", HasPrefixRopeArgHandler);
  hasSuffixRopeParser := ArgParser.NewParser("hassuffixrope S P  Print TRUE or FALSE: hassuffix with P as a rope.", HasSuffixRopeArgHandler);
  matchAtRopeParser := ArgParser.NewParser("matchatrope S POS P  Print TRUE or FALSE: matchat with P as a rope.", MatchAtRopeArgHandler);
  toCharsParser := ArgParser.NewParser(
    "tochars S  Print the length of ToChars(S), which counts the 0X it ends with, a space, and its characters.",
    ToCharsArgHandler);
  joinParser := ArgParser.NewParser(
    "join S SPLIT FROM N SEP  Print N of the pieces of S split on SPLIT, from piece FROM on, joined with SEP.",
    JoinArgHandler);
  catSepParser := ArgParser.NewParser("catsep R SEP S  Print R, SEP and S; just S if R is empty.", CatSepArgHandler);
  replaceAllParser := ArgParser.NewParser("replaceall S PATTERN BY  Print S with every PATTERN replaced by BY.", ReplaceAllArgHandler);
  padLeftParser := ArgParser.NewParser("padleft S WIDTH CH  Print S with CH before it to make it WIDTH long.", PadLeftArgHandler);
  padRightParser := ArgParser.NewParser("padright S WIDTH CH  Print S with CH after it to make it WIDTH long.", PadRightArgHandler);
  padLeft8Parser := ArgParser.NewParser("padleft8 S WIDTH CH  As padleft, but measuring UTF-8 characters rather than bytes.", PadLeft8ArgHandler);
  padRight8Parser := ArgParser.NewParser("padright8 S WIDTH CH  As padright, but measuring UTF-8 characters rather than bytes.", PadRight8ArgHandler);
  buildParser := ArgParser.NewParser(
    "build CH S N R  Print what a Builder holds after PutChar CH, PutString S, PutInt N and PutRope R.",
    BuildArgHandler);
  parseIntParser := ArgParser.NewParser(
    "parseint S FROM  Print the integer ParseInt reads in S at FROM and the position after it; 0 and FROM if none.",
    ParseIntArgHandler);
  splitLinesParser := ArgParser.NewParser(
    "splitlines FILE  Print the number of Lines in FILE, then each line, escaped.",
    SplitLinesArgHandler);
  utf8LenParser := ArgParser.NewParser("utf8len S  Print the number of UTF-8 characters in S.", Utf8LenArgHandler);
  longestRunParser := ArgParser.NewParser("longestrun S CH  Print the length of the longest run of CH in S.", LongestRunArgHandler);
  collapseParser := ArgParser.NewParser(
    "collapse S  Print S with each run of whitespace made one space, none at either end.",
    CollapseArgHandler);
  encloseParser := ArgParser.NewParser("enclose S L R  Print L, S and R.", EncloseArgHandler);
  wrapParser := ArgParser.NewParser("wrap S WIDTH  Print the words of S filled into lines WIDTH wide, each between |s.", WrapArgHandler);
  wrap8Parser := ArgParser.NewParser("wrap8 S WIDTH  As wrap, but measuring UTF-8 characters rather than bytes.", Wrap8ArgHandler);
  wrapSetParser := ArgParser.NewParser("wrapset S CHARS WIDTH  As wrap, but breaking only at the characters in CHARS.", WrapSetArgHandler);
  sortParser := ArgParser.NewParser("sort S SEP  Print the pieces of S split on SEP, sorted, joined with SEP.", SortArgHandler);

  parser := ArgParser.NewParser("ropetool [options] command arguments...", TopArgHandler);
  parser.AddOption(ArgParser.MakeOption("h", "help", "Display help message and exit.", DoHelp));
  parser.AddCommand(ArgParser.MakeCommand("cat", catParser));
  parser.AddCommand(ArgParser.MakeCommand("sub", subParser));
  parser.AddCommand(ArgParser.MakeCommand("len", lenParser));
  parser.AddCommand(ArgParser.MakeCommand("fetch", fetchParser));
  parser.AddCommand(ArgParser.MakeCommand("cmp", cmpParser));
  parser.AddCommand(ArgParser.MakeCommand("find", findParser));
  parser.AddCommand(ArgParser.MakeCommand("repeat", repeatParser));
  parser.AddCommand(ArgParser.MakeCommand("insert", insertParser));
  parser.AddCommand(ArgParser.MakeCommand("remove", removeParser));
  parser.AddCommand(ArgParser.MakeCommand("rfind", rfindParser));
  parser.AddCommand(ArgParser.MakeCommand("split", splitParser));
  parser.AddCommand(ArgParser.MakeCommand("trim", trimParser));
  parser.AddCommand(ArgParser.MakeCommand("triml", trimLeftParser));
  parser.AddCommand(ArgParser.MakeCommand("trimr", trimRightParser));
  parser.AddCommand(ArgParser.MakeCommand("trimset", trimSetParser));
  parser.AddCommand(ArgParser.MakeCommand("trimlset", trimLeftSetParser));
  parser.AddCommand(ArgParser.MakeCommand("trimrset", trimRightSetParser));
  parser.AddCommand(ArgParser.MakeCommand("upper", upperParser));
  parser.AddCommand(ArgParser.MakeCommand("lower", lowerParser));
  parser.AddCommand(ArgParser.MakeCommand("capitalize", capitalizeParser));
  parser.AddCommand(ArgParser.MakeCommand("uncapitalize", uncapitalizeParser));
  parser.AddCommand(ArgParser.MakeCommand("escaped", escapedParser));
  parser.AddCommand(ArgParser.MakeCommand("make", makeParser));
  parser.AddCommand(ArgParser.MakeCommand("bigcat", bigCatParser));
  parser.AddCommand(ArgParser.MakeCommand("indexchar", indexCharParser));
  parser.AddCommand(ArgParser.MakeCommand("rindexchar", rIndexCharParser));
  parser.AddCommand(ArgParser.MakeCommand("contains", containsParser));
  parser.AddCommand(ArgParser.MakeCommand("overwrite", overwriteParser));
  parser.AddCommand(ArgParser.MakeCommand("head", headParser));
  parser.AddCommand(ArgParser.MakeCommand("tail", tailParser));
  parser.AddCommand(ArgParser.MakeCommand("containspattern", containsPatternParser));
  parser.AddCommand(ArgParser.MakeCommand("iterate", iterateParser));
  parser.AddCommand(ArgParser.MakeCommand("iterator", iteratorParser));
  parser.AddCommand(ArgParser.MakeCommand("lines", linesParser));
  parser.AddCommand(ArgParser.MakeCommand("readfile", readFileParser));
  parser.AddCommand(ArgParser.MakeCommand("blit", blitParser));
  parser.AddCommand(ArgParser.MakeCommand("replace", replaceParser));
  parser.AddCommand(ArgParser.MakeCommand("replacechar", replaceCharParser));
  parser.AddCommand(ArgParser.MakeCommand("count", countParser));
  parser.AddCommand(ArgParser.MakeCommand("countset", countSetParser));
  parser.AddCommand(ArgParser.MakeCommand("indexset", indexSetParser));
  parser.AddCommand(ArgParser.MakeCommand("rindexset", rIndexSetParser));
  parser.AddCommand(ArgParser.MakeCommand("nonblank", nonBlankParser));
  parser.AddCommand(ArgParser.MakeCommand("rnonblank", rNonBlankParser));
  parser.AddCommand(ArgParser.MakeCommand("findtoken", findTokenParser));
  parser.AddCommand(ArgParser.MakeCommand("translate", translateParser));
  parser.AddCommand(ArgParser.MakeCommand("cmpnocase", cmpNoCaseParser));
  parser.AddCommand(ArgParser.MakeCommand("hash", hashParser));
  parser.AddCommand(ArgParser.MakeCommand("hashnocase", hashNoCaseParser));
  parser.AddCommand(ArgParser.MakeCommand("findnocase", findNoCaseParser));
  parser.AddCommand(ArgParser.MakeCommand("countnocase", countNoCaseParser));
  parser.AddCommand(ArgParser.MakeCommand("append", appendParser));
  parser.AddCommand(ArgParser.MakeCommand("prepend", prependParser));
  parser.AddCommand(ArgParser.MakeCommand("fromint", fromIntParser));
  parser.AddCommand(ArgParser.MakeCommand("hasprefix", hasPrefixParser));
  parser.AddCommand(ArgParser.MakeCommand("hassuffix", hasSuffixParser));
  parser.AddCommand(ArgParser.MakeCommand("matchat", matchAtParser));
  parser.AddCommand(ArgParser.MakeCommand("hasprefixrope", hasPrefixRopeParser));
  parser.AddCommand(ArgParser.MakeCommand("hassuffixrope", hasSuffixRopeParser));
  parser.AddCommand(ArgParser.MakeCommand("matchatrope", matchAtRopeParser));
  parser.AddCommand(ArgParser.MakeCommand("tochars", toCharsParser));
  parser.AddCommand(ArgParser.MakeCommand("join", joinParser));
  parser.AddCommand(ArgParser.MakeCommand("catsep", catSepParser));
  parser.AddCommand(ArgParser.MakeCommand("replaceall", replaceAllParser));
  parser.AddCommand(ArgParser.MakeCommand("padleft", padLeftParser));
  parser.AddCommand(ArgParser.MakeCommand("padright", padRightParser));
  parser.AddCommand(ArgParser.MakeCommand("padleft8", padLeft8Parser));
  parser.AddCommand(ArgParser.MakeCommand("padright8", padRight8Parser));
  parser.AddCommand(ArgParser.MakeCommand("build", buildParser));
  parser.AddCommand(ArgParser.MakeCommand("parseint", parseIntParser));
  parser.AddCommand(ArgParser.MakeCommand("splitlines", splitLinesParser));
  parser.AddCommand(ArgParser.MakeCommand("utf8len", utf8LenParser));
  parser.AddCommand(ArgParser.MakeCommand("longestrun", longestRunParser));
  parser.AddCommand(ArgParser.MakeCommand("collapse", collapseParser));
  parser.AddCommand(ArgParser.MakeCommand("enclose", encloseParser));
  parser.AddCommand(ArgParser.MakeCommand("wrap", wrapParser));
  parser.AddCommand(ArgParser.MakeCommand("wrap8", wrap8Parser));
  parser.AddCommand(ArgParser.MakeCommand("wrapset", wrapSetParser));
  parser.AddCommand(ArgParser.MakeCommand("sort", sortParser));

  parser.ParseArguments(1)
END RopeTool.
