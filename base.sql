-- 1-topshiriq


CREATE TABLE students (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    birth_date DATE
);

-- Kurslar
CREATE TABLE courses (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100)
);

-- Ro'yxat (enrollment)
CREATE TABLE enrollments (
    id SERIAL PRIMARY KEY,
    student_id INT,
    course_id INT,
    grade INT
);

-- Xabarlar
CREATE TABLE notifications (
    id SERIAL PRIMARY KEY,
    message TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
--1
CREATE OR REPLACE FUNCTION get_student_age(birth DATE)
RETURNS INT AS $$
BEGIN
    RETURN DATE_PART('year', AGE(birth));
END;
$$ LANGUAGE plpgsql;
--2
CREATE OR REPLACE PROCEDURE add_students_to_course(
    s_id INT,
    c_id INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO enrollments(student_id, course_id, grade)
    VALUES (s_id, c_id, 0);
END;
$$;
CALL add_students_to_course(1, 1);

--3
CREATE OR REPLACE FUNCTION check_grade()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.grade < OLD.grade THEN
        INSERT INTO notifications(message)
        VALUES ('Sizning baho pasaydi');
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER grade_trigger
AFTER UPDATE ON enrollments
FOR EACH ROW
EXECUTE FUNCTION check_grade();

--4
CREATE OR REPLACE FUNCTION avg_grade(s_id INT)
RETURNS NUMERIC AS $$
DECLARE
    result NUMERIC;
BEGIN
    SELECT AVG(grade)
    INTO result
    FROM enrollments
    WHERE student_id = s_id;

    RETURN result;
END;
$$ LANGUAGE plpgsql;
SELECT avg_grade(1);

--5
CREATE OR REPLACE FUNCTION prevent_duplicate()
RETURNS TRIGGER AS $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM enrollments
        WHERE student_id = NEW.student_id
        AND course_id = NEW.course_id
    ) THEN
        RAISE EXCEPTION 'Bu talaba allaqachon kursga yozilgan';
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER duplicate_trigger
BEFORE INSERT ON enrollments
FOR EACH ROW
EXECUTE FUNCTION prevent_duplicate();

--6
CREATE OR REPLACE FUNCTION best_student(c_id INT)
RETURNS TABLE(name VARCHAR, grade INT) AS $$
BEGIN
    RETURN QUERY
    SELECT s.name, e.grade
    FROM students s
    JOIN enrollments e ON s.id = e.student_id
    WHERE e.course_id = c_id
    ORDER BY e.grade DESC
    LIMIT 1;
END;
$$ LANGUAGE plpgsql;
SELECT * FROM best_student(1);

--7
CREATE OR REPLACE PROCEDURE count_students(
    c_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    total INT;
BEGIN
    SELECT COUNT(*) INTO total
    FROM enrollments
    WHERE course_id = c_id;

    RAISE NOTICE 'Talabalar soni: %', total;
END;
$$;
CALL count_students(1);

--8
CREATE OR REPLACE FUNCTION notify_insert()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO notifications(message)
    VALUES ('Siz muvaffaqiyatli ro‘yxatdan o‘tdingiz');

    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
CREATE TRIGGER insert_trigger
AFTER INSERT ON enrollments
FOR EACH ROW
EXECUTE FUNCTION notify_insert();


