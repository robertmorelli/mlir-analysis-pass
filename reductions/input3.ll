; ModuleID = '/private/tmp/claude-501/s/909479026101/scratchpad/in3.c'
source_filename = "/private/tmp/claude-501/s/909479026101/scratchpad/in3.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx27.0.0"

; Function Attrs: nofree norecurse nosync nounwind ssp memory(argmem: read) uwtable(sync)
define i64 @pack(ptr nofree noundef readonly captures(none) %p, i32 noundef %n) local_unnamed_addr #0 {
entry:
  %cmp17 = icmp sgt i32 %n, 0
  br i1 %cmp17, label %for.body.preheader, label %for.cond.cleanup

for.body.preheader:                               ; preds = %entry
  %wide.trip.count = zext nneg i32 %n to i64
  br label %for.body

for.cond.cleanup:                                 ; preds = %for.body, %entry
  %h.0.lcssa = phi i64 [ 0, %entry ], [ %add7, %for.body ]
  ret i64 %h.0.lcssa

for.body:                                         ; preds = %for.body.preheader, %for.body
  %indvars.iv = phi i64 [ 0, %for.body.preheader ], [ %indvars.iv.next, %for.body ]
  %h.019 = phi i64 [ 0, %for.body.preheader ], [ %add7, %for.body ]
  %arrayidx = getelementptr inbounds nuw [8 x i8], ptr %p, i64 %indvars.iv
  %0 = load i16, ptr %arrayidx, align 4, !tbaa !10
  %conv = zext i16 %0 to i64
  %shl = shl nuw nsw i64 %conv, 32
  %len = getelementptr inbounds nuw i8, ptr %arrayidx, i64 2
  %1 = load i16, ptr %len, align 2, !tbaa !13
  %conv3 = zext i16 %1 to i64
  %xor = xor i64 %shl, %h.019
  %mul = mul nuw nsw i64 %conv3, 2654435761
  %add = add i64 %xor, %mul
  %off = getelementptr inbounds nuw i8, ptr %arrayidx, i64 4
  %2 = load i32, ptr %off, align 4, !tbaa !14
  %conv6 = zext i32 %2 to i64
  %add7 = add i64 %add, %conv6
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond.not = icmp eq i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond.not, label %for.cond.cleanup, label %for.body, !llvm.loop !15
}

attributes #0 = { nofree norecurse nosync nounwind ssp memory(argmem: read) uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m5" }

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
!10 = !{!11, !12, i64 0}
!11 = !{!"packed", !12, i64 0, !12, i64 2, !7, i64 4}
!12 = !{!"short", !8, i64 0}
!13 = !{!11, !12, i64 2}
!14 = !{!11, !7, i64 4}
!15 = distinct !{!15, !16, !17}
!16 = !{!"llvm.loop.mustprogress"}
!17 = !{!"llvm.loop.unroll.disable"}
