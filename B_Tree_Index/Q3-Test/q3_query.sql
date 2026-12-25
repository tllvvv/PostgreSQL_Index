-- range query: narrow range (test)
SELECT show_id, title, release_year FROM netflix_titles WHERE release_year BETWEEN 2014 AND 2015;

-- range query: wide range (test)
SELECT show_id, title, release_year FROM netflix_titles WHERE release_year BETWEEN 2000 AND 2020;

-- create index on release_year
CREATE INDEX release_year_idx ON netflix_titles (release_year);

-- delete index
DROP INDEX release_year_idx;