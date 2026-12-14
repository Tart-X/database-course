-- Очистка
DROP TABLE IF EXISTS TaskTag CASCADE;
DROP TABLE IF EXISTS Tag CASCADE;

-- Справочник тегов
CREATE TABLE Tag (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) UNIQUE NOT NULL
);

-- Связующая таблица для отношения M:N
CREATE TABLE TaskTag (
    task_id INTEGER NOT NULL,
    tag_id INTEGER NOT NULL,
    PRIMARY KEY (task_id, tag_id),
    CONSTRAINT fk_tasktag_task FOREIGN KEY (task_id)
        REFERENCES Task(id) ON DELETE CASCADE,
    CONSTRAINT fk_tasktag_tag FOREIGN KEY (tag_id)
        REFERENCES Tag(id) ON DELETE CASCADE
);

-- Индекс для поиска задач по конкретному тегу
CREATE INDEX idx_tasktag_tag ON TaskTag(tag_id);

