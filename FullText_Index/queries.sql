-- FTS match by lexeme (run, runs, running -> "run")
SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'runs') LIMIT 10;

-- LIKE match by literal substring
SELECT show_id, description FROM netflix_titles WHERE description LIKE '%runs%' LIMIT 10;

-- boolean AND: both lexemes anywhere in the document
SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'love & family') LIMIT 10;

-- phrase: lexemes adjacent and in order
SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'love <-> family') LIMIT 10;

-- exact lexeme (expected: 0 rows)
SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'fam') LIMIT 10;

-- prefix match
SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'fam:*') LIMIT 10;

-- substring match
SELECT show_id, description FROM netflix_titles WHERE description LIKE '%fam%' LIMIT 10;

-- indexed FTS plan (uses inx_fts)
EXPLAIN ANALYZE SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'cat');

-- non-indexed FTS plan (drop, measure, recreate)
DROP INDEX inx_fts;
EXPLAIN ANALYZE SELECT show_id, description FROM netflix_titles WHERE fts @@ to_tsquery('english', 'cat');
CREATE INDEX inx_fts ON netflix_titles USING GIN (fts);

-- point lookup by type (baseline)
SELECT show_id, type FROM netflix_titles WHERE type = 'Movie';

-- create index on type
CREATE INDEX type_idx ON netflix_titles (type);

-- drop index
DROP INDEX type_idx;