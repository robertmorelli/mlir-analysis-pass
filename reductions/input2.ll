; ModuleID = '/private/tmp/claude-501/s/909479026101/scratchpad/in2.c'
source_filename = "/private/tmp/claude-501/s/909479026101/scratchpad/in2.c"
target datalayout = "e-m:o-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-n32:64-S128-Fn32"
target triple = "arm64-apple-macosx27.0.0"

; Function Attrs: nounwind ssp uwtable(sync)
define range(i32 1, 0) i32 @pick(i32 noundef %c, i32 noundef %a, i32 noundef %b, i32 noundef %d) local_unnamed_addr #0 {
entry:
  %cmp = icmp sgt i32 %c, 0
  br i1 %cmp, label %if.then, label %if.else

if.then:                                          ; preds = %entry
  %or = or i32 %a, 1
  br label %if.end6

if.else:                                          ; preds = %entry
  %cmp1 = icmp slt i32 %c, 0
  br i1 %cmp1, label %if.then2, label %if.else4

if.then2:                                         ; preds = %if.else
  %or3 = or i32 %b, 4
  br label %if.end6

if.else4:                                         ; preds = %if.else
  %or5 = shl i32 %d, 2
  %shl = or i32 %or5, 64
  br label %if.end6

if.end6:                                          ; preds = %if.then2, %if.else4, %if.then
  %r.0 = phi i32 [ %or, %if.then ], [ %or3, %if.then2 ], [ %shl, %if.else4 ]
  %add = add i32 %b, %a
  tail call void @sink(i32 noundef %add) #2
  %cmp715.not = icmp eq i32 %d, 0
  br i1 %cmp715.not, label %for.cond.cleanup, label %for.body

for.cond.cleanup:                                 ; preds = %for.body, %if.end6
  ret i32 %r.0

for.body:                                         ; preds = %if.end6, %for.body
  %i.016 = phi i32 [ %inc, %for.body ], [ 0, %if.end6 ]
  %mul = mul i32 %i.016, %a
  tail call void @sink(i32 noundef %mul) #2
  %inc = add nuw i32 %i.016, 1
  %exitcond.not = icmp eq i32 %inc, %d
  br i1 %exitcond.not, label %for.cond.cleanup, label %for.body, !llvm.loop !10
}

declare void @sink(i32 noundef) local_unnamed_addr #1

attributes #0 = { nounwind ssp uwtable(sync) "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m5" }
attributes #1 = { "frame-pointer"="non-leaf-no-reserve" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="apple-m1" "target-features"="+aes,+altnzcv,+ccdp,+ccidx,+ccpp,+complxnum,+crc,+dit,+dotprod,+flagm,+fp-armv8,+fp16fml,+fptoint,+fullfp16,+jsconv,+lse,+neon,+pauth,+perfmon,+predres,+ras,+rcpc,+rdm,+sb,+sha2,+sha3,+specrestrict,+ssbs,+v8.1a,+v8.2a,+v8.3a,+v8.4a,+v8a" "tune-cpu"="apple-m5" }
attributes #2 = { nounwind }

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
!10 = distinct !{!10, !11, !12}
!11 = !{!"llvm.loop.mustprogress"}
!12 = !{!"llvm.loop.unroll.disable"}
