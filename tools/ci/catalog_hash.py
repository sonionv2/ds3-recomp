#!/usr/bin/env python3
"""The Rebuild Tool's catalog hash (src/variants.cpp catalogHash, --print-catalog-hash) without the tool: FNV-1a 64 over the
catalog files sorted by file name (ties: the whole path); per file its name, a 0 byte, its bytes, a 0 byte. Prints 16 hex digits."""
import os, sys

def files(paths):
    out = []
    for p in paths:
        if os.path.isdir(p):
            out += [os.path.join(p, n) for n in os.listdir(p) if n.endswith('.txt') and os.path.isfile(os.path.join(p, n))]
        else:
            out.append(p)
    return out

h = 0xcbf29ce484222325
def feed(b):
    global h
    for c in b:
        h ^= c
        h = (h * 1099511628211) & 0xFFFFFFFFFFFFFFFF
for f in sorted(files(sys.argv[1:]), key=lambda f: (os.path.basename(f), f)):
    feed(os.path.basename(f).encode()); feed(b'\0'); feed(open(f, 'rb').read()); feed(b'\0')
print('%016x' % h)
