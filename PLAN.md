# PLAN.md

Planned work on `Ropes.Mod`, in two sections:

- **Enhancements**: new functionality. Each effort is its own
  subsection, numbered E1, E2, E3, ...
- **Bug Fixes**: defects found in Ropes, numbered B1, B2, B3, ...

How the numbering works:

- An ID is never reused or renumbered, even after its work is done or
  dropped, so commit messages and notes can cite it.
- A phase is written as the effort's ID plus the phase number:
  Phase E1.2 is phase 2 of E1. A bug fix big enough to need phases
  uses the same scheme: Phase B3.1.
- An item within a phase adds a letter: E1.2a.
- Heading levels are fixed:

  | Level   | Holds                                                    |
  |---------|----------------------------------------------------------|
  | `##`    | the sections: Conventions, Enhancements and Bug Fixes    |
  | `###`   | one effort: `Enhancement E1: ...` or `Bug B1: ...`       |
  | `####`  | a phase, `Phase E1.2: ...`, or another part of an effort |
  | `#####` | an item within a phase: `E1.2a. ...`                     |

## Conventions for changes to `Ropes.Mod`

These come from `AGENTS.md`:

- Positions are 0-based, out-of-range arguments clamp, "not found" is
  -1, and the empty rope is NIL.
- Operations are plain procedures, never type-bound.
- Callbacks are procedure types.
- No `Fetch` per character. Walk leaves with `StartWalk`/`NextLeaf`,
  `IterateChunks` or `Blit`.
- Guard every `LONGINT` sum against overflow.

For each new operation:

1. Write a doc comment and add the operation to the module comment's
   list.
2. Add `RopeTest` checks against a naive `Fetch` oracle. Cover
   left-deep, right-deep and `Balance`d trees built from leaves longer
   than `ShortLeafLength`.
3. Prove each check can fail by planting the bug and watching the
   exit status.
4. Add a `RopeTool` command where the arguments can be given as
   strings.
5. Regenerate `tests/rope-selftest.test`, `rope-help.test` and
   `rope-unknown-command.test` from real runs.
6. Run `make test`, `make -f pocGNUmakefile test-poc` and
   `make install`. Then run `make -f pocGNUmakefile install`, so the
   other repos see the change.

## Enhancements

### Enhancement E1: Moving rope functionality from Ropes clients into Ropes itself

Moves rope functionality that the projects using `Ropes` have written
for themselves into `Ropes.Mod`.

#### E1 Background

On 2026-12-10, every Oberon project of the user's that imports `Ropes` was
surveyed for rope helpers that belong in the module itself. Seven projects
import it:

- `podoc`
- `mppic`
- `obesm2_fmt2`, `pobesm2_fmt2` and `besm2_cg_po`.
  Their shared modules (`Besm2Text`, `Besm2Layout`, `Besm2Out`, ...)
  are copies of each other: identical in `pobesm2_fmt2` and
  `besm2_cg_po`, and older voc forks in `obesm2_fmt2`. So each helper
  below exists three times.
- `ova_fmt_po` and `ova_cg_po`. Their shared modules
  (`OvaText`, `OvaCommon`, `OvaInline`, `OvaOut`, `OvaEntities`) are
  identical, so each helper exists twice.

`Besm2Text.Mod` calls itself "what this program needs of text that
Ropes doesn't have", which says a lot about what this plan is for.

Call counts were taken with `grep` and are approximate. Line numbers
are from the survey and will drift.

#### E1 Order

Do the phases in order: Phase E1.1, Phase E1.2, Phase E1.3, then
Phase E1.4. Finish each phase, including `make install` and
`make -f pocGNUmakefile install`, before starting the next. No caller
is migrated until Phase E1.4, when everything it needs is already
installed.

