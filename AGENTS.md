# AGENTS.md

Working notes for an agent in this repo, which holds `Ropes.Mod`,
`RopeTest.Mod` and `RopeTool.Mod`, and `RopeTables.Mod` (hash tables
keyed by ropes) and its `RopeTablesTest.Mod`, Oberon-2 modules built with voc
(Vishap Oberon). They moved here from oberon-tools.
`RopeTool` imports `ArgParser`, which is shared between repos and
lives in `VOC_OBERON_MODULES` (see below), as does `Err`, which
`ArgParser` uses to write its errors to standard error. These modules are
the model for the Ada port, <https://github.com/tkurtbond/ada-ropes>, and
several of that port's additions have been ported back here. Its
`PLAN.md` has a full entry for each backport: Phases 9, 10, 12, 14,
26 and 27.

## Build / test

```sh
make                 # RopeTool, RopeTest and RopeTablesTest, with voc
make test            # build, then run tests/*.test; ends "N ok, M failed"
make install         # copy Ropes.Mod and RopeTables.Mod to the first directory in VOC_OBERON_MODULES
make uninstall       # remove them from there
make -f pocGNUmakefile test-poc   # build with the installed poc in poc-build/, then test
make -f pocGNUmakefile install    # build the poc libraries ropes and ropesutf8 (-O2 and -OC, with and without -g) into POCLIBDIR
make -f pocGNUmakefile test-utf8  # RopesUtf8Test, then its output against the Ada ova_fmt's (part of test-poc)
make -f pocGNUmakefile utf8-case-data   # regenerate tests/data/utf8-case.{hex,expected}
tests/run-tests.sh -o rope-hash rope-count   # selected fixtures, with their real output
```

- The `GNUmakefile` builds a library module with `voc -f -s` and a
  program with `voc -f -m`, in `voc-build/`: voc has no option for
  where its output goes, so it runs there and is given each source by
  its absolute path, as in ArgParser and oberon-tools. Each module's
  `.sym`, `.c`, `.h` and `.o`, and the programs, land there and not
  beside the sources. `tests/run-tests.sh` runs the
  programs from `voc-build/` unless `BINDIR` says otherwise.
- A new module that a program imports needs a
  `$(BUILDDIR)/Program: $(BUILDDIR)/Module.o` line in the
  `GNUmakefile`, as RopeTool's and RopeTest's line for `Ropes.o` has.
- A new program goes in `PROGRAMS`. `.gitignore` already ignores
  `voc-build/` and `poc-build/`.
- **Shared modules such as `ArgParser.Mod` and `Err.Mod` are not in
  this repo.** The `GNUmakefile` finds them through `vpath` in
  `VOC_OBERON_MODULES`, a colon-separated list of directories (default
  `~/.local/lib/voc/include`), and voc builds them
  in `voc-build/`, `Err` before `ArgParser`. If one
  is missing, make stops and says so. Both are in their own repo,
  oberon-argparser; change them there, run `make test` and
  `make install` there, then rebuild and test the repos that use them,
  `oberon-tools` too.
- **After changing `Ropes.Mod` or `RopeTables.Mod`, run `make test`,
  then `make install` and `make -f pocGNUmakefile install`**, so other
  repos that get them from `VOC_OBERON_MODULES` or the `ropes` library
  see the change. `make install` compiles them first and doesn't need
  ArgParser. A `.Mod` here takes priority over the installed one, so
  this repo always builds its own.
- **`make uninstall` removes only `Ropes.Mod` and `RopeTables.Mod`**
  from the first directory in `VOC_OBERON_MODULES`, and succeeds if
  they are already gone.
  Like `make clean` and `make install`, it doesn't need ArgParser.
  `make clean` never touches `VOC_OBERON_MODULES`: it removes only
  `voc-build/`, which holds `ArgParser`'s and `Err`'s build files too.
- **`pocGNUmakefile` builds the programs with the installed poc**
  (`POC` for another) in `poc-build/`, where the sources are
  symlinked, while voc builds in `voc-build/`. Keeping the two apart
  stops poc's symbol files from overwriting voc's, and stops poc from
  taking voc's generated `.c` files for modules' C parts. poc
  takes `Files`, `In`, `Out` and `Err` from its runtime library. It
  takes ArgParser from the poc library `argparser`, in `POCLIBDIR`
  (default `$(PREFIX)/lib/poc`, with `PREFIX` default `~/.local`),
  where ArgParser's `make -f pocGNUmakefile install` puts it. `POCLIBDIR`
  may hold an installed `ropes` too, and poc never compiles a module
  that a library on the library path has, so the programs take Ropes
  from the library built in `poc-build/lib/`, which comes first on the
  library path, and the makefile unexports `POC_LIBRARY_PATH`. poc warns
  that this hides the installed library; that's expected. The `ropes`
  library holds `RopeTables` too, which imports only `Ropes`. `install`
  installs `ropes` in `POCLIBDIR` for `-O2` and `-OC`, with and without
  `-g`, and `uninstall` removes what it wrote. Install again after
  upgrading poc: poc refuses a library another version built. A new
  program or module needs its lines there as well as in the
  `GNUmakefile`.
