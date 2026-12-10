#!/usr/bin/python3 -I
"""Write tests/data/utf8-case.hex: strings in hexadecimal, one to a
line, for RopesUtf8Test hex and the Ada ova_fmt's
test/utf8_case_check to map.  tests/data/utf8-case.expected is the Ada
program's output for them, so pocGNUmakefile's test-poc checks that
RopesUtf8 maps exactly as Ova_Fmt.Utf8_Case does.  Regenerate both
with

    make -f pocGNUmakefile utf8-case-data

usage: utf8-case-hex.py UCD-DIRECTORY > tests/data/utf8-case.hex

The strings: every code point UnicodeData.txt gives a simple upper or
lower case mapping, 16 to a line; named cases of the length-changing
mappings and of invalid UTF-8; random bytes, mostly at the edges of the
Unicode Standard's Table 3-7; and random strings of code points, half
of them with a byte dropped to cut a sequence.  Seeded, so the file is
the same each time from the same UnicodeData.txt.
"""

import os
import random
import sys

ucd = sys.argv[1]
cased = []
with open(os.path.join(ucd, "UnicodeData.txt"), encoding="ascii") as f:
    for line in f:
        field = line.split(";")
        if field[12] or field[13]:
            cased.append(int(field[0], 16))

cases = []
for i in range(0, len(cased), 16):
    cases.append("".join(chr(c) for c in cased[i:i + 16]).encode())
cases += [
    b"",
    b"Hello, World 09",
    "Sofía Weiß — Σκιά".encode(),
    "ΣΑΣ σας ϐ".encode(),
    "KɐⱯẞİı".encode(),
    "\U00010400\U00010428".encode(),
    b"a\x80b",
    b"\xc0\x81\xc1\xbf",
    b"\xe0\x81\x81",
    b"\xed\xa0\x80",
    b"\xf4\x90\x80\x80",
    b"\xf5\xff",
    "Σ".encode()[:1],
    b"\xe2\x80A",
    "Élan".encode("latin-1"),
]

rnd = random.Random(1)
edges = [0x00, 0x41, 0x61, 0x7F, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xBF,
         0xC0, 0xC1, 0xC2, 0xC3, 0xCE, 0xDF, 0xE0, 0xE1, 0xE2, 0xEC, 0xED,
         0xEE, 0xEF, 0xF0, 0xF1, 0xF3, 0xF4, 0xF5, 0xFF]
for _ in range(2000):
    n = rnd.randint(1, 8)
    cases.append(bytes(rnd.choice(edges) if rnd.random() < 0.7
                       else rnd.randrange(256) for _ in range(n)))
for _ in range(1000):
    s = "".join(chr(rnd.choice(cased)) if rnd.random() < 0.5
                else chr(rnd.choice([rnd.randrange(0x80),
                                     rnd.randrange(0x80, 0xD800),
                                     rnd.randrange(0xE000, 0x110000)]))
                for _ in range(rnd.randint(1, 6)))
    b = s.encode()
    if rnd.random() < 0.5:
        cut = rnd.randrange(len(b))
        b = b[:cut] + b[cut + 1:]
    cases.append(b)

sys.stdout.write("".join(b.hex().upper() + "\n" for b in cases))
