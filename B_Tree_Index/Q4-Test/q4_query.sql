-- prefix LIKE (test): expect index usage with text_pattern_ops
SELECT show_id, title FROM netflix_titles WHERE title LIKE 'The%';

-- substring LIKE (test): expect Seq Scan even with index
EXPLAIN ANALYZE SELECT show_id, title FROM netflix_titles WHERE title LIKE '%the%';

-- create index on title (text_pattern_ops for prefix LIKE)
CREATE INDEX title_idx ON netflix_titles (title text_pattern_ops);

-- delete index
DROP INDEX title_idx;