- **`RopesUtf8.Mod` and `RopesUtf8Test.Mod` are poc-only**, and voc
  never builds them: `RopesUtf8` imports pounicode's `Utf8`,
  `Unicode` and `Utf8Strings`, which need poc. Its `...Full` mappings
  need a pounicode with `Utf8Strings.UpperRunes` and the rest. `pocGNUmakefile` builds it as a second
  library, `ropesutf8`, against the `pounicode` library in
  `POCLIBDIR` (`make install` in pounicode), so the
  `ropes` library doesn't depend on pounicode. `test-utf8` runs
  `RopesUtf8Test`'s battery, then checks its `hex` mode against
  `tests/data/utf8-case.expected`, which the Ada ova_fmt's
  `utf8_case_check` wrote: the two versions must map case byte for
  byte alike. **Never hand-edit those two files**; regenerate them
  with `utf8-case-data`. A new check in the battery needs no fixture:
  `test-utf8` prints only its last line, or everything on a
  failure.
- **`RopeTest` is the in-process check battery**, printing `ok -` or
  `not ok -` per check and then `N/M tests passed.`.
  `tests/rope-selftest.test` runs it and holds the full check list.
  `RopeTablesTest` is `RopeTables`' battery, checked against a naive
  oracle, and `tests/ropetables-selftest.test` holds its list.
- **Fixtures**: `tests/NAME.test` has the lines `program`, `arg`
  (repeatable; a bare `arg` is an empty argument), optional `env`,
  `dir` and `input`, then `status`, and `output` followed by the
  expected text. Standard output and standard error are compared
  mixed together. The harness ignores trailing white space and voc's
  `Terminated by Halt(N).` lines.
- **Regenerate fixtures from real runs; never hand-edit one that
  embeds generated text.** `rope-selftest.test` and
  `ropetables-selftest.test` embed check lists, and `rope-help.test`
  and `rope-unknown-command.test` embed `RopeTool`'s usage text.
  Adding a check or a command means regenerating each that applies.
- **Build fixture argument lists in Python (`subprocess` with a list),
  not with a shell `eval`**, which collapses spaces inside quoted
  arguments.

## voc facts that have bitten

Each of these was confirmed with a test program, not taken from
documentation.

- **`LONGINT` is 32 bits and signed, and overflow wraps silently**,
  even with `-r`. Guard any sum that could overflow:
  - `AddLen` HALTs rather than wrapping.
  - Write bounds checks as `len > Length(r) - start`, not
    `start + len > Length(r)`, which wraps negative and passes
    (commit `377d6a7`).
  - Use `HUGEINT` (64 bits) for values that need more, as `Hash` does.
  - `MaxDepth = 44` is derived from `LONGINT`'s width.
- **An exported `VAR` parameter of type `HUGEINT` can't take an
  importer's `HUGEINT` variable** (vishap-bugs issue 24, still in
  5.4.3): the importer sees it as `SYSTEM.INT64`, and voc rejects the
  call with err 123. It works within the module. So return a `HUGEINT`
  as the result, as `ParseInt` does.
- **`x DIV y` and `x MOD y` go wrong for `x` within `y - 1` of
  `MIN(HUGEINT)`**: `MIN(HUGEINT) DIV 10` comes out positive. The
  floored divide apparently subtracts `y - 1` first, which wraps. So
  divide only non-negative numbers near the bottom of the range, as
  `FromInt` and `RopeTool`'s `ParseHuge` do.
- **`SET` holds only 0 .. 31 (`MAX(SET)`)**, so a set of characters
  is a record, `CharSet` (`has: ARRAY 256 OF BOOLEAN`), not a `SET`.
- **`Out` never flushes at program exit.** Output after the last line
  feed is lost unless you call `Out.Flush`, which `Ropes.Write` does.
- **`Out.String` stops at the first 0X.** Leaves have no terminator
  and may contain 0X, so write them with `Out.Char` or
  `Files.WriteBytes`.
- **A voc runtime trap exits with a status of its own**: an index out
  of range with 254 (`Halt(-2)`), a NIL dereference with 246
  (`Halt(-10)`), and a failed `ASSERT(c, n)` with `n`. Each is distinct
  from a module's own `HALT(1)`. A fixture's `status` line tells them
  apart.
- **A procedure must be declared before it is used**. There are no
  forward calls without a `^` forward declaration, so a shared helper
  such as `LowerChar` goes above its first caller.
- **Assigning a record containing a `POINTER TO ARRAY` shares the
  array.** It does not copy it. `LeafWalk`'s stack is one, so a search
  that tries a crossing match on a copy of the walk must use
  `CopyWalk`. Plain assignment corrupts the outer scan. (Ada's record
  copy was deep, so the Ada port has no equivalent.) This is Oberon's
  record assignment, not a voc quirk: poc shares the array too.
- A type-bound procedure called through a NIL receiver traps. The
  empty rope is NIL, so `Ropes`' operations are plain procedures
  (`Cat(a, b)`), never `a.Cat(b)`.

## `Ropes.Mod` conventions

