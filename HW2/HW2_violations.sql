-- Создаем сотрудника (чтобы сработала ошибка UNIQUE в блоке 3)
INSERT INTO Employee (id, first_name, last_name, email)
VALUES (1, 'Иван', 'Иванов', 'ivan@company.com')
ON CONFLICT (id) DO NOTHING;

-- Создаем проект (чтобы сработали ошибки внешнего ключа)
INSERT INTO Project (id, name, manager_id)
VALUES (1, 'Тестовый проект', 1)
ON CONFLICT (id) DO NOTHING;


-- 1. Нарушение CHECK (недопустимый статус задачи)
DO $$
BEGIN
    INSERT INTO Task (project_id, title, status)
    VALUES (1, 'Тестовая задача', 'invalid_status');
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'Ошибка [CHECK]: Статус задачи должен быть одним из: new, in_progress, review, done. Текст СУБД: %', SQLERRM;
END;
$$;

-- 2. Нарушение FOREIGN KEY (несуществующий проект)
DO $$
BEGIN
    INSERT INTO Task (project_id, title, status)
    VALUES (9999, 'Задача-призрак', 'new');
EXCEPTION
    WHEN foreign_key_violation THEN
        RAISE NOTICE 'Ошибка [FOREIGN KEY]: Нельзя создать задачу для несуществующего проекта (ID 9999). Текст СУБД: %', SQLERRM;
END;
$$;

-- 3. Нарушение UNIQUE (дубликат email сотрудника)
DO $$
DECLARE
    failed_constraint TEXT;
BEGIN
    -- Не используем SERIAL: при явной вставке id=1 последовательность не сдвигается.
    INSERT INTO Employee (id, first_name, last_name, email)
    SELECT MAX(id)+1, 'Дубликат', 'Иванов',
           (SELECT email FROM Employee WHERE id=1)
    FROM Employee;
EXCEPTION
    WHEN unique_violation THEN
        GET STACKED DIAGNOSTICS failed_constraint = CONSTRAINT_NAME;
        IF failed_constraint <> 'employee_email_key' THEN
            RAISE;
        END IF;
        RAISE NOTICE 'Ошибка [UNIQUE]: Сотрудник с таким email уже существует. Текст СУБД: %', SQLERRM;
END;
$$;

-- 4. Нарушение NOT NULL (задача без названия)
DO $$
BEGIN
    INSERT INTO Task (project_id, title, status)
    VALUES (1, NULL, 'new');
EXCEPTION
    WHEN not_null_violation THEN
        RAISE NOTICE 'Ошибка [NOT NULL]: Задача обязательно должна иметь название (title). Текст СУБД: %', SQLERRM;
END;
$$;

-- 5. Нарушение PRIMARY KEY (дубликат тега у задачи)
DO $$
BEGIN
    -- Сначала вставим тестовые данные, чтобы было что дублировать
    INSERT INTO Tag (id, name) VALUES (99, 'Тестовый тег') ON CONFLICT DO NOTHING;
    INSERT INTO Task (id, project_id, title, status) VALUES (99, 1, 'Тестовая задача 99', 'new') ON CONFLICT DO NOTHING;
    INSERT INTO TaskTag (task_id, tag_id) VALUES (99, 99) ON CONFLICT DO NOTHING;

    -- А теперь пытаемся вставить это же сочетание второй раз
    INSERT INTO TaskTag (task_id, tag_id) VALUES (99, 99);
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'Ошибка [PRIMARY KEY]: Нельзя привязать один и тот же тег к одной и той же задаче дважды. Текст СУБД: %', SQLERRM;
END;
$$;
