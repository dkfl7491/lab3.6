#include <pqxx/pqxx>
#include <iostream>
#include <string>
#include <stdexcept>
using namespace std;
string input(const string& prompt) {
    cout << prompt;
    string s;
    if (!getline(cin,s)) throw runtime_error("Конец ввода");
    return s;
}
int id(const string& prompt) {
    string s=input(prompt); size_t n=0; int x=stoi(s,&n);
    if(n!=s.size() || x<=0) throw runtime_error("Введите положительное целое число");
    return x;
}
void print(const pqxx::result& r) {
    if(r.empty()) { cout << "Нет записей.\n"; return; }
    for(auto row:r) {
        for(auto f:row) cout << f.name() << ": " << (f.is_null()?"—":f.c_str()) << " | ";
        cout << '\n';
    }
}
int main() {
    try {
        pqxx::connection db("dbname=library_db user=library_user host=localhost");
        while(cin) {
            cout << "\n========== БИБЛИОТЕКА ==========\n"
                 << "1. Показать все книги\n2. Найти книгу\n3. Доступные книги\n"
                 << "4. Добавить читателя\n5. Выдать книгу\n6. Вернуть книгу\n"
                 << "7. Просроченные книги\n8. Статистика по жанрам\n"
                 << "9. Популярные книги\n10. Читатели без активных выдач\n"
                 << "11. Все читатели\n12. Все сотрудники\n13. Активные выдачи\n"
                 << "14. Добавить книгу\n15. Редактировать книгу\n16. Удалить книгу\n"
                 << "17. Редактировать читателя\n18. Удалить читателя\n19. Все авторы\n"
                 << "20. Добавить автора\n21. Все жанры\n22. Добавить жанр\n0. Выход\n";
            string choice=input("Выберите действие: ");
            if(choice=="0") break;
            try {
                pqxx::work tx(db);
                pqxx::result r;
                if(choice=="1") {
                    r=tx.exec("SELECT * FROM public.get_books()");
                } else if(choice=="2") {
                    string title=input("Название или часть названия: ");
                    r=tx.exec_params("SELECT * FROM public.search_books($1::text)",title);
                } else if(choice=="3") {
                    r=tx.exec("SELECT * FROM public.available_books()");
                } else if(choice=="4") {
                    string name=input("ФИО: "), phone=input("Телефон: ");
                    if(name.empty() || phone.empty()) throw runtime_error("Поля не должны быть пустыми");
                    r=tx.exec_params("SELECT * FROM public.add_reader($1::text, $2::text)",name,phone);
                } else if(choice=="5") {
                    int book=id("ID книги: "), reader=id("ID читателя: "), employee=id("ID сотрудника: ");
                    // Блокировка книги предотвращает одновременную выдачу последнего экземпляра.
                    if(tx.exec_params("SELECT * FROM public.lock_book($1::int)",book).empty()) throw runtime_error("Книга не найдена");
                    r=tx.exec_params("SELECT * FROM public.issue_book($1::int, $2::int, $3::int)",book,reader,employee);
                    if(r.empty()) throw runtime_error("Нет свободных экземпляров");
                } else if(choice=="6") {
                    int loan=id("ID выдачи: ");
                    r=tx.exec_params("SELECT * FROM public.return_book($1::int)",loan);
                    if(r.empty()) throw runtime_error("Активная выдача не найдена");
                } else if(choice=="7") {
                    r=tx.exec("SELECT * FROM public.overdue_books()");
                } else if(choice=="8") {
                    r=tx.exec("SELECT * FROM public.genre_stats()");
                } else if(choice=="9") {
                    r=tx.exec("SELECT * FROM public.popular_books()");
                } else if(choice=="10") {
                    r=tx.exec("SELECT * FROM public.inactive_readers()");
                } else if(choice=="11") {
                    r=tx.exec("SELECT * FROM public.get_readers()");
                } else if(choice=="12") {
                    r=tx.exec("SELECT * FROM public.get_employees()");
                } else if(choice=="13") {
                    r=tx.exec("SELECT * FROM public.active_loans()");
                } else if(choice=="14" || choice=="15") {
                    int book=0;
                    if(choice=="15") book=id("ID книги: ");
                    string title=input("Название: ");
                    if(title.find_first_not_of(" \t")==string::npos) throw runtime_error("Пустое название");
                    print(tx.exec("SELECT * FROM public.get_authors()"));
                    int author=id("ID автора: ");
                    print(tx.exec("SELECT * FROM public.get_genres()"));
                    int genre=id("ID жанра: "), copies=id("Количество экземпляров: ");
                    if(choice=="14") {
                        r=tx.exec_params("SELECT * FROM public.add_book($1::text, $2::int, $3::int, $4::int)",title,author,genre,copies);
                    } else {
                        if(tx.exec_params("SELECT * FROM public.lock_book($1::int)",book).empty()) throw runtime_error("Книга не найдена");
                        r=tx.exec_params("SELECT * FROM public.edit_book($1::int, $2::text, $3::int, $4::int, $5::int)",book,title,author,genre,copies);
                        if(r.empty()) throw runtime_error("Количество меньше числа активных выдач");
                    }
                } else if(choice=="16") {
                    int book=id("ID книги: ");
                    if(input("Удалить книгу? (y/n): ")!="y") continue;
                    r=tx.exec_params("SELECT * FROM public.delete_book($1::int)",book);
                    if(r.empty()) throw runtime_error("Книга не найдена");
                } else if(choice=="17") {
                    int reader=id("ID читателя: ");
                    string name=input("Новое ФИО: "), phone=input("Новый телефон: ");
                    if(name.find_first_not_of(" \t")==string::npos || phone.find_first_not_of(" \t")==string::npos) throw runtime_error("Пустые поля");
                    r=tx.exec_params("SELECT * FROM public.edit_reader($1::int, $2::text, $3::text)",reader,name,phone);
                    if(r.empty()) throw runtime_error("Читатель не найден");
                } else if(choice=="18") {
                    int reader=id("ID читателя: ");
                    if(input("Удалить читателя? (y/n): ")!="y") continue;
                    r=tx.exec_params("SELECT * FROM public.delete_reader($1::int)",reader);
                    if(r.empty()) throw runtime_error("Читатель не найден");
                } else if(choice=="19") {
                    r=tx.exec("SELECT * FROM public.get_authors()");
                } else if(choice=="20") {
                    string name=input("ФИО автора: ");
                    if(name.find_first_not_of(" \t")==string::npos) throw runtime_error("Пустое имя");
                    r=tx.exec_params("SELECT * FROM public.add_author($1::text)",name);
                } else if(choice=="21") {
                    r=tx.exec("SELECT * FROM public.get_genres()");
                } else if(choice=="22") {
                    string name=input("Название жанра: ");
                    if(name.find_first_not_of(" \t")==string::npos) throw runtime_error("Пустое название");
                    r=tx.exec_params("SELECT * FROM public.add_genre($1::text)",name);
                } else { cout << "Неизвестная команда\n"; continue; }
                tx.commit(); print(r);
            } catch(const pqxx::sql_error& e) {
                if(e.sqlstate()=="23503") cerr << "Ошибка: связанная запись отсутствует или используется в других таблицах.\n";
                else cerr << "Ошибка SQL: " << e.what() << '\n';
            } catch(const exception& e) { cerr << "Ошибка: " << e.what() << '\n'; }
        }
    } catch(const exception& e) { cerr << "Ошибка: " << e.what() << '\n'; return 1; }
}