Record what was ported and what was skipped, with the reason, in the
commit message. Where an addition corresponds to something in the Ada
port (<https://github.com/tkurtbond/ada-ropes>), note it in that port's
`PLAN.md` too.

#### Phase E1.1: Fix `Trim` in Ropes itself

`TrimLeft` and `TrimRight` (`Ropes.Mod:1701`, `:1711`) are
`Fetch`-per-character loops. That breaks the module's own rule.

- [x] Add a module-level whitespace `CharSet` holding space, tab, LF,
      FF and CR, initialised in the module body. It is the exported
      read-only `Whitespace-`, the Ada package's `Whitespace`.
- [x] Rewrite `TrimLeft` with `IndexSet(r, ws, FALSE, 0)` and
      `TrimRight` with `RIndexSet(r, ws, FALSE, Length(r) - 1)`.
- [x] Add `TrimSet*`, `TrimLeftSet*` and `TrimRightSet*`, each taking
      `(r: Rope; VAR set: CharSet): Rope`, and build `Trim`/`TrimLeft`/
      `TrimRight` on them. `RopeTool` has `trimset`, `trimlset` and
      `trimrset S CHARS`.

`TrimSet` replaces these helpers:

- `Besm2Text.Trim` (×3) and `OvaText.Trim` (×2), which exist because
  `Ropes.Trim` also strips form feeds;
- `OvaForm.TrimLeading` and `OvaForm.TrimTrailing`;
- the trailing-LF strippers in `OvaFmt.Mod:97` and
  `OvaEntities.Mod:294`.

#### Phase E1.2: The four most valuable additions

Done. All four are in `Ropes.Mod`, with `PrependString` and `MatchAt`
too, and `RopeTool` has `append`, `prepend`, `fromint`, `hasprefix`,
`hassuffix`, `matchat` and `tochars`. The `PicParser.Mod:1376` fix
waits for Phase E1.4, since no caller moves before then.

##### E1.2a. `AppendString*(r: Rope; s: ARRAY OF CHAR): Rope`

`Cat(r, FromString(s))`, and the string counterpart of `AppendChar`.
It is the most duplicated helper:

- `Besm2Text.Add`, with about 277 calls in `besm2_cg_po` alone, ×3
  repos;
- `OvaText.Add` (×2);
- the private `CatS` copied into 7 podoc writers: PdConTeXt, PdHtml,
  PdMdWriter, PdRoff, PdMs, PdMom and PdLout;
- `PdShared.Add` and `PdLoutFonts.Add`;
- `PicMetaPost.Add`, `PicTroff.Add` and `PicLexerTest.Str`.

Consider also `PrependString*(s: ARRAY OF CHAR; r: Rope): Rope`. About
14 mppic message builders are
`Cat(Cat(FromString(a), b), FromString(c))`.

##### E1.2b. `FromInt*(n: HUGEINT): Rope`

Decimal, with a leading `-` if negative and no blanks. Use `HUGEINT`
throughout, so `MIN(HUGEINT)` needs care: negate in unsigned steps or
special-case it, and test it. About ten implementations exist:

- `PdShared.IntRope`, 53 uses;
- `Besm2Text.Int` and `AddInt` (×3), about 76 uses;
- `OvaText.Int` and `AddInt` (×2);
- `Besm2Check.AddLong`;
- `PicTroff.AddInt`, `PicIO.WriteInt` and `PicFormat.PutScientific`'s
  digit loop;
- `PicTablesTest.Key`.

##### E1.2c. `HasPrefix*` and `HasSuffix*(r: Rope; s: ARRAY OF CHAR): BOOLEAN`

Both are leaf walks that stop at the first mismatch.
`HasPrefix(r, "")` and `HasSuffix(r, "")` are TRUE. Consider also
`MatchAt*(r: Rope; pos: LONGINT; s: ARRAY OF CHAR): BOOLEAN`, which
the other two are special cases of.

Prefix checks this replaces:

- `PdShared.StartsWith` (a `Fetch` loop) and its wrapper in
  PdMdWriter;
- `PdRst.Prefix`;
- `PdInclude.StartsInclude`;
- `PdMs.StartsWithChar` and `PdMom.StartsWithChar`;
- the OVA idiom `Equal(Substring(r, 0, Length(p)), p)` in
  `OvaEntities` and `OvaFmt`;
- `PicMetaPost`'s `"grey"` check;
- `Besm2Upgrade.Prefix`;
- the Viewer modules' `Find(x, "file://", 0) = 0`, which scans the
  whole rope when the prefix is missing, in `Besm2Viewer`,
  `OvaViewer` and `TestWindow`.

Suffix checks it replaces:

- `PdRst.EndsColons`;
- the `Fetch(n-1) # 0AX` checks in `PdEq` and `PdPic`;
- `PicTroff`'s `"BI"` check;
- `OvaCommon.EndWithPeriod` and `OvaRst.StripParens`;
- `TestWindow.Ends`.

##### E1.2d. `ToChars*(r: Rope): Chars`, with `Chars* = POINTER TO ARRAY OF CHAR`

A new 0X-terminated copy, filled with `Blit`. Never NIL, so the empty
rope gives a one-element array holding 0X. It replaces:

- podoc's `ToBuf` in PdHtml, PdConTeXt, PdMdWriter and PdRoff (44
  uses), and about 10 more inline `NEW` + `Blit` copies;
- `PicIO.Chars`;
- `Besm2Text.Chars` (×3), about 70 uses;
- `OvaText.Chars` (×2), about 30 uses.

Then also fix `PicParser.Mod:1376`, which copies a name into a fixed
`ARRAY 4096` with `ToString` and silently cuts it short.

#### Phase E1.3: Further additions

Done, with every candidate in E1.3a–f. Where the result differs from
what is planned below:

- `ParseInt` is `ParseInt*(r: Rope; from: LONGINT; VAR next: LONGINT):
  HUGEINT`. It returns 0 and leaves `next = from` on failure: no
  digits, overflow, or `from` out of range. voc still has vishap-bugs
  issue 24 in 5.4.3: an exported `VAR` parameter of type `HUGEINT`
  is `SYSTEM.INT64` to an importer, which can't pass a `HUGEINT`
  variable to it. So the value is the result.
- `JoinRope` takes a `Rope` separator. `Join` and `JoinRope` both
  clamp `from` and `n`, and join in balanced halves.
- `Lines` returns NIL for the empty rope, and splits at LF only.
- `Wrap*(r: Rope; width: LONGINT; measure: Measure): Pieces` takes a
  `Measure` (`PROCEDURE (r: Rope): LONGINT`; NIL means `Length`), so
  `Besm2Layout` can pass `Utf8Length`. It always returns at least one
  line.
