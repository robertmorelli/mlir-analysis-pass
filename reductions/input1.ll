; ModuleID = '<stdin>'
source_filename = "/private/tmp/claude-501/s/909479026101/scratchpad/in1b.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx27.0.0"

; Function Attrs: noinline nounwind ssp uwtable(sync)
define i32 @checksum(i32 noundef %a, i32 noundef %b, i32 noundef %c) #0 {
entry:
  %shl = shl i32 %a, 8
  %and = and i32 %shl, 255
  %mul = mul i32 %a, 31
  %add = add i32 %mul, %b
  %add1 = add i32 %add, %and
  %cmp = icmp ugt i32 %add1, 1000
  br i1 %cmp, label %if.then, label %if.end

if.then:                                          ; preds = %entry
  %shr = lshr i32 %add1, 3
  %xor = xor i32 %add1, %shr
  br label %if.end

if.end:                                           ; preds = %if.then, %entry
  %acc.0 = phi i32 [ %xor, %if.then ], [ %add1, %entry ]
  %or = or i32 %c, 7
  %add2 = add i32 %acc.0, %or
  ret i32 %add2
}

; Function Attrs: noinline nounwind ssp uwtable(sync)
define i32 @classify(i32 noundef %x, i32 noundef %y) #0 {
entry:
  %cmp = icmp sgt i32 %x, %y
  br i1 %cmp, label %if.then, label %if.end

if.then:                                          ; preds = %entry
  %sub = sub nsw i32 %x, %y
  br label %return

if.end:                                           ; preds = %entry
  %mul = mul nsw i32 %y, 3
  %add = add nsw i32 %mul, 7
  br label %return

return:                                           ; preds = %if.end, %if.then
  %retval.0 = phi i32 [ %sub, %if.then ], [ %add, %if.end ]
  ret i32 %retval.0
}

attributes #0 = { noinline nounwind ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m5" }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}

!0 = !{i32 2, !"SDK Version", [2 x i32] [i32 27, i32 0]}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"uwtable", i32 1}
!3 = !{i32 7, !"frame-pointer", i32 4}
!4 = !{!"Homebrew clang version 23.1.4"}