- **Positions are 0-based.**
- **Out-of-range arguments clamp.** They don't trap, except where a
  single character is addressed: `Fetch` and `ReplaceChar` HALT.
- **"Not found" is -1.**
- **Failure is a BOOLEAN result**: `ReadLine`, `ReadFile` and
  `MakeMapping` return FALSE where Ada would raise.
- **Callbacks are procedure types** such as `Visitor`, `ChunkVisitor`
  and `Mapper`, in place of Ada generics. A visitor returning FALSE
  stops the walk.
- **Nodes are immutable and built bottom-up.** The empty rope is NIL,
  and a Concat node's children are never empty.
- **Never walk a rope with a `Fetch` per character.** That costs
  O(n log n). Walk leaves with `LeafWalk`/`StartWalk`/`StartWalkAt`/
  `NextLeaf`, or with `IterateChunks`. Every search, `Compare`,
  `Blit`, `Escape` and `Hash` now does this.
- **I/O goes leaf by leaf, never through `ToString`.** `ToString`
  copies into a fixed `ARRAY OF CHAR` and silently truncates: an
  `ArgParser.MaxStringLength` buffer cut `RopeTool`'s output at 4095
  characters. `RopeTool` prints every rope with `Ropes.Write`.
- **Rider-based I/O, not `Files.File`-based.** The Rider carries the
  position; a caller wanting to append calls `Files.Set` first.
- `Hash`/`HashNoCase` give exactly GNAT's `Ada.Strings.Hash` values,
  so both repos' `hash` fixtures agree. Case folding here is ASCII
  only.

## Porting from the Ada `Ropes` package

- **Translate the scenario, not the assertion.** Where Ada raises
  `Index_Error`, `Ropes.Mod` clamps or returns -1. Positions shift from
  1-based to 0-based. A `Slice (Low, High)` becomes
  `(start, len)`.
- **Oberon has no overloading**, so an overload gets its own name,
  such as `ContainsPattern`, `CompareString` or `FindMapped`.
- **Skip what has no Oberon meaning.** That covers operators,
  `Unbounded_String` conversions and exception-only rules (Ada Phase
  20), and a `String` wrapper that would save only a `FromString`
  call. Record what wasn't ported and why, in the commit message and
  the Ada `PLAN.md`.
- Update `Ropes.Mod`'s module comment, which lists what came from the
  Ada port.

## Testing lessons

- **Prove a new check can fail.** Plant the bug it targets and watch
  it fail. **Count a trap as caught**: look at the exit status, not
  only for `not ok` lines, because a planted bug often shows up as
  `Halt(-2)` or `Halt(-10)`.
- **Test several tree shapes.** Use left-deep, right-deep and
  `Balance`d trees built from leaves longer than `ShortLeafLength`,
  since shorter ones merge. A left-deep forward walk keeps only leaves
  on its stack, so the shared-stack `LeafWalk` bug was invisible on
  left-deep trees alone. Use text where failing partial matches are
  common, such as a run of `a`s.
- **Use a naive oracle.** Compare against a plain `Fetch` loop
  (`NaiveFind`, `NaiveCount` and the rest in `RopeTest.Mod`) across
  every position and length, not just a handful of hand-picked
  answers.
- **Check that every exported operation has a check.** `Iterate` once
  had none, although the `Iterator` type did.
- **Every exported operation should have a `RopeTool` command** where
  its arguments can be given as strings. Operations that take a
  procedure, such as `Map`, can't.
- **Fix a misleading comment when you spot it**, even in a file the
  current change doesn't otherwise touch.

## Making a release

A release is a signed tag, `vx.y.z`, and a GitHub release with the
source tarball, `oberon-ropes-x.y.z.tar.gz` (HEAD's tracked files and
`COMMIT`), `SHA256SUMS` (its SHA-256 sum) and `SHA256SUMS.asc` (that file
signed with gpg by the user). The version is `VERSION` in the `GNUmakefile`;
`NEWS.md` has a section for each release, `## x.y.z (yyyy-mm-dd)`,
newest first. `dist.mk` has the targets. To release:

1. Write its section in `NEWS.md`, headed `(unreleased)` until the day it
   is released, which `make dist` refuses; then `make set-version
   NEW=x.y.z` sets `VERSION` and gives the section the version and date.
2. `make test` and `make -f pocGNUmakefile test-poc` here and on the BSD
   hosts.
3. Commit ("oberon-ropes x.y.z") and push, when the user agrees.
4. `make distcheck`: it makes the tarball and tests it unpacked. The
   same commit gives the same tarball.
5. The user signs: `GPG_TTY=$(tty) make dist-sign`, then `git tag -s
   vx.y.z -m "oberon-ropes x.y.z"` and `git push origin vx.y.z`.
6. Publish, when the user agrees: `gh release create vx.y.z
   poc-build/dist/{oberon-ropes-x.y.z.tar.gz,SHA256SUMS,SHA256SUMS.asc}
   --title "oberon-ropes x.y.z" --notes-file <notes>`, the notes being
   `NEWS.md`'s section and how to verify (README.md's "Releases").
