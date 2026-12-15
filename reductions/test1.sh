#!/bin/sh
# Interesting if: an operation whose value depends on a function argument is proven to always be zero, and none of its operands is known zero
# (The Python below ignores facts about values computed only from constants.)
DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN="$DIR/../build/ZeroAnalysis.dylib"
[ -f "$PLUGIN" ] || PLUGIN="$DIR/../build/ZeroAnalysis.so"
MLIR=$(mlir-translate --import-llvm "$1" 2>/dev/null) || exit 1
OUT=$(printf '%s\n' "$MLIR" | mlir-opt --load-pass-plugin="$PLUGIN" \
  --pass-pipeline='builtin.module(zero-analysis)' 2>&1 >/dev/null) || exit 1
PY=$(cat <<'PYEOF'
"""Reads the annotated listing that zero-analysis prints on stderr and decides
whether it contains a requested kind of fact about a *dynamic* value: one that
depends, through some chain of operations or branches, on a function argument.
Facts about values computed purely from constants are trivial, and without this
filter llvm-reduce happily replaces every operand with a constant.

usage: python3 -c "$PY" MODE < annotated.mlir
  zero     a dynamic operation result is proven zero, with no zero operand
  phi      a dynamic block argument with >= 2 predecessors is proven nonzero
  f32      a dynamic value fits in f32 but not in i32
exit 0 if found, 1 otherwise
"""
import re
import sys

mode = sys.argv[1]
lines = sys.stdin.read().splitlines()

DEF = re.compile(r'^\s*(%\w+) = ([\w.]+)(.*?)(?: // (.*))?$')
LABEL = re.compile(r'^\s*\^(\w+)\(([^)]*)\):(.*)$')
EDGE = re.compile(r'\^(\w+)\(([^)]*)\)')
FACT = re.compile(r'(%\w+) is (\w+)(?:; available "int" representations (.*))?')

defs = {}          # value -> (op, operand names)
facts = {}         # value -> (kind, set of formats)
block_args = {}    # value -> (block, index, num preds)
incoming = {}      # (block, index) -> set of values

pending_arg = None
for line in lines:
    m = LABEL.match(line)
    if m:
        block, params, rest = m.groups()
        preds = 1
        pm = re.search(r'(\d+) preds', rest)
        if pm:
            preds = int(pm.group(1))
        for i, p in enumerate(x for x in params.split(',') if x.strip()):
            name = p.split(':')[0].strip()
            block_args[name] = (block, i, preds)
        continue
    if '// argument:' in line:
        fm = FACT.search(line)
        if fm:
            facts[fm.group(1)] = (fm.group(2), set((fm.group(3) or '').split(', ')))
        continue
    m = DEF.match(line)
    if m:
        name, op, rest, comment = m.groups()
        defs[name] = (op, re.findall(r'%\w+', rest.split(' // ')[0]))
        if comment:
            fm = FACT.search(comment)
            if fm:
                facts[name] = (fm.group(2), set((fm.group(3) or '').split(', ')))
    for em in EDGE.finditer(line.split(' // ')[0]):
        block, args = em.groups()
        names = args.split(':')[0]
        for i, v in enumerate(re.findall(r'%\w+', names)):
            incoming.setdefault((block, i), set()).add(v)

memo = {}
def dynamic(v, seen=()):
    if v in memo:
        return memo[v]
    if v in seen:
        return False
    seen = seen + (v,)
    if v.startswith('%arg') and v not in defs and v not in block_args:
        result = True
    elif v in block_args:
        block, i, _ = block_args[v]
        result = any(dynamic(x, seen) for x in incoming.get((block, i), ()))
    elif v in defs:
        op, operands = defs[v]
        result = op != 'llvm.mlir.constant' and any(dynamic(x, seen) for x in operands)
    else:
        result = False
    if v not in seen[:-1]:
        memo[v] = result
    return result

for v, (kind, formats) in facts.items():
    if not dynamic(v):
        continue
    if mode == 'zero' and kind == 'zero' and v in defs:
        # no operand may itself be known zero: the fact must come from
        # bit-range reasoning, not from a zero flowing in (x & 0)
        if not any(facts.get(x, ('top',))[0] == 'zero' for x in defs[v][1]):
            sys.exit(0)
    if mode == 'phi' and kind == 'nonzero' and v in block_args and block_args[v][2] >= 2:
        sys.exit(0)
    if mode == 'f32' and 'f32' in formats and 'i32' not in formats:
        sys.exit(0)
sys.exit(1)
PYEOF
)
printf '%s\n' "$OUT" | python3 -c "$PY" zero
