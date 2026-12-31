# Full-Text Search

## Objective

Evaluate PostgreSQL full-text search (`tsvector` / `tsquery`) against classical substring matching (`LIKE`).

The evaluation covers four aspects:

1. Morphological matching: lexemes vs literal substrings
2. Boolean vs phrase/proximity matching
3. Exact lexeme vs prefix matching
4. Query performance with and without an FTS index

The dataset contains a precomputed `tsvector` column `fts`.

## Test 1 — Lexeme Matching vs Substring Matching

**Setup.** The same word form (`runs`) is queried through FTS and through `LIKE`. The FTS query is normalized by the `english` dictionary to the lexeme `run`.

**Observation.**

| Query type | Result |
|---|---|
| FTS (`runs`) | 10 rows, including descriptions with `runs`, `running`, and other forms stemming to `run` |
| `LIKE '%runs%'` | 10 rows, all containing the literal character sequence `runs` only |

**Interpretation.** FTS matches lexemes, not raw strings. After tokenization, stop-word removal, and stemming, `run`, `runs`, and `running` collapse to the same lexeme `run`, so the FTS query returns all morphological variants. `LIKE` performs a literal substring comparison and returns only exact occurrences of `runs`.

**Conclusion.** FTS provides higher recall for natural-language queries. `LIKE` is deterministic and simple but performs no linguistic normalization.

## Test 2 — Boolean vs Phrase/Proximity Matching

**Setup.** Two FTS queries are compared on the same pair of terms (`love`,`family`): a Boolean conjunction and a phrase operator with adjacency (`<->`).

**Observation.**

| Operator | Result |
|---|---|
| `&` (Boolean AND) | 10 rows — both lexemes present anywhere in the document, in any order |
| `<->` (adjacent, ordered) | 3 rows — lexemes adjacent after tokenization, in the specified order |

**Interpretation.** `&` is a document-level Boolean condition: it only requires both lexemes to exist somewhere in the `tsvector`. The `<->` operator enforces positional adjacency and preserves word order. The distance between lexemes can be controlled with `<N>`, which allows gaps of up to N positions.

**Conclusion.** Boolean operators are suitable for relevance-style filtering; phrase and proximity operators are required when word order and distance carry meaning.

## Test 3 — Exact Lexeme vs Prefix Matching

**Setup.** Three queries are compared for the fragment `fam`:

- exact lexeme match
- prefix match with the `:*` operator
- substring match with `LIKE`

**Observation.**

| Query type | Result |
|---|---|
| Exact lexeme `fam` | 0 rows — no such lexeme exists in the indexed descriptions |
| Prefix `fam:*` | rows containing lexemes starting with `fam`, e.g. `family`, `families` |
| `LIKE '%fam%'` | rows containing the substring `fam` in raw text |

**Interpretation.** `fam:*` performs prefix matching over lexemes stored in the `tsvector`. The exact query returns nothing because `fam` is not a stored lexeme. `LIKE` matches raw characters and therefore behaves differently: it can match fragments inside unrelated words, and a leading wildcard typically prevents efficient B-tree index usage.

**Conclusion.** The `:*` operator is the idiomatic FTS approach to prefix search.

## Test 4 — Query Performance: Indexed FTS vs Sequential Scan

**Setup.** The same FTS query on the lexeme `cat` is executed twice: with the `inx_fts` index available and with the index disabled (sequential scan). Each mode was measured over 10 runs; `EXPLAIN ANALYZE` plans were captured.

**Benchmark**

| Mode | Runs | Avg, ms | Min, ms | Max, ms |
|---|---:|---:|---:|---:|
| FTS index | 10 | 0.119 | 0.106 | 0.137 |
| Sequential scan | 10 | 3.386 | 2.801 | 3.969 |

**Interpretation.** The `tsvector` index changes the plan from a sequential scan over ~8.8k rows to a bitmap index scan. In this dataset, execution time drops from ~3.4 ms to ~0.12 ms on average — roughly a 28x speedup.

**Conclusion.** A `tsvector` index is essential for FTS performance. Without it, FTS still returns correct results but is limited by full-table scanning.