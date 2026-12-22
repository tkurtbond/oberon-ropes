# A Rope Implementation for Oberon

This software is developed with the aid of AI.

`Ropes.Mod` is a rope (a string represented as a tree of pieces) for
Oberon-2, built with [voc (Vishap
Oberon)](https://github.com/vishapoberon/compiler) or [poc
(Peaseblossom
Oberon)](https://github.com/tkurtbond/peaseblossom). `RopeTest.Mod` is
its in-process self-test, and `RopeTool.Mod` is a command-line demo
with a command for each exported operation whose arguments can be
given as strings.

`Ropes.Mod` also has `PieceList`, a list of ropes that grows as they
are added (`ClearList`, `AppendPiece`), for a program that collects
pieces and then joins (`JoinList`) or sorts (`SortList`) them.

`RopeTables.Mod` is a hash table keyed by ropes, for symbol tables and
the like. Callers extend its `EntryDesc` for their entries. A table
keeps its entries in the order they went in (`First`, `Next`), and may
have a parent, for nested scopes: `Find` looks only in the table
itself, `Lookup` in its parents too. `Put` replaces a key's entry,
while `Add` shadows it until the new one is taken out again
(`Delete`, `Remove`), and `Clear` empties the table. It grows through
prime bucket counts. `RopeTablesTest.Mod` is its self-test, against a
naive oracle, and the poc library `ropes` holds it with `Ropes`.

`RopesUtf8.Mod` maps a rope's case as UTF-8 (`Lower`, `Upper`, `Fold`,
`CompareFold`, `EqualFold`), with simple Unicode case mapping from
[pounicode](https://github.com/tkurtbond/pounicode)'s tables, and in
full (`LowerFull`, `UpperFull`, `FoldFull`: "ß" to "SS") a character
at a time, as Haskell's `Data.Text` does. It is
poc-only, as pounicode is, and `pocGNUmakefile` builds it as a second
poc library, `ropesutf8`; `RopesUtf8Test.Mod` is its self-test.

`Ropes.Mod` is the model for the Ada port,
[`Ropes`](https://github.com/tkurtbond/Ropes), and many of that port's
additions have been ported back here.

It moved here, with its history, from
[`oberon-tools`](https://github.com/tkurtbond/oberon-tools).

## Building and testing

`RopeTool` uses `ArgParser.Mod` to parse its command line. It has its
own repo,
[`oberon-argparser`](https://github.com/tkurtbond/oberon-argparser),
where `make install` installs it, so it isn't here: the `GNUmakefile`
finds it in `VOC_OBERON_MODULES`, a colon-separated list of directories
(default `~/.local/lib/voc/include`), and
builds it along with the programs in `voc-build/`.

```sh
make                 # build RopeTool, RopeTest and RopeTablesTest with voc, in voc-build/
make test            # build, then run the fixtures in tests/
make install         # copy Ropes.Mod and RopeTables.Mod to VOC_OBERON_MODULES, for other repos
make uninstall       # remove them from VOC_OBERON_MODULES
make -f pocGNUmakefile           # build them with poc instead, in poc-build/
make -f pocGNUmakefile test-poc  # build with poc, then run the fixtures
make -f pocGNUmakefile install   # build the poc libraries ropes and ropesutf8 into POCLIBDIR, ~/.local/lib/poc
```

## Releases

[NEWS.md](NEWS.md) says what is in each release. Each on GitHub has the
source, `oberon-ropes-x.y.z.tar.gz`, its SHA-256 sum in `SHA256SUMS`, and
`SHA256SUMS.asc`, that file signed with gpg by T. Kurt Bond's key,
`2A83 B710 14EF CA1C 8F30  FB40 E4C8 24CF 66BC 045C`. To check a
download:

    gpg --verify SHA256SUMS.asc SHA256SUMS
    sha256sum -c SHA256SUMS                  # Linux, FreeBSD
    cksum -a sha256 -c SHA256SUMS            # NetBSD (silent if it matches)
    sha256 -C SHA256SUMS oberon-ropes-x.y.z.tar.gz      # OpenBSD

The release's tag, `vx.y.z`, is signed with the same key.
