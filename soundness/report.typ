#set document(title: "Dynamic soundness checking of zero-analysis")
#set page(margin: 2cm, numbering: "1")
#set text(size: 10.5pt)
#set par(justify: true)
#show raw.where(block: true): set text(size: 8pt)
#show raw.where(block: true): block.with(fill: luma(245), inset: 6pt, radius: 3pt, width: 100%)

= Dynamic soundness checking of `zero-analysis`

Robert Morelli

== The analysis

`zero-analysis` is a sparse forward dataflow analysis over the MLIR LLVM
dialect. For every integer SSA value it computes an `IntReprState`:

- a *kind*: `zero`, `nonzero`, or `top` (unknown), plus bottom for
  unreachable code, and
- optionally a *bit range* `[lowestOne, highestOne]`: every set bit of the
  value is claimed to lie in that range (outside it, the value is all zeros).

From the bit range it derives which formats ("i8 … i64, f16, f32, f64,
F8E4M3") could hold the value exactly. That last step is derived and only
printed. The facts that can actually be wrong are the kind and the bit range,
so those are what I check.

== Turning facts into assertions

I added an `instrument` option to the existing pass rather than writing a new
one:

```
mlir-opt --load-pass-plugin=build/ZeroAnalysis.dylib \
  --pass-pipeline='builtin.module(zero-analysis{instrument=true})' in.mlir
```

Without the option the pass behaves exactly as before. With it, the pass first
runs the solver to a fixed point, then collects every integer value in an
`llvm.func` (operation results and block arguments) whose state is neither
bottom nor plain `top`, skipping constants. Only after collecting everything
does it mutate the IR, so the facts are the ones computed on the original
program. For each fact it builds an `i1` that holds exactly when the fact is
true of the concrete value (`Instrument.cpp`):

#table(
  columns: (auto, auto),
  stroke: 0.5pt + luma(180),
  [*fact*], [*runtime condition*],
  [`zero`], [`v == 0`],
  [`nonzero`], [`v != 0`],
  [bits within `[lo, hi]`], [`(v & ~mask(lo..hi)) == 0`],
)

The conditions are joined with `and`. The check goes immediately after the
definition (at the top of the block for a block argument, after any
`landingpad`) as a call into a tiny C runtime:

```
llvm.call @__zero_check(%ok, %msg) : (i1, !llvm.ptr) -> ()
```

`%msg` points to a private string global that names the source position, the
function, the operation and the claimed fact. Clang is run with `-g` and the
import with `--mlir-print-debuginfo`, so the position is the C file and line
taken from the `FileLineColLoc` inside the imported debug location. The runtime
(`runtime/zero_check.c`) prints the message and aborts. With
`ZERO_CHECK_KEEP_GOING` set, it instead reports each distinct violated fact
once and keeps running, which makes it easy to see everything a bug breaks.

For example, for the first reduced input from the llvm-reduce assignment
(`(x << 1) & 1`), the pass inserts:

```
%1 = llvm.shl %arg0, %0 : i32               // claimed: set bits within [1, 31]
%5 = llvm.and %1, %c-2 : i32                // c-2 = ~mask(1..31) = 1
%6 = llvm.icmp "eq" %5, %c0 : i32
llvm.call @__zero_check(%6, @msg0)
%9 = llvm.and %1, %0 : i32                  // claimed: zero
%12 = llvm.icmp "eq" %9, %c0 : i32
llvm.call @__zero_check(%12, @msg1)
```

== The pipeline

`soundness/build.sh` takes a C file to an instrumented executable:

```
clang -g -O0 -Xclang -disable-O0-optnone -emit-llvm   (or clang -g -O1 / -O2)
opt -passes=mem2reg                                    (SSA, but no InstCombine)
mlir-translate --import-llvm --mlir-print-debuginfo
mlir-opt  ... zero-analysis{instrument=true}
mlir-translate --mlir-to-llvmir
clang -O1 out.ll runtime/zero_check.c driver.c
```

I prepared the IR two ways on purpose. At `-O1` and above, InstCombine has
already folded much of what my analysis can prove (it uses known bits too),
so mem2reg-only IR leaves more for the analysis to do and more for the checks
to catch.

== Running it

*Programs and inputs.*

- `soundness/kernels.c`: ten integer kernels written to hit every transfer
  function (masks, shifts by constants, `zext`/`sext`/`trunc`, `add`, `sub`,
  `mul`, signed and unsigned `div`/`rem`, `select`, loops and branches feeding
  phis). They are written to have no undefined behaviour for any input.
  `driver.c` calls them on pseudo-random inputs from xorshift, with edge cases
  mixed in (0, all ones, single bits, small numbers).
- SQLite 3.53.4 (the amalgamation, `input.c`), driven by
  `soundness/sqlite_driver.c`: inserts, indexes, group-by, joins, window
  functions, JSON, `printf`, recursive CTEs, `UPDATE`/`DELETE`,
  `integrity_check` and `VACUUM`.

#table(
  columns: (auto, auto, auto, auto),
  stroke: 0.5pt + luma(180),
  [*program*], [*IR prep*], [*checks inserted*], [*runs*],
  [kernels], [mem2reg], [151], [8 seeds × 5M input tuples],
  [kernels], [-O1], [120], [8 seeds × 5M],
  [kernels], [-O2], [151], [8 seeds × 5M],
  [SQLite], [-O1], [64,752], [12 runs, 7k–84k rows],
  [SQLite], [mem2reg], [44,564], [6 runs, 5k–30k rows],
)

