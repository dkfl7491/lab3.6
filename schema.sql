BEGIN;
CREATE TABLE authors (author_id SERIAL PRIMARY KEY, full_name TEXT NOT NULL);
CREATE TABLE genres (genre_id SERIAL PRIMARY KEY, name TEXT NOT NULL UNIQUE);
CREATE TABLE books (book_id SERIAL PRIMARY KEY, title TEXT NOT NULL, author_id INT NOT NULL REFERENCES authors, genre_id INT NOT NULL REFERENCES genres, total_copies INT NOT NULL CHECK(total_copies > 0));
CREATE TABLE readers (reader_id SERIAL PRIMARY KEY, full_name TEXT NOT NULL, phone TEXT NOT NULL UNIQUE);
CREATE TABLE employees (employee_id SERIAL PRIMARY KEY, full_name TEXT NOT NULL, position TEXT NOT NULL);
CREATE TABLE loans (loan_id SERIAL PRIMARY KEY, book_id INT NOT NULL REFERENCES books, reader_id INT NOT NULL REFERENCES readers, employee_id INT NOT NULL REFERENCES employees, loan_date DATE NOT NULL DEFAULT CURRENT_DATE, due_date DATE NOT NULL DEFAULT (CURRENT_DATE + 14), return_date DATE, CHECK(due_date >= loan_date), CHECK(return_date IS NULL OR return_date >= loan_date));
COMMIT;
