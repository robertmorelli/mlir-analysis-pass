/* Runtime for zero-analysis{instrument=true}.
   By default the first violated fact aborts the program.  With
   ZERO_CHECK_KEEP_GOING set, each distinct violated fact is reported once and
   the program continues. */
#include <stdio.h>
#include <stdlib.h>

#define MAX_SEEN 4096
static const char *seen[MAX_SEEN];
static int nseen;

void __zero_check(_Bool ok, const char *msg) {
  if (ok)
    return;
  if (!getenv("ZERO_CHECK_KEEP_GOING")) {
    fprintf(stderr, "zero-analysis soundness violation: %s\n", msg);
    abort();
  }
  for (int i = 0; i < nseen; i++)
    if (seen[i] == msg)
      return;
  if (nseen < MAX_SEEN)
    seen[nseen++] = msg;
  fprintf(stderr, "zero-analysis soundness violation: %s\n", msg);
}
