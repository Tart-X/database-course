# Документация к ДЗ №2: Демонстрация нарушений ограничений целостности

## Обоснование реализации M:N и поведение DROP CASCADE
**Способ реализации:** Связь «многие-ко-многим» (M:N) между задачами (`Task`) и тегами (`Tag`) реализована через классическую связующую таблицу `TaskTag` с составным первичным ключом `(task_id, tag_id)`.
**Почему выбран этот способ:**
- Это соответствует реляционной модели.
- Составной `PRIMARY KEY` гарантирует, что один и тот же тег не будет привязан к одной задаче дважды.
- В отличие от хранения массива тегов в виде `JSONB` или `VARCHAR[]` внутри таблицы `Task`, связующая таблица обеспечивает строгую ссылочную целостность (нельзя добавить задаче несуществующий тег) и позволяет эффективно искать задачи по конкретному тегу с помощью обычного B-Tree индекса.

**Поведение при DROP ... CASCADE:**
- `DROP TABLE Task CASCADE;` — удалит таблицу задач и внешние ключи, ссылающиеся на неё из `Assignment`, `Comment` и `TaskTag`. Сами эти таблицы и их строки останутся.
- `DROP TABLE Tag CASCADE;` — удалит таблицу тегов и внешний ключ `fk_tasktag_tag`. Таблицы `Task` и `TaskTag` и их строки останутся.
- `DROP TABLE TaskTag CASCADE;` — удалит только связующую таблицу. Таблицы `Task` и `Tag` не пострадают, так как они являются «родительскими» по отношению к `TaskTag`.


При `DELETE` родительской строки внешний ключ с `ON DELETE CASCADE` удаляет связанные строки. Это отличается от `DROP TABLE ... CASCADE`, который удаляет зависимые объекты, в данном случае ограничения.

В ходе выполнения работы были написаны 5 блоков на PL/pgSQL, демонстрирующих перехват ошибок ограничений целостности.

## Таблица нарушений

| № | Ограничение | Выполняемый запрос (SQL) | Сообщение СУБД (SQLERRM) | Сообщение для пользователя | Как исправить |
|---|---|---|---|---|---|
| 1 | **CHECK** | `INSERT INTO Task (project_id, title, status) VALUES (1, 'Тестовая задача', 'invalid_status');` | `new row for relation "task" violates check constraint "task_status_check"` | Статус задачи должен быть одним из: new, in_progress, review, done. | Указать допустимое значение статуса при вставке. |
| 2 | **FOREIGN KEY** | `INSERT INTO Task (project_id, title, status) VALUES (9999, 'Задача-призрак', 'new');` | `insert or update on table "task" violates foreign key constraint "fk_task_project"` | Нельзя создать задачу для несуществующего проекта. | Сначала создать проект с `id=9999` или указать существующий `project_id`. |
| 3 | **UNIQUE** | `INSERT INTO Employee (id, first_name, last_name, email) SELECT MAX(id)+1, 'Дубликат', 'Иванов', (SELECT email FROM Employee WHERE id=1) FROM Employee;` | `duplicate key value violates unique constraint "employee_email_key"` | Сотрудник с таким email уже существует в системе. | Указать уникальный email для нового сотрудника. |
| 4 | **NOT NULL** | `INSERT INTO Task (project_id, title, status) VALUES (1, NULL, 'new');` | `null value in column "title" of relation "task" violates not-null constraint` | Задача обязательно должна иметь название (title). | Указать непустое название задачи. |
| 5 | **PRIMARY KEY** | `INSERT INTO TaskTag (task_id, tag_id) VALUES (99, 99);` *(повторная вставка)* | `duplicate key value violates unique constraint "tasktag_pkey"` | Нельзя привязать один и тот же тег к одной и той же задаче дважды. | Проверить, не добавлен ли уже этот тег к задаче. |

## Выводы
Все продемонстрированные ограничения успешно защищают базу данных от некорректных данных. Использование блоков `DO $$ ... EXCEPTION ... END $$;` позволяет перехватывать ожидаемые ошибки ограничений на уровне СУБД, выводя понятные уведомления (`RAISE NOTICE`).
