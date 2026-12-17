#!/usr/bin/env python3
"""Light minifier for the execute_luau fallback: drops comment-only lines and indentation. Usage: minify.py file"""
import sys,re
lines=open(sys.argv[1],encoding='utf-8').read().split("\n")
out=[]
for i,l in enumerate(lines):
    t=l.strip()
    if not t: continue
    if t.startswith("--") and not t.startswith("--!"): continue
    out.append(t)
print("\n".join(out))
