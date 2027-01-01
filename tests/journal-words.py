#!/usr/bin/env python3
"""Prints every variable and function whose value can get into the journal: what stands behind the words that write into it.
  journal-words.py <script>"""
import re, sys

found = set()
for line in open(sys.argv[1], encoding="utf-8"):
    if line.lstrip().startswith("#"): continue
    for call in re.finditer(r'(?<![\w"$-])(note|say|good|wrong|die|step|did|stop|told|as_before|verdict|outcome) (?=["\w])', line):
        depth, quoted, words = 0, False, ""
        for i in range(call.end(), len(line)):
            char = line[i]
            if char == "(" : depth += 1
            if char == '"' and not depth: quoted = not quoted
            if not quoted and not depth and char in ";|&)#": break
            if char == ")" and depth: depth -= 1
            words += char
        found.update(re.findall(r'\$\{?(\w+)', words)); found.update(name + "()" for name in re.findall(r'\$\((\w+)', words))
print("\n".join(sorted(found)))
