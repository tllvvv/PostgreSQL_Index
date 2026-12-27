# B-Tree Indexes: When They Pay Off and When They Don't

## Overview

Study of B-tree index benefits on the [Kaggle Netflix Shows dataset](https://www.kaggle.com/datasets/shivamb/netflix-shows) (8,807 records). The goal is to determine when B-tree indexes are genuinely justified and when they are redundant overhead.

## Dataset

| Property | Value |
|---|---|
| Source | Kaggle — Netflix Shows |
| Records | 8,807 |
| License | CC0: Public Domain |
| Format | CSV |

## Hypotheses

1. **H1 — High-cardinality lookups benefit most.** When a column has many distinct values (like `title`), an index can jump straight to the matching row instead of scanning the whole table. Point lookups should therefore be much faster with a B-tree index.
2. **H2 — Range queries only pay off when the range is narrow.** If you ask for a few years, the index reads just those rows and the gain is real. If the range covers most of the table, scanning the whole table sequentially is cheaper, so the optimizer should correctly ignore the index.
3. **H3 — Low-cardinality columns are poor index candidates.** Columns like `type` or `rating` have only a handful of distinct values. The query returns a large fraction of the table anyway, so the index brings no benefit — the optimizer should stick with a sequential scan.
4. **H4 — B-tree helps with prefixes, not substrings.** A `LIKE 'The%'` prefix query is essentially a range, so a B-tree index can serve it. A `LIKE '%the%'` substring query cannot use the index — every row has to be checked, so a sequential scan is just as good.

## Test description

| ID | Test | Column | Predicate type |
|---|---|---|---|
| Q1 | High-cardinality equality | `title` | `=` |
| Q2 | Low-cardinality equality | `type` | `=` |
| Q3a | Narrow range | `release_year` | `BETWEEN 2014 AND 2015` |
| Q3b | Wide range | `release_year` | `BETWEEN 2000 AND 2020` |
| Q4a | Prefix search | `title` | `LIKE 'The%'` |
| Q4b | Substring search | `title` | `LIKE '%the%'` |

## Results

| Query | Plan (no index) | Plan (with index) | Time no index | Time with index | Speedup | Index size |
|---|---|---|---|---|---|---|
| `title = 'Ganglands'` | Seq Scan | Index Scan | 1.531 ms | 0.047 ms | 32.57x | 352 kB |
| `type = 'Movie'` | Seq Scan | Seq Scan | 2.327 ms | 2.327 ms | ~1x | 80 kB |
| `release_year BETWEEN 2014 AND 2015` | Seq Scan | Bitmap Heap Scan | 1.946 ms | 0.463 ms | 4.20x | 80 kB |
| `release_year BETWEEN 2000 AND 2020` | Seq Scan | Seq Scan | 2.573 ms | 2.573 ms | ~1x | 80 kB |
| `title LIKE 'The%'` | Seq Scan | Bitmap Heap Scan | 2.110 ms | 0.892 ms | 2.36x | 352 kB |
| `title LIKE '%the%'` | Seq Scan | Seq Scan | 2.486 ms | 2.486 ms | ~1x | 352 kB |


## Conclusions

| Hypothesis | Result | Comment |
|---|---|---|
| H1 | Confirmed | Point lookup on `title` gave a 32× speedup |
| H2 | Confirmed | Narrow range 4× faster; wide range — Seq Scan kept |
| H3 | Confirmed | `type` index never used, no speedup |
| H4 | Confirmed | Prefix `LIKE` used the index; substring `LIKE` did not |

The takeaway: a B-tree index pays off when it lets the database **skip rows** — high-cardinality equality, narrow ranges, and prefix searches. It's redundant when the query **has to read most rows anyway** — low-cardinality filters, wide ranges, and substring searches. Adding an index is not free: it costs disk space and write time, and for the wrong queries it simply never gets used.