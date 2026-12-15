target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx27.0.0"

define i32 @main() {
  br label %1

1:                                                ; preds = %3, %0
  %.0 = phi i64 [ 0, %0 ], [ %4, %3 ]
  %2 = icmp slt i64 %.0, 8
  br i1 %2, label %3, label %5

3:                                                ; preds = %1
  %4 = add i64 %.0, 1
  br label %1

5:                                                ; preds = %1
  ret i32 0
}
