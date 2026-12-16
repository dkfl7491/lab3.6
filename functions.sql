-- Серверные SQL-функции библиотеки. Устанавливаются поверх существующей схемы.
BEGIN;

CREATE OR REPLACE FUNCTION public.get_books()
RETURNS TABLE (book_id int,title text,author text,genre text,total_copies int)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT b.book_id,b.title,a.full_name AS author,g.name AS genre,b.total_copies FROM books b INNER JOIN authors a USING(author_id) INNER JOIN genres g USING(genre_id) ORDER BY b.book_id;
$$;

CREATE OR REPLACE FUNCTION public.search_books(text)
RETURNS TABLE (book_id int,title text,total_copies int)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT book_id,title,total_copies FROM books WHERE title ILIKE '%' || $1 || '%' ORDER BY title;
$$;

CREATE OR REPLACE FUNCTION public.available_books()
RETURNS TABLE (book_id int,title text,available bigint)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT b.book_id,b.title,b.total_copies-COUNT(l.loan_id) AS available FROM books b LEFT JOIN loans l ON b.book_id=l.book_id AND l.return_date IS NULL GROUP BY b.book_id HAVING b.total_copies>COUNT(l.loan_id) ORDER BY b.book_id;
$$;

CREATE OR REPLACE FUNCTION public.add_reader(text, text)
RETURNS TABLE (reader_id int,full_name text)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    INSERT INTO readers(full_name,phone) VALUES($1,$2) RETURNING reader_id,full_name;
$$;

CREATE OR REPLACE FUNCTION public.lock_book(int)
RETURNS TABLE (book_id int)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT book_id FROM books WHERE book_id=$1 FOR UPDATE;
$$;

CREATE OR REPLACE FUNCTION public.issue_book(int, int, int)
RETURNS TABLE (loan_id int,due_date date)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    INSERT INTO loans(book_id,reader_id,employee_id) SELECT book_id,$2,$3 FROM books b WHERE book_id=$1 AND total_copies>(SELECT COUNT(*) FROM loans l WHERE l.book_id=b.book_id AND return_date IS NULL) RETURNING loan_id,due_date;
$$;

CREATE OR REPLACE FUNCTION public.return_book(int)
RETURNS TABLE (loan_id int,return_date date)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    UPDATE loans SET return_date=CURRENT_DATE WHERE loan_id=$1 AND return_date IS NULL RETURNING loan_id,return_date;
$$;

CREATE OR REPLACE FUNCTION public.overdue_books()
RETURNS TABLE (loan_id int,title text,full_name text,due_date date,overdue_days int)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT l.loan_id,b.title,r.full_name,l.due_date,CURRENT_DATE-l.due_date AS overdue_days FROM loans l JOIN books b USING(book_id) JOIN readers r USING(reader_id) WHERE l.return_date IS NULL AND l.due_date<CURRENT_DATE ORDER BY overdue_days DESC;
$$;

CREATE OR REPLACE FUNCTION public.genre_stats()
RETURNS TABLE (name text,titles bigint,copies bigint,avg_copies numeric)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT g.name,COUNT(b.book_id) AS titles,COALESCE(SUM(b.total_copies),0) AS copies,ROUND(AVG(b.total_copies),2) AS avg_copies FROM genres g LEFT JOIN books b USING(genre_id) GROUP BY g.genre_id ORDER BY g.name;
$$;

CREATE OR REPLACE FUNCTION public.popular_books()
RETURNS TABLE (title text,times_borrowed bigint)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT b.title,COUNT(l.loan_id) AS times_borrowed FROM books b LEFT JOIN loans l USING(book_id) GROUP BY b.book_id ORDER BY times_borrowed DESC,b.book_id LIMIT 5;
$$;

CREATE OR REPLACE FUNCTION public.inactive_readers()
RETURNS TABLE (reader_id int,full_name text)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT r.reader_id,r.full_name FROM readers r WHERE NOT EXISTS(SELECT 1 FROM loans l WHERE l.reader_id=r.reader_id AND l.return_date IS NULL) ORDER BY r.reader_id;
$$;

CREATE OR REPLACE FUNCTION public.get_readers()
RETURNS SETOF readers
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT * FROM readers ORDER BY reader_id;
$$;

CREATE OR REPLACE FUNCTION public.get_employees()
RETURNS SETOF employees
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT * FROM employees ORDER BY employee_id;
$$;

CREATE OR REPLACE FUNCTION public.active_loans()
RETURNS TABLE (loan_id int,title text,reader text,employee text,loan_date date,due_date date)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT l.loan_id,b.title,r.full_name AS reader,e.full_name AS employee,l.loan_date,l.due_date FROM loans l JOIN books b USING(book_id) JOIN readers r USING(reader_id) JOIN employees e USING(employee_id) WHERE l.return_date IS NULL ORDER BY l.loan_id;
$$;

CREATE OR REPLACE FUNCTION public.get_authors()
RETURNS SETOF authors
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT * FROM authors ORDER BY author_id;
$$;

CREATE OR REPLACE FUNCTION public.get_genres()
RETURNS SETOF genres
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    SELECT * FROM genres ORDER BY genre_id;
$$;

CREATE OR REPLACE FUNCTION public.add_book(text, int, int, int)
RETURNS SETOF books
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    INSERT INTO books(title,author_id,genre_id,total_copies) VALUES($1,$2,$3,$4) RETURNING *;
$$;

CREATE OR REPLACE FUNCTION public.edit_book(int, text, int, int, int)
RETURNS SETOF books
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    UPDATE books SET title=$2,author_id=$3,genre_id=$4,total_copies=$5 WHERE book_id=$1 AND $5 >= (SELECT COUNT(*) FROM loans WHERE book_id=$1 AND return_date IS NULL) RETURNING *;
$$;

CREATE OR REPLACE FUNCTION public.delete_book(int)
RETURNS TABLE (book_id int,title text)
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    DELETE FROM books WHERE book_id=$1 RETURNING book_id,title;
$$;

CREATE OR REPLACE FUNCTION public.edit_reader(int, text, text)
RETURNS SETOF readers
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    UPDATE readers SET full_name=$2,phone=$3 WHERE reader_id=$1 RETURNING *;
$$;

CREATE OR REPLACE FUNCTION public.delete_reader(int)
RETURNS SETOF readers
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    DELETE FROM readers WHERE reader_id=$1 RETURNING *;
$$;

CREATE OR REPLACE FUNCTION public.add_author(text)
RETURNS SETOF authors
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    INSERT INTO authors(full_name) VALUES($1) RETURNING *;
$$;

CREATE OR REPLACE FUNCTION public.add_genre(text)
RETURNS SETOF genres
LANGUAGE sql VOLATILE SECURITY INVOKER
SET search_path = pg_catalog, public, pg_temp
AS $$
    INSERT INTO genres(name) VALUES($1) RETURNING *;
$$;

COMMIT;
