DROP TABLE IF EXISTS Comment CASCADE;
DROP TABLE IF EXISTS Assignment CASCADE;
DROP TABLE IF EXISTS Task CASCADE;
DROP TABLE IF EXISTS Project CASCADE;
DROP TABLE IF EXISTS Employee CASCADE;

CREATE TABLE Employee (
    id SERIAL PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL
);

CREATE TABLE Project (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    manager_id INTEGER NOT NULL,
    description TEXT,
    CONSTRAINT fk_project_manager FOREIGN KEY (manager_id)
        REFERENCES Employee(id) ON DELETE RESTRICT
);
CREATE INDEX idx_project_manager ON Project(manager_id);

CREATE TABLE Task (
    id SERIAL PRIMARY KEY,
    project_id INTEGER NOT NULL,
    title VARCHAR(50) NOT NULL,
    status VARCHAR(50) NOT NULL DEFAULT 'new'
        CHECK (status in ('new', 'in_progress', 'review', 'done')),
    CONSTRAINT fk_task_project FOREIGN KEY (project_id)
        REFERENCES Project(id) ON DELETE CASCADE
);
CREATE INDEX idx_task_project ON Task(project_id);

CREATE TABLE Assignment (
    id SERIAL PRIMARY KEY,
    task_id INTEGER NOT NULL,
    employee_id INTEGER NOT NULL,
    assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_assignment_task FOREIGN KEY (task_id)
        REFERENCES Task(id) ON DELETE CASCADE,
    CONSTRAINT fk_assignment_employee FOREIGN KEY (employee_id)
        REFERENCES Employee(id) ON DELETE CASCADE,
    CONSTRAINT uq_task_employee UNIQUE (task_id, employee_id)
);
CREATE INDEX idx_assignment_task ON Assignment(task_id);
CREATE INDEX idx_assignment_employee ON Assignment (employee_id);

CREATE TABLE Comment (
    id SERIAL PRIMARY KEY,
    task_id INTEGER NOT NULL,
    employee_id INTEGER NOT NULL,
    text TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_comment_task FOREIGN KEY (task_id)
        REFERENCES Task(id) ON DELETE CASCADE,
    CONSTRAINT fk_comment_employee FOREIGN KEY (employee_id)
        REFERENCES Employee(id) ON DELETE CASCADE
);
CREATE INDEX idx_comment_task ON Comment(task_id);
CREATE INDEX idx_comment_employee ON Comment(employee_id);