- The `Builder` holds a 4096-character buffer. `PutRope` shares a
  rope longer than a quarter of that and copies a shorter one.
  `Built` doesn't empty the builder.
- `Sort` is a stable merge sort, and clamps `from` and `n`.

`RopeTool` has `join`, `catsep`, `replaceall`, `padleft`, `padright`,
`build`, `parseint`, `splitlines`, `utf8len`, `longestrun`, `collapse`,
`enclose`, `wrap`, `wrap8` (`Wrap` measured by `Utf8Length`) and
`sort`. Bug B1 was found and fixed during this phase.

##### E1.3a. `Join*(p: Pieces; from, n: LONGINT; sep: ARRAY OF CHAR): Rope`

The inverse of `SplitArray`. Consider `JoinRope*` with a `Rope`
separator. It replaces:

- `Besm2Text.Join` (×3);
- `OvaText.Join` and `OvaCommon.Join` (×2);
- `OvaInline.PerksFlaws`;
- the join loops in `Besm2Paths`, `OvaPaths` and `TestViewer`.

Possibly also add `CatSep*(r: Rope; sep: ARRAY OF CHAR; s: Rope): Rope`,
which adds `sep` only when `r` is non-empty. It covers the OVA
accumulators: `OvaInline.Add`/`AddPart`, `OvaCommon.AddPart`/
`AddItem`, 4 helpers ×2.

##### E1.3b. `ReplaceAll*(r: Rope; pattern: ARRAY OF CHAR; by: Rope): Rope`

Built on `Find`, so linear. An empty pattern returns `r` unchanged. It
replaces:

- `PdFilters.Replace`, which compares with `Fetch` at every position;
- `OvaRst.HtmlEscape` and `GroffEscape`;
- `OvaForm.Dashes` and `OvaSheet`'s `--` handling;
- `PicDump`'s and `PicMetaPost`'s quoting loops.

##### E1.3c. `PadLeft*` and `PadRight*(r: Rope; width: LONGINT; pad: CHAR): Rope`

Unlike `Head` and `Tail`, these never truncate: `r` comes back as it
is when it is already `width` long or longer. Note that `Tail` would
cut off a number longer than `width`, so it can't be used to zero-pad.
They replace:

- `Besm2Layout.Pad`, which needs a display width, so it stays a
  wrapper unless a width procedure is added;
