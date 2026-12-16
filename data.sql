BEGIN;
INSERT INTO authors(full_name) VALUES ('Лев Толстой'),('Фёдор Достоевский'),('Александр Пушкин'),('Артур Конан Дойл');
INSERT INTO genres(name) VALUES ('Роман'),('Поэзия'),('Детектив'),('Фантастика');
INSERT INTO books(title,author_id,genre_id,total_copies) VALUES ('Война и мир',1,1,3),('Анна Каренина',1,1,2),('Преступление и наказание',2,1,4),('Евгений Онегин',3,2,2),('Собака Баскервилей',4,3,1);
INSERT INTO readers(full_name,phone) VALUES ('Иван Иванов','9001112233'),('Мария Петрова','9002223344'),('Анна Сидорова','9003334455');
INSERT INTO employees(full_name,position) VALUES ('Ольга Смирнова','Библиотекарь'),('Павел Орлов','Библиотекарь');
INSERT INTO loans(book_id,reader_id,employee_id,loan_date,due_date,return_date) VALUES (1,1,1,CURRENT_DATE-20,CURRENT_DATE-6,NULL),(5,2,2,CURRENT_DATE-2,CURRENT_DATE+12,NULL),(3,1,1,CURRENT_DATE-30,CURRENT_DATE-16,CURRENT_DATE-18);
COMMIT;
