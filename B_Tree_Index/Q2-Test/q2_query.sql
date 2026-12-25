-- point lookup by title (test)
SELECT show_id, type FROM netflix_titles WHERE type = 'Movie';

-- create index on title
CREATE INDEX type_idx ON netflix_titles (type);

-- delete index
DROP INDEX type_idx;