- `PicFormat.Pad` and the zero-pad in `PicFormat.Format`;
- PdHtml's `Pad`, which runs `WHILE Len(s) < width DO
  s := Cat(R("0"), s) END`.

##### E1.3d. A buffered builder

Export the `FlushChunk` machinery that `Escape` and `ReadLine` already
use:

```
TYPE Builder* = RECORD ... END;
PROCEDURE StartBuilder*(VAR b: Builder);
PROCEDURE PutChar*(VAR b: Builder; ch: CHAR);
PROCEDURE PutString*(VAR b: Builder; s: ARRAY OF CHAR);
PROCEDURE PutRope*(VAR b: Builder; r: Rope);
PROCEDURE PutInt*(VAR b: Builder; n: HUGEINT);
PROCEDURE Built*(VAR b: Builder): Rope;
```

`Built` returns NIL for an empty builder. It replaces:

- `PicFormat.Builder`;
- the per-character `AppendChar` loops in `PicLexer.Replace`,
  `PicTroff`, `PicMetaPost`, and `FileUrl`/`DocPath` in both Viewer
  modules.

##### E1.3e. `ParseInt*(r: Rope; from: LONGINT; VAR value: HUGEINT; VAR next: LONGINT): BOOLEAN`

An optional sign, then digits. It returns FALSE with `next = from` if
there are no digits, and also on overflow. It replaces about 7 digit
loops that use `Fetch`:

- `PicSprintf.Number` and `PicTroff.Number`;
- `Besm2Upgrade.Number`;
- `IsOkular` in both Viewers;
- `PidOf` and `Field` in both cg_po test suites.

##### E1.3f. Smaller candidates, each with few callers

- `Lines*(r: Rope): Pieces`, which drops a final empty line:
  `PdMdWriter.SplitLines`, plus line walks in PdPic, PdLout,
  `TestSpawn.Line` and `TestWindow`.
- `Utf8Length*(r: Rope): LONGINT`, a count of UTF-8 lead bytes:
  `Besm2Text.DisplayLength` (×3), 20 uses.
- `Wrap*(r: Rope; width: LONGINT): Pieces`, a greedy word wrap:
  `Besm2Layout.WordWrap` (×3).
- `Enclose*(r: Rope; left, right: ARRAY OF CHAR): Rope`:
  `Parenthesized`, `AddParens`, `Bold` and `Italic` in OVA.
- `Sort*(p: Pieces; from, n: LONGINT; less: Less)`: the algorithm of
  `Besm2Text.SortCI`, while its Latin-1 key stays in the app.
- `LongestRun*(r: Rope; ch: CHAR): LONGINT`: `PdMdWriter.LongestRun`.
- `CollapseBlanks*(r: Rope): Rope`: `PdEq.OneLine` and parts of
  PdMarkdown.

#### Phase E1.4: Migrate the callers

Do this after Phases E1.1–E1.3 are installed, one repo at a time, running
that repo's own tests. Most of it is deletions: each app's private
helper either becomes a call to Ropes or stays as a thin wrapper.

Some app code should already be using what Ropes has. This needs no
change to Ropes:

- **`Ropes.Write`** for the `WriteRope`/`ShowRope` test helpers that
  loop over `Out.Char(Fetch(..))`: three in mppic tests and two in
  podoc tests.
- **`ContainsPattern` or `Find`** for:
  - `TestFiles.Holds` and the inline copy in `Refused`, which try
    `Substring`+`Equal` at every offset;
  - `PdTemplateContextTest.Contains` and `HasAt` (or the new
    `MatchAt`);
  - `PdLout.HasEnd`;
  - the six identical OVA test `Has` wrappers.
- **`LowercaseAscii`** for `PdMdBase.LowerRope`.
- **`Trim`** for `PdMdWriter.Strip`, and probably for `PdRst.Trim`
  and `TrimR`. Check first that their idea of a blank is the same as
  Ropes'.
- **`Make`** for `PdMdWriter.Spaces`.
- **`FindToken`** for `PicParser.Fields` and the two identical class
  splitters in PdOrg (`:756` and `:2434`).
- **`RIndexChar`** for `OvaFmt.SetSourceDir` and the extension scan in
  PdRoff (`:279`).
- **`IndexChar`** for `PicTroff.Until`, PicSprintf's scan to `%`, and
  `PicLexer.Replace`'s scan to `$`.
- **`RIndexSet`** for `PicMetaPost.Num`'s trailing zeros.
- **`MakeMapping` + `Translate`** for `NewlineToBlank` +
  `Map` in Besm2Hmm and Besm2RawMs (×3), and for PicLexerTest's
  `@`/newline swaps.
- **`Blit` or `IterateChunks`** for `PdMdInline.PutRope` (31 call
  sites), `PdInclude.PutRope` and `PdRst.CatRope`, which currently
  copy with a `Fetch` per character.
- **NIL instead of `FromString("")`** for the empty rope, in
  PicFormat, PicSprintf, PicLexer, PicParser and PicInput. This is
  style only.

Progress. Each repo's own PLAN.md records the details:

- **mppic** (done, 2026-12-10, mppic `762c935` on `devel`). Kept:
  `PicTroff.Number` (fractions), `PicSprintf.Number` (a saturating,
  unsigned parse) and `PicIO.WriteInt` (an output sink).
- **podoc** (done, 2026-12-10, podoc `8bf9d0b` on `devel`). Kept:
  `PdRst.Trim` and `TrimR` and `PdEq.OneLine`, whose blanks aren't
  `Whitespace`, and the UTF-8 `LowerRope` helpers.
- **obesm2_fmt2, pobesm2_fmt2, besm2_cg_po** (done, 2026-12-10:
  obesm2_fmt2 `2742330`, pobesm2_fmt2 `3dd8acd`, besm2_cg_po
  `a6c00c9`, all on `main`). `Besm2Text` keeps its API as thin wrappers. Kept:
  the Latin-1 `FoldCI` (since replaced by `RopesUtf8.Lower` in
  pobesm2_fmt2 and besm2_cg_po; obesm2_fmt2, built with voc, keeps
  it), and `Besm2Upgrade.Number` and `Prefix`, which
  work on an `ARRAY OF CHAR`. `Besm2Layout.Pad` measures display
  width and `WordWrap` doesn't break at form feed as `Wrap` does, so
  Ropes gained `PadLeftMeasured` and `PadRightMeasured`, which take a
  `Measure` as `Wrap` does (`PadLeft` and `PadRight` are them with
  NIL), and `WrapSet`, which takes the break characters (`Wrap` is it
  with `Whitespace`). RopeTool has them as `padleft8`, `padright8` and
  `wrapset`; `Pad` and `WordWrap` now call them. `Besm2Text`'s `TestText` checks that `Trim` returns `r` itself
  when there is nothing to strip. `TrimSet` didn't: `Substring` of the
  whole of a leaf made a copy (a Concat already returned itself). Now
  `Substring` returns the whole of any rope as the rope itself, since
  nodes are immutable, and RopeTest checks it for `Substring`, `Trim`,
  `TrimLeft` and `TrimRight`.
- **ova_fmt_po, ova_cg_po** (done, 2026-12-10: ova_fmt_po `4d56e35`,
  ova_cg_po `d807a94`, both on `main`).
  Each repo's `PLAN.md` lists what changed. Kept: the Latin-1 case
  folding (since replaced by `RopesUtf8`: ova_fmt_po `7e28efa`,
  ova_cg_po `ddfa8c3`), `SortByName` (two keys), the JSON and HTML escapes (already
  linear) and `TestSpawn.Field` (no sign). `OvaFmt.ReportYaml` tested
  for a prefix that is already a rope, so Ropes gained
  `HasPrefixRope`, `HasSuffixRope` and `MatchAtRope` (RopeTool's
  `hasprefixrope`, `hassuffixrope` and `matchatrope`).

#### E1: Not for Ropes: companion modules or the apps themselves

- **Rope-keyed hash table.** `PicTables.Mod` has nothing specific to
  pic in it, and podoc defines `Bucket(Hash(key) MOD Size)` six times.
  Move it to a sibling module, `RopeTables`, rather than into Ropes.
  Planned as Enhancement E3.
- **UTF-8 case mapping: `RopesUtf8`, beside Ropes** (decided by the
  user, 2026-12-10) [done, 2026-12-10; "As built" below]. It exists 6 times in podoc (the rope → buffer →
  Utf8Strings → rope pattern) and as Latin-1 folding in OVA and BESM2,
  which garbles UTF-8 (ova_fmt's `PLAN.md`, §9 item 11).
  - `RopesUtf8.Mod` goes in this repo, and Ropes stays ASCII-only.
    It wraps pounicode, which is poc-only: it uses poc's structured
    constants for its tables, its read-only parameters and
    `SYSTEM.INT32` (pounicode's design §9). So `RopesUtf8` is poc-only
    too. Only `pocGNUmakefile` builds it, as a second library,
    `ropesutf8`, so the `ropes` library and the voc build don't depend
    on pounicode. Kept separate (the user, 2026-12-10, after asking
    whether it belonged in `libropes`): a program that uses Ropes
    but not UTF-8 shouldn't have to link pounicode.
  - Its operations are `Lower`, `Upper` and `Fold` (rope to rope),
    and `CompareFold` and `EqualFold`. They use simple mapping, one
    code point to one, through pounicode's `Unicode.ToLower`,
    `ToUpper` and `Fold` (the user, 2026-12-10, ova_fmt's question 1),
    so the result has as many characters as the input. ova_fmt_po's
    comparisons lower rather than fold, to match Ada's `To_Lower`.
    Full mapping with a language, as `Utf8Strings` has, can be added
    later if podoc needs it. (Full mapping without a language came
    later, as `LowerFull` and the rest: see "As built".)
  - It decodes across leaf boundaries, since a multi-byte character
    can be split between two leaves. Walk the leaves, carrying a
    partial sequence over, rather than calling `ToChars`, which
    copies the whole rope. Invalid bytes pass through unchanged
    (the user, 2026-12-10, ova_fmt's question 2).
  - Checks: a naive oracle (`ToChars`, then a per-code-point loop
    over `Utf8` and `Unicode`), with ropes
    split inside every multi-byte character, on several tree shapes.
    RopeTool can't run them, because it's built with voc too, so a
    poc-only test program runs from `pocGNUmakefile`'s `test-poc`.
  - As built:
    - `RopesUtf8.Mod` exports `version` (pounicode's `Unicode.version`,
      18.0.0), `Lower`, `Upper`, `Fold`, `CompareFold` and
      `EqualFold`. It walks the leaves with `IterateChunks`, maps
      ASCII directly, and carries up to `Utf8.maxSize` bytes of an
      undecided sequence from one leaf to the next, decoding once
      `Utf8.Full` says the bytes decide it. A rope nothing changes in
      comes back as itself.
    - `RopesUtf8Test.Mod` is the battery: 28 named checks (the
      Sofía Weiß — Σκιά sample, ΣΑΣ, ς, ϐ, Kelvin, U+10400, invalid
      and truncated sequences, the rope returned unchanged), every
      cut and pair of cuts of the samples against a flat oracle, and
      20 random texts on left-deep, right-deep and `Balance`d trees.
      Planting a lost carry, a dropped final flush, or an ASCII fast
      path that ignored the carry each failed 2 to 4 checks.
    - Its `hex` mode reads lines of hex and writes their lowered and
      upper-cased bytes, as ova_fmt's Ada `utf8_case_check` does.
      `test-utf8` (part of `test-poc`) runs the battery, then compares
      the hex mode's output on `tests/data/utf8-case.hex` with
      `tests/data/utf8-case.expected`, which the Ada program wrote:
      3205 lines, every mapped code point, edge and invalid byte
      strings and random ones. They agree byte for byte, so
      ova_fmt_po maps case exactly as the Ada ova_fmt does. Planting
      `Fold` for `Lower` fails the comparison.
    - `make -f pocGNUmakefile utf8-case-data` regenerates both files,
      with `tests/utf8-case-hex.py` and the Ada program
      (`UTF8_CASE_CHECK`). Regenerate after either side moves to a
      new UCD version.
    - `pocGNUmakefile`'s `install` installs `ropesutf8` beside
      `ropes`, in all four variants. It needs pounicode installed
      first, and the makefile says so if it isn't.
    - Used by ova_fmt_po's `OvaText.FoldCI` and `ToUpper`.
    - `LowerFull`, `UpperFull` and `FoldFull` added (the user,
      2026-12-10, for podoc): full mapping, a character alone, through
      pounicode's new `Utf8Strings.LowerRunes`, `UpperRunes` and
      `FoldRunes` (pounicode's design §9, decision 8). They take only
      `SpecialCasing.txt`'s unconditional lines: "ß" raises to "SS",
      "İ" lowers to "i" U+0307, and "Σ" always lowers to "σ", never
      "ς". This is what Haskell's `Data.Text`, and so pandoc, does. No
      mapping looks at a neighbour, so the leaf walk is unchanged.
      Only the encoding of a mapping of several characters is new.
      The oracle maps through the same `...Runes`, the samples gain
      ŉ, ﬃ, ΐ, ᾀ and Σ, `Max` doubles to 16384 for the expansion, and
      there are 16 new named checks: 47 in all. Planting a `Drain` that
      wrote only a mapping's first character failed 10 checks, and a
      `LowerFull` mapped simply failed 4.
    - No Ada cross-check for the `...Full` mappings (the user,
      2026-12-11). ova_fmt maps simply by decision, so it has nothing
      to compare against, and pounicode already checks its `...Runes`
      against its own script that reads the UCD.
- **Percent encoding/decoding and `Unescape`**, from the Viewer
  modules in both cg_po repos. Low priority. A companion module at
  most.
- **Roman numerals**: 4 copies in podoc. They belong in `PdShared`.
- **Output sinks** (`Besm2Out`, `OvaOut`) already write leaves through
  `IterateChunks`. They are fine where they are.

### Enhancement E2: A growable list of ropes

Done 2026-12-11, in Ropes and in every caller (see "E2 As built" and
"E2 Migration, as done"). Found on 2026-12-11, when the user's TODO to check how
the programs extend Ropes turned out to be E1 already done, except
for this.

Five modules define the same growable list of ropes: `Besm2Text` (in
obesm2_fmt2, pobesm2_fmt2 and besm2_cg_po) and `OvaText` (in
ova_fmt_po and ova_cg_po). Each is a record of `items-: Pieces` and
`n-: INTEGER`, with `Clear`, `Append`, which starts at 8 and doubles,
and `Join`, which already calls `Ropes.Join`. `Besm2Text` adds
`SortCI`, which calls `Ropes.Sort`. mppic's `PicParser.AddName` grows
a `POINTER TO ARRAY OF Ropes.Rope` the same way. Other growable arrays
in these programs hold something else and stay where they are:
`PdShared.AddPiece` (blocks), `Besm2Entities.Add` (entities) and
PicParser's `sprintf` arguments (reals).

#### E2 Design

The names were chosen by the user on 2026-12-11.

```
TYPE
  PieceList* = RECORD
    items-: Pieces;   (* items[0 .. n-1]; the slots past n are spare *)
    n-: LONGINT
  END;

