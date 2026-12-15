#set document(title: "soundness checking zero-analysis")
#set page(margin: 2cm, numbering: "1")
#set text(size: 10.5pt)
#show raw.where(block: true): set text(size: 8pt)
#show raw.where(block: true): block.with(fill: luma(245), inset: 6pt, radius: 3pt, width: 100%)

= soundness checking zero-analysis
Robert Morelli

== what the analysis says
every integer gets a kind (zero / nonzero / top) and maybe a bit range
`[lowestOne, highestOne]`, meaning every set bit is somewhere in there. the
"available int representations" stuff is derived from the range, so if the
range is right that's right too. so those two things are what i check.

== facts → assertions
added an `instrument` option to the pass, no new pass:

```
mlir-opt --load-pass-plugin=build/ZeroAnalysis.dylib \
  --pass-pipeline='builtin.module(zero-analysis{instrument=true})' in.mlir
```

it runs the solver, grabs every non-trivial fact, then inserts a check right
after each value is defined (top of the block for block args):

#table(
  columns: (auto, auto),
  stroke: 0.5pt + luma(180),
  [*fact*], [*check*],
  [`zero`], [`v == 0`],
  [`nonzero`], [`v != 0`],
  [bits in `[lo, hi]`], [`(v & ~mask(lo..hi)) == 0`],
)

the check is a call to `__zero_check(i1 ok, ptr msg)` in a tiny c runtime that
prints the msg and aborts. msg has the c file:line (compile with `-g`, import
with `--mlir-print-debuginfo`) and the fact. set `ZERO_CHECK_KEEP_GOING` and it
prints every distinct failure instead of dying on the first one.

pipeline is clang → mem2reg (or -O1/-O2) → mlir-translate → mlir-opt instrument
→ mlir-translate back → clang link with the runtime. mem2reg-only is the good
one, -O1 instcombine already folds a lot of what my analysis knows.

== running it
- `kernels.c`: 10 little ub-free functions that hit every transfer function,
  driven with random inputs (plus 0, -1, single bits, small numbers). 8 seeds ×
  5M inputs at mem2reg, -O1 and -O2.
- sqlite (`input.c`, already in the repo): 44k–65k checks depending on opt
  level, run on a sql workload with inserts, joins, group by, window
  functions, json, vacuum, etc. 18 runs.

no violations. so i didn't find a real bug.

== the bug (i put it in on purpose)
*this bug was not in my repo, i inserted it.* it's
`soundness/inject-bug.patch`, built separately so the real code stays fine.
it forgets the carry in add:

```
-  auto high = std::max(lhs.hpo(width), rhs.hpo(width)) + 1;
-  high = std::min(width - 1, high);
+  auto high = std::max(lhs.hpo(width), rhs.hpo(width));
```

so it thinks `a + b` can't set a bit higher than either operand. `1 + 1 = 2`
says otherwise. the first run died immediately:

```
zero-analysis soundness violation: kernels.c:78:27 in @k_mix: llvm.add (i32)
  claimed top, set bits within [0, 0]
```

that's `i++` in a for loop. `i` starts at 0, `i + 1` is "bits [0, 0]", the
loop phi joins those, fixed point says `i` is always 0 or 1. it's not.
keep-going mode found 18 broken facts across 7 of the 10 kernels.

== reduced
ran llvm-reduce on the whole kernels + driver program. the interestingness
test (`test_bug.sh`) wants the buggy plugin's checks to fire on an add *and*
the correct plugin's checks to stay quiet, otherwise llvm-reduce just makes
up its own failures with undef/poison. it got it down to a counting loop:

#raw(read("bug_reduced.mlir"), lang: "mlir", block: true)

```
// buggy plugin
// argument: %4 is top; fits i8, i16, i32, i64, f16, f32, f64, F8E4M3
%6 = llvm.add %4, %3 : i64 // %6 is top; fits i8, i16, i32, i64, f16, f32, f64, F8E4M3

// correct plugin
// argument: %4 is top; fits i64
%6 = llvm.add %4, %3 : i64 // %6 is top; fits i64

// running it
zero-analysis soundness violation: bug_reduced.mlir:12:10 in @main: llvm.add (i64) claimed top, set bits within [0, 0]
zero-analysis soundness violation: bug_reduced.mlir:9:10 in @main: block argument #0 (i64) claimed top, set bits within [0, 0]
```

buggy version thinks a counter that goes to 8 fits in an F8E4M3. so i guess
that's one way to save some bytes.
