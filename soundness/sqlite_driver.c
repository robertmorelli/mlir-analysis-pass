/* A SQL workload for the instrumented SQLite: sqlite_driver [rows] [seed]. */
#include <stdio.h>
#include <stdlib.h>
/* The few declarations needed from sqlite3.h (the header is embedded in the
   amalgamation, ../input.c). */
typedef struct sqlite3 sqlite3;
int sqlite3_open(const char *, sqlite3 **);
int sqlite3_close(sqlite3 *);
int sqlite3_exec(sqlite3 *, const char *, int (*)(void *, int, char **, char **), void *, char **);
const char *sqlite3_errmsg(sqlite3 *);
void sqlite3_free(void *);
#define SQLITE_OK 0

static void run(sqlite3 *db, const char *sql) {
  char *err = 0;
  if (sqlite3_exec(db, sql, 0, 0, &err) != SQLITE_OK) {
    fprintf(stderr, "sql error: %s\n  in: %s\n", err, sql);
    sqlite3_free(err);
    exit(2);
  }
}

static int count;
static int cb(void *p, int n, char **v, char **c) { (void)p; (void)v; (void)c; count += n; return 0; }

int main(int argc, char **argv) {
  int rows = argc > 1 ? atoi(argv[1]) : 20000;
  int seed = argc > 2 ? atoi(argv[2]) : 1;
  sqlite3 *db;
  sqlite3_open(":memory:", &db);
  char buf[512];
  snprintf(buf, sizeof buf, "SELECT abs(random()) %% 1 FROM (SELECT %d);", seed);
  run(db, buf);
  run(db, "CREATE TABLE t(a INTEGER PRIMARY KEY, b INT, c REAL, d TEXT, e BLOB);");
  run(db, "CREATE INDEX tb ON t(b); CREATE INDEX td ON t(d, c);");
  run(db, "BEGIN;");
  for (int i = 0; i < rows; i++) {
    long long v = (long long)i * 2654435761u ^ ((long long)seed << 20);
    snprintf(buf, sizeof buf,
             "INSERT INTO t(b,c,d,e) VALUES(%lld, %d.%d, 'row%x_%d', randomblob(%d));",
             v % 100003 - 50000, i % 977, i % 13, i * 7919, seed, i % 64);
    run(db, buf);
  }
  run(db, "COMMIT;");
  const char *queries[] = {
    "SELECT b % 7, count(*), sum(c), avg(b), max(d), min(e) FROM t GROUP BY 1 ORDER BY 2 DESC;",
    "SELECT * FROM t WHERE b BETWEEN -1000 AND 1000 ORDER BY d LIMIT 50;",
    "SELECT d, length(e), hex(substr(e, 1, 4)), b << 3, b >> 2, b & 255, b | 4096, ~b FROM t WHERE a % 97 = 0;",
    "SELECT x.a, y.a FROM t x JOIN t y ON x.b = y.b + 1 LIMIT 200;",
    "UPDATE t SET c = c * 1.5, b = b / 3 WHERE a % 5 = 0;",
    "DELETE FROM t WHERE a % 11 = 0;",
    "WITH RECURSIVE r(n) AS (SELECT 1 UNION ALL SELECT n * 3 % 1000003 FROM r LIMIT 5000) SELECT sum(n), count(DISTINCT n % 1000) FROM r;",
    "SELECT printf('%08x %5.2f %s', b, c, upper(d)), instr(d, '_'), replace(d, 'row', 'R') FROM t LIMIT 300;",
    "SELECT json_object('a', a, 'b', b), json_extract(json_array(a, b, c), '$[1]') FROM t LIMIT 300;",
    "SELECT b, row_number() OVER (PARTITION BY b % 10 ORDER BY c), sum(b) OVER (ORDER BY a ROWS 3 PRECEDING) FROM t LIMIT 500;",
    "SELECT typeof(b), quote(c), cast(d AS INTEGER), unicode(d), zeroblob(3) = x'000000' FROM t LIMIT 300;",
    "CREATE TABLE u AS SELECT b, group_concat(d) g FROM t GROUP BY b; SELECT count(*), sum(length(g)) FROM u;",
    "PRAGMA integrity_check;",
    "VACUUM;",
    "SELECT count(*) FROM t WHERE d LIKE 'row1%' OR d GLOB '*_7' ;",
  };
  for (unsigned q = 0; q < sizeof queries / sizeof *queries; q++)
    if (sqlite3_exec(db, queries[q], cb, 0, 0) != SQLITE_OK) {
      fprintf(stderr, "query %u failed: %s\n", q, sqlite3_errmsg(db));
      return 2;
    }
  sqlite3_close(db);
  printf("ok %d rows\n", count);
  return 0;
}
