-- point lookup by title (test)
SELECT show_id, title FROM netflix_titles WHERE title = 'Ganglands';

-- create index on title
CREATE INDEX title_idx ON netflix_titles (title);

-- delete index
DROP INDEX title_idx;