*Result: no violations.* My analysis held up on every run, so I found no
unintentional soundness bug. Beforehand I had reread every transfer function
looking for one: the cases I was most worried about (`trunc` of a value whose
range straddles the new width, `ashr` of a possibly negative value, `srem` with
a possibly negative divisor, and joins involving `zero`) all reason correctly.

== The bug (inserted on purpose)

Because the checker found nothing, I made one transfer function unsound, as the
assignment allows. *This bug was not in my repository. I inserted it to have
something to find.* It is kept as `soundness/inject-bug.patch` and built in a
separate directory, so the real `ZeroAnalysis.cpp` stays correct:

```
 IntReprState transitionAdd(IntReprState lhs, IntReprState rhs, int width) {
   ...
   auto low = std::min(lhs.lpo(), rhs.lpo());
-  auto high = std::max(lhs.hpo(width), rhs.hpo(width)) + 1;
-  high = std::min(width - 1, high);
+  auto high = std::max(lhs.hpo(width), rhs.hpo(width));
   return IntReprState(Kind::Top, low, high);
 }
```

It is a realistic mistake: it forgets the carry. If both operands have set bits
only in `[lo, hi]`, their sum can set bit `hi + 1` (`1 + 1 = 2`). The patched
rule claims it cannot.

The first run of the instrumented kernels aborted right away:

```
zero-analysis soundness violation: kernels.c:78:27 in @k_mix: llvm.add (i32)
  claimed top, set bits within [0, 0]
```

`kernels.c:78:27` is the `i++` of `for (int i = 0; i < 4; i++)`. The bug feeds
on itself around the loop: `i` starts as `zero`, `i + 1` is claimed to lie in
bits `[0, 0]`, the join at the loop header gives `i` bits `[0, 0]`, and the
fixed point claims `i` is always 0 or 1, even though it reaches 2 on the second
increment. With `ZERO_CHECK_KEEP_GOING`, one run lists 18 distinct violated
facts in 7 of the 10 kernels, every one an `llvm.add` or a loop phi fed by one.

== The reduced trigger

To get a minimal witness I ran llvm-reduce on the whole kernels-plus-driver
program (`kernels.c` and `driver.c` in one file, compiled with `-O0` plus
`mem2reg`, so it has its own `main`). The
interestingness test `soundness/test_bug.sh` is *differential*. A file is
interesting when

+ instrumenting it with the *buggy* plugin and running it reports a violated
  `llvm.add` fact, *and*
+ instrumenting it with the *correct* plugin and running it reports no
  violation and does not hang.

The second condition matters. Without it, llvm-reduce could "find" violations
it created itself, by substituting `undef` or `poison` for operands, or by
breaking the program so it reads garbage. This is the result, as MLIR (the
`main` that llvm-reduce left behind, with debug metadata removed):

#raw(read("bug_reduced.mlir"), lang: "mlir", block: true)

llvm-reduce shrank 445 lines of IR to a bare counting loop,
`for (i = 0; i < 8; i++) ;`. That is the essence of the bug. At the fixed
point the buggy analysis claims the counter's set bits lie in `[0, 0]`
(`i ∈ {0, 1}`, so it "fits" even in F8E4M3), while the counter
really reaches 8. The correct analysis gives up and says the counter needs the full i64,
which is right: my domain has no widening that could bound it more tightly.

```
// annotations, buggy plugin (inject-bug.patch):
// argument: %4 is top; fits i8, i16, i32, i64, f16, f32, f64, F8E4M3
%6 = llvm.add %4, %3 : i64 // %6 is top; fits i8, i16, i32, i64, f16, f32, f64, F8E4M3

// annotations, correct plugin:
// argument: %4 is top; fits i64
%6 = llvm.add %4, %3 : i64 // %6 is top; fits i64

// running the program instrumented by the buggy plugin (ZERO_CHECK_KEEP_GOING=1):
zero-analysis soundness violation: bug_reduced.mlir:12:10 in @main: llvm.add (i64) claimed top, set bits within [0, 0]
zero-analysis soundness violation: bug_reduced.mlir:9:10 in @main: block argument #0 (i64) claimed top, set bits within [0, 0]
```

The reduced IR is `soundness/bug_reduced.ll`. Rerun the test with
`BUGGY_PLUGIN=<buggy build>/ZeroAnalysis.dylib ./test_bug.sh bug_reduced.ll`.

== Takeaways

- Turning facts into assertions is straightforward when the domain has a
  direct runtime meaning. For a bit-range domain it is one mask and one compare
  per fact. The work is in the plumbing: inserting after definitions and at
  block starts, skipping terminators, keeping messages readable.
- The checker only checks the program points and inputs that actually run. No
  violation over 120M random input tuples (each run through all ten kernels) and 18 SQLite runs is evidence,
  not proof. Facts in code that never ran (for example most of SQLite's error
  paths) were never tested.
- A carry bug is invisible on straight-line code with small constants, but a
  loop amplifies it: the wrong fact goes back into the phi and becomes a
  confident, wrong fixed point. One `for` loop was enough to expose it.
- A differential interestingness test (buggy plugin fails, correct plugin
  passes) is what makes llvm-reduce trustworthy for soundness bugs.
