# oberon-ropes's news

What changed in each release, newest first.

## 0.1.0 (unreleased)

The first release. A rope is a string kept as a tree of pieces, so that
joining long strings is cheap and none has a fixed bound. These are
ropes for Oberon-2 programs built with voc (Vishap Oberon) or poc (the
Peaseblossom Oberon Compiler).

- `Ropes`: immutable ropes, freely shared: joining, substrings,
  comparing, searching, replacing, splitting, trimming, padding,
  wrapping, sorting and hashing them, iterating over them, converting
  them to and from arrays and integers, and reading and writing them. A
  builder and `PieceList` collect pieces to be joined.
- `RopeTables`: hash tables keyed by ropes. They keep their entries in
  the order they were added, and can be nested, as scopes are.
- `RopesUtf8`, for poc only: case mapping and caseless comparison of
  ropes as UTF-8. It is a library of its own, `ropesutf8`, so that
  `ropes` doesn't need pounicode.

For poc, both libraries work under its size models `-O2` and `-OC`, and
building them needs
[pounicode](https://github.com/tkurtbond/pounicode) installed first.
`make -f pocGNUmakefile install` puts them in `~/.local/lib/poc`; a
library works only with the poc that built it, so install them again
after upgrading poc. For voc, `make install` copies the modules to the
first directory in `VOC_OBERON_MODULES`. The demonstration program and
the tests also need
[oberon-argparser](https://github.com/tkurtbond/oberon-argparser).

They are tested with voc on Linux, and with poc 0.21.0 on Linux,
FreeBSD, NetBSD and OpenBSD. Interfaces may still change.
