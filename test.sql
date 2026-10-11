CREATE TABLE students (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50),
    age INT
);

INSERT INTO students(name, age) VALUES ('Ivan', 20), ('Maria', 19);

SELECT *
FROM students;