PROCEDURE ClearList*(VAR l: PieceList);
PROCEDURE AppendPiece*(VAR l: PieceList; r: Rope);
PROCEDURE JoinList*(l: PieceList; sep: ARRAY OF CHAR): Rope;
PROCEDURE SortList*(l: PieceList; less: Less);
```

- **A record, not a pointer, with the fields named `items-` and
  `n-`, as the apps' `List` has them.** Callers read those fields
  directly: ova_fmt_po alone has about 30 places like
  `FOR i := 0 TO e.notes.n - 1 DO ... e.notes.items[i]`. So each app
  makes its `List` an alias, `List* = Ropes.PieceList`, and those
  places keep their shape. The fields are read-only outside Ropes, so
  `AppendPiece` is the only way to add.
- **Plain procedures**, following `Ropes.Mod`'s convention, not
  type-bound ones.
- `ClearList` sets `items` to NIL and `n` to 0. `AppendPiece` makes 8
  slots on the first append and doubles when full, as the apps'
  `Append` does. It HALTs rather than let the doubled size wrap
  `LONGINT`, as `AddLen` does. Items may be NIL, the empty rope.
- `JoinList` is `Join(l.items, 0, l.n, sep)`, NIL for an empty list.
  `SortList` is `Sort(l.items, 0, l.n, less)`, stable. Both take `l`
  by value: the record is only a pointer and a count, and a `VAR`
  parameter would refuse a list exported read-only, such as
  pobesm2_fmt2's `Besm2Cli.files`. `SortList` still sorts the
  caller's list, because the copy shares its array. `l.items` also
  works with `Join`, `JoinRope` and `Sort` directly.
- **Assigning a list shares its array**, in voc and in poc alike:
  copying a record copies its pointer, not the array it points to
  (checked with both compilers, 2026-12-11). After `b := a`, appending
  to `b` writes into `a`'s spare slots, and `a` may see them later,
  until one of the lists grows. Say so in the comment. During the
  migration, check whether any app assigns a list. Add `CopyList*` if
  one needs a real copy.
- **A local list must be cleared before its first use**, because voc
  doesn't zero local variables. `AppendPiece` takes a list whose
  `items` is NIL as empty, whatever its `n` says, as the apps'
  `Append` does; with voc's `-p`, on by default, a local pointer
  starts NIL, so a list nobody cleared still starts empty, but
  `ClearList` is the documented way.

#### E2 Tests

- `RopeTest` checks against a plain array oracle. It checks growth
  past 8, 16, 32 and 64, that the order is kept, NIL items, `ClearList`
  and appending again, and `JoinList` and `SortList` against `Join`
  and `Sort` on the same pieces.
- Prove that a check fails, for instance with a growth that drops the
  last item.
- No `RopeTool` command. A list built from arguments is what `join`
  already does.

#### E2 As built

Done 2026-12-11, as designed above:

- `PieceList`, `ClearList`, `AppendPiece`, `JoinList` and `SortList`
  in `Ropes.Mod`, after `Sort`, under "Piece lists". The module
  comment and README name them.
- `RopeTest`'s `CheckPieceList`, nine checks: an empty list; 0 to 70
  appends, every seventh a NIL, checked against the expected pieces
  after each append, so growth past 8, 16, 32 and 64 is covered;
  `JoinList` against `Join` over an array of the same pieces, for 0
  to 40 of them; `ClearList` on a full list and appending again; an
  assigned copy sharing the array but keeping its own `n`; and
  `SortList` against `Sort` for 1 to 40 pieces, with spare slots.
- Planted bugs, each caught: a growth that copied one item too few
  (two `not ok`, then `Fetch`'s HALT on the missing item), `JoinList`
  dropping the last piece (three `not ok`), and `SortList` starting
  at 1 (`Fetch`'s HALT on a spare NIL slot).
- A check that `AppendPiece` takes a list with NIL `items` as empty
  couldn't be written from outside: `items` is read-only there.

#### E2 Migration

The apps' `n` is `INTEGER`, 2 bytes in both voc and poc, and
`PieceList.n` is `LONGINT`, as every count in `Ropes` is. Neither
compiler accepts an `INTEGER` control variable with a `LONGINT` final
value (voc: err 113, "incompatible assignment"; poc: "FOR final value
is not assignment compatible with the control variable", checked
2026-12-11). So every `FOR i := 0 TO l.n - 1` over a list needs a
`LONGINT` `i`. Any place that assigns `l.n` to an `INTEGER` needs it
too. The compilers will find them all.

1. Add it to `Ropes.Mod`, with its checks, `make test`, `make install`
   and `make -f pocGNUmakefile install`. Update the module comment and
   README.
2. Then one repo at a time, running that repo's tests:
   - in `Besm2Text` and `OvaText`, `List* = Ropes.PieceList`, with
     `Clear`, `Append`, `Join` and `SortCI` kept as thin wrappers or
     replaced at their call sites, and loop variables widened;
   - in mppic, `PicParser.AddName` with its `Relative.names` and `nn`.
   obesm2_fmt2 is built with voc, and the others with poc.

#### E2 Migration, as done

Each repo's tests pass after its change:

- obesm2_fmt2 (088f75c), pobesm2_fmt2 (d3972a2), besm2_cg_po
  (eb13ba2), ova_fmt_po (1ac2677) and ova_cg_po (a4b2792): `List* =
  Ropes.PieceList`, with `Clear`, `Append`, `Join` and `SortCI` kept as
  thin wrappers, so no call site changed. The `INTEGER` indices and
  counts the compilers flagged became `LONGINT`. Two counts that feed
  `INTEGER` code stay `INTEGER` through `SHORT`: besm2_cg_po's
  specialisation count (`Besm2Calc`'s point arithmetic) and its notes
  browser's line (FLTK's).
- mppic (d3a10e6): `Relative`'s `names` and `nn` became one
  `Ropes.PieceList`, and `AddName` and its `Names` type went.
- Two places assign a list: besm2_cg_po's `Rebuild` (`old :=
  entity.notes`, then `Clear(entity.notes)`) and mppic's `withX := r`.
  In both, the list is cleared before anything is appended, so no
  shared array is written to, and no `CopyList` was needed.

### Enhancement E3: `RopeTables`, a hash table keyed by ropes

Done 2026-12-11 (see "E3 As built" and "E3 Migration, as done").
Planned in E1 ("Not for Ropes") as a module beside Ropes,
not part of it.

- Start from mppic's `PicTables.Mod` (165 lines), which has nothing
  pic-specific in it. It uses open hashing with `Ropes.Hash` and
  doubles its buckets above three quarters full. It keeps the order
  entries were put in (`First`, `Next`). Callers extend `EntryDesc`
  for their entries. A table may have a parent, so `Find` looks only
  in the table itself and `Lookup` also looks in its parents.
  Operations: `New`, `Find`, `Lookup`, `Put` and `Delete`.
- podoc has its own fixed-size `Ropes.Hash(key) MOD Size` bucket
  arrays, seven tables in six modules: `PdMarkdown`, `PdMdWriter`, `PdOrg`,
  `PdOrgInline`, `PdRst` (two tables) and `PdRstInline`. Check
  each before migrating it. Some may need lookup without regard to
  case (`HashNoCase`), or a key that isn't the whole rope, which a
  `RopeTables` would need to support or leave to the caller.
- It builds with both voc and poc, as `Ropes` does, so it goes in the
  `GNUmakefile` (with `install` and `uninstall`). In `pocGNUmakefile`
  it goes into the `ropes` library (the user, 2026-12-11): it imports
  only `Ropes`, as `PicTables` does, so it adds no dependency, unlike
  `RopesUtf8`. If it ever needs another library, this should be
  decided again.
- Its own test battery, built as `RopeTest` and `RopesUtf8Test` are,
  against a naive oracle (a linear list) over many puts, deletes and
  lookups. Include growth, deletion during iteration, and parent
  chains.
- Then migrate mppic, so that `PicTables` goes or becomes a thin
  wrapper, and podoc's tables, one repo at a time, as in E1.4.

#### E3 As built

`RopeTables.Mod`, with `RopeTablesTest.Mod` and the fixture
`ropetables-selftest.test` (37 checks), in the `GNUmakefile` (built,
installed and uninstalled with `Ropes.Mod`) and in the poc library
`ropes`. It passes under voc, and under poc with `-O2` and `-OC`.

- **From `PicTables`**: `New(parent)`, `Find`, `Lookup`, `Put`,
  `Delete(t, key): BOOLEAN`, `First`, `Next`, and the read-only
  `parent` and `count`. An entry is in at most one table, and `Put`
  and `Add` assert that, with code 1, Ropes' code for misuse
  (`PicTables` used 101, which is in mppic's range).
- **Prime bucket counts.** A table starts with 13 buckets and moves,
  above three quarters full, to the next of the largest primes below
  each power of two (31, 61, 127, ... 1073741789), since `Ropes.Hash`
  modulo a power of two crowds numbered keys: fig1 .. fig4000 took 2.6
  to 3.6 probes a lookup with a power of two, 1.1 to 1.5 with a prime,
  and primes were no worse on the other key sets measured.
  `BucketCount(t)` says how many it has.
- **Added for podoc**, from its tables:
  - `Add(t, key, e)` shadows: `e` becomes the visible entry, the one
    `Find` sees, and the old one is visible again once `e` leaves.
    `PdMarkdown`'s tables and `PdOrgInline`'s notes work this way, and
    `PdMarkdown` rolls a speculative parse back by removing exactly what
    it added.
  - `Remove(e)` takes a given entry out of its table, for that
    rollback; `Delete` takes out a key's visible entry.
  - `Clear(t)` empties a table and gives it 13 buckets again, for the
    tables podoc clears for each document (`PdMdWriter`, `PdOrg`).
  - `Find` of a NIL table gives NIL, as podoc's lazily made tables
    expect.
  - `Owner(e)`, the table an entry is in, or NIL.
- **Changed from `PicTables`**: `Put`'s replaced entry keeps its `Next`,
  as a deleted one does, so a loop over `First` and `Next` may replace
  the entry it is at too. Growing keeps each chain's order, so a
  shadowing entry stays ahead of the ones it shadows.
- **Not added**: lookup without regard to case, or by part of a rope:
  none of podoc's tables needs it. Nor a queue: `PdRst`'s notes table
  finds a key's first definition, not its last, and uses up the
  auto-numbered ones (`*`, `#`) in turn. Its entry for a key can hold
  that queue itself.
- **Tests**: the oracle is an array of the entries in order and a rank
  for each, the highest rank among a key's entries being the visible
  one. Random mixes of `Put`, `Add`, `Delete` and `Remove` over 1, 50
  and 3000 keys; 5000 keys through nine growths, then shadowed through
  a tenth; one key added 40 times; replacement in place; removal and
  deletion during iteration; `Clear`; `Lookup` through three tables
  against linear searches. Planted bugs, each caught: growth reversing
  chains, no growth, power-of-two sizes, `Put` or `Remove` dropping
  `Next`, `Put` losing the chain or counting a replacement, `Lookup`
  ignoring parents, `Clear` keeping owners or size, `Find` of a NIL
  table.

#### E3 Migration, as done

Each repo's tests pass after its change, under both of poc's models:

- mppic (c737b9c): `PicTables` became `RopeTables` in its four users,
  and `PicTables.Mod` and its test went. Its halt-code table marks 101
  retired. `make oracle` matched as before: 50 of 52 pictures, the
  other 2 differing on purpose.
- podoc (54c3435): all of its fixed 4093-bucket tables, eleven in six
  modules, more than the seven counted above:
  - `PdMarkdown`'s four use `Add` and `Find`. Its rollback (`TableAt`)
    removes what it added newest first, so `Delete` serves where
    `Remove` was planned.
  - `PdMdWriter`'s and `PdOrg`'s identifiers use `Clear` or `New` for
    each document.
  - `PdOrgInline`'s notes use `Add`, and its anchors `Clear` when
    backtracking takes them away.
  - `PdRst`'s four tables: the identifiers, substitutions and
    citations use `Put`, and the notes hold one entry per ref with its
    queue.
  - `PdRstInline`'s reference keys use `Put` and `Delete`.

  No case reached `PdRst`'s queue, so a new case, `rst-note-auto`,
  covers it. That case gives the same output as pandoc 3.14, and it
  fails when the queue's head is left in place. The old and the new
  podoc give identical output on the benchmark inputs of podoc's
  `performance.md` (48,000 rST titles, 12,000 Org notes, 48,000
  markdown headers), and take about the same time.

### Enhancement E4: The first release (Open)

The user's choices (2026-12-22, `#1b #2a #3a #4a`): a first release,
0.1.0, before those of the programs that use it, with a signed source
archive, `NEWS.md` and a signed tag (AGENTS.md, "Making a release"), and
with no person's paths or host names in the tracked files.

## Bug Fixes

### Bug B1: `Substring` and `Remove` trapped on a huge length

Fixed in Phase E1.3. Both clamped with `start + len > Length`, which
wraps negative when `len` is near `MAX(LONGINT)`. The check then
passes, and the walk traps: `RopeTool sub abcdef 2 2147483647` exited
with status 254. Both now clamp with `len > Length - start`, as
AGENTS.md says to. `RopeTest`'s `CheckHugeLen` and the
`rope-sub-huge-len` fixture cover it.
