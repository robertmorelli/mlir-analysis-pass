; ModuleID = '/private/tmp/claude-501/s/909479026101/scratchpad/in3b.c'
source_filename = "/private/tmp/claude-501/s/909479026101/scratchpad/in3b.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx27.0.0"

; Function Attrs: mustprogress nofree norecurse nosync nounwind ssp willreturn memory(none) uwtable(sync)
define i64 @pack(i16 noundef zeroext %tag, i16 noundef zeroext %len, i32 noundef %off, i64 noundef %h) local_unnamed_addr #0 {
entry:
  %conv = zext i16 %tag to i64
  %shl = shl nuw nsw i64 %conv, 32
  %conv1 = zext i16 %len to i64
  %xor = xor i64 %h, %shl
  %mul = mul nuw nsw i64 %conv1, 2654435761
  %conv2 = zext i32 %off to i64
  %add = add nuw nsw i64 %mul, %conv2
  %add3 = add i64 %add, %xor
  %shr = lshr i64 %add3, 17
  %xor4 = xor i64 %shr, %add3
  ret i64 %xor4
}

attributes #0 = { mustprogress nofree norecurse nosync nounwind ssp willreturn memory(none) uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m5" }

!llvm.module.flags = !{!0, !1, !2, !3}
!llvm.ident = !{!4}
!llvm.errno.tbaa = !{!5}

!0 = !{i32 2, !"SDK Version", [2 x i32] [i32 27, i32 0]}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"uwtable", i32 1}
!3 = !{i32 7, !"frame-pointer", i32 4}
!4 = !{!"Homebrew clang version 23.1.4"}
!5 = !{!6, !7, i64 0}
!6 = !{!"__libc_errno", !7, i64 0}
!7 = !{!"int", !8, i64 0}
!8 = !{!"omnipotent char", !9, i64 0}
!9 = !{!"Simple C/C++ TBAA"}
