# HW5. Архитектура PostgreSQL, WAL, права доступа и восстановление

## 1. Docker и Durability

В `docker-compose.yml` используется PostgreSQL 15 и именованный том `pg15_data`. В томе сохраняется каталог PGDATA. При пересоздании контейнера данные остаются в томе. После аварийного завершения PostgreSQL восстанавливает подтверждённые транзакции по WAL. Удаление самого тома приведёт к потере данных.

Для запуска в PowerShell из папки HW5 необходимо задать переменную окружения `HW5_PASSWORD` и выполнить `docker compose -p hw5pg15 up -d`.

## 2. Права доступа

Скрипт `security.sql` создаёт роли bank_manager и agro_analyst, отзывает общие права PUBLIC и выдаёт необходимые права CONNECT и USAGE. Менеджер может читать всю таблицу bookings.tickets, аналитик — только ticket_no, book_ref и passenger_id.

Проверка выполнялась под ролью agro_analyst:

```sql
SET ROLE agro_analyst;
SELECT * FROM bookings.tickets LIMIT 1;
SELECT passenger_name FROM bookings.tickets LIMIT 1;
SELECT ticket_no, book_ref, passenger_id FROM bookings.tickets LIMIT 1;
RESET ROLE;
```

Первые два запроса завершились ошибкой доступа, третий выполнился успешно.

![Все поля](screenshots/01.png)

![Имя пассажира](screenshots/02.png)

![Разрешённые поля](screenshots/03.png)

При проверке использовались транзакция и точки сохранения для обработки ожидаемых ошибок. После проверки права были возвращены в исходное состояние через ROLLBACK. Ограничение доступа к персональным данным связано с требованиями статьи 19 закона № 152-ФЗ.

## 3. WAL

В базе demo выполнен эксперимент:

```sql
SET synchronous_commit = on;
SELECT pg_current_wal_lsn();
BEGIN;
UPDATE bookings.flights SET status = status
WHERE flight_id = (SELECT min(flight_id) FROM bookings.flights);
COMMIT;
SELECT pg_current_wal_lsn();
```

LSN до COMMIT: `0/24632D90`.
LSN после COMMIT: `0/2463DB38`.
Разница: 44456 байт. Обновлена одна строка. fsync и synchronous_commit включены.

Даже при присваивании прежнего значения UPDATE создаёт новую версию строки и записи WAL. LSN показывает позицию в журнале; разница может включать другую активность кластера. При COMMIT PostgreSQL дожидается сохранения WAL на носителе. Страницы таблицы могут ещё находиться в shared_buffers, но после сбоя изменения можно восстановить по WAL. Это обеспечивает Durability.

## 4. Резервное копирование

В контейнере pg16_check создан дамп:

```bash
pg_dump -U postgres -d demo -t bookings.aircrafts -f aircrafts_backup.sql
```

![Создание дампа](screenshots/04.png)

Представление удалено командой:

```sql
DROP VIEW bookings.aircrafts CASCADE;
SELECT * FROM bookings.aircrafts LIMIT 1;
```

![Ошибка после удаления](screenshots/05.png)

Затем в psql выполнены команды из дампа `aircrafts_backup.sql` и контрольный запрос:

```sql
SELECT * FROM bookings.aircrafts ORDER BY aircraft_code LIMIT 3;
```

![После восстановления](screenshots/06.png)

Восстановление прошло успешно. Эксперимент проводился в транзакции с точкой сохранения после DROP для обработки ожидаемой ошибки. Итоговый ROLLBACK сохранил исходное состояние базы и зависимые объекты.

Резервное копирование помогает восстановить функционирование значимых объектов КИИ согласно статье 10 закона № 187-ФЗ. Дамп одного представления не заменяет полную резервную копию базы, так как представление зависит от других объектов.
