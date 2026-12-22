# oberon-ropes's news

What changed in each release, newest first.

## 0.1.0 (unreleased)

The first release. It is built with voc (Vishap Oberon) or poc, and
tested with poc 0.21.0. An interface may still change before
1.0.0, and this file will say when one does.

- `Ropes`: strings represented as trees of pieces, with no fixed bound,
  and `PieceList`, a list of them to join or sort.
- `RopeTables`: hash tables keyed by ropes, which keep their entries'
  order and may be nested.
- `RopesUtf8`: case mapping and caseless comparison of ropes as UTF-8.
  It is for poc only, in a library of its own, `ropesutf8`, and needs
  pounicode.
