#set document(title: "soundness checking zero analysis")
#set page(margin: 2cm, numbering: "1")
#set text(size: 10.5pt)
#show raw.where(block: true): set text(size: 8pt)
#show raw.where(block: true): block.with(fill: luma(245), inset: 6pt, radius: 3pt, width: 100%)

= soundness checking zero analysis
Robert Morelli

my analysis tracks if an int is zero or nonzero and which bits `[lo, hi]` can
be set. i added an `instrument` option to the pass that adds a check after
every value it knows something about:

```
zero                 ->  v == 0
nonzero              ->  v != 0
set bits in [lo, hi] ->  (v & ~mask(lo..hi)) == 0
```

`whoops.patch` introduces an off by one error in the
analysis of add since it doesnt account for the carry bit. the result is
unsoundness on a simple counting loop:

#raw(read("bug_reduced.mlir"), lang: "mlir", block: true)

```
zero-analysis soundness violation: bug_reduced.mlir:12:10 in @main: llvm.add (i64)
  claimed top, set bits within [0, 0]
```
