import os
import time
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
from sqlalchemy import create_engine, text
from sqlalchemy.exc import OperationalError

engine = create_engine(os.environ['DATABASE_URL'])


def reset_ticket():
    with engine.begin() as conn:
        conn.execute(text('CREATE TABLE IF NOT EXISTS seminar_tickets (id INT PRIMARY KEY, status TEXT, version INT DEFAULT 0)'))
        conn.execute(text("INSERT INTO seminar_tickets VALUES (1, 'free', 0) ON CONFLICT (id) DO UPDATE SET status='free', version=0"))


def book_ticket_pessimistic(ticket_id, user_name):
    try:
        with engine.begin() as conn:
            conn.execute(text("SET LOCAL lock_timeout = '2s'"))
            row = conn.execute(text('SELECT status, version FROM seminar_tickets WHERE id=:id FOR UPDATE'), {'id': ticket_id}).one()
            if row.status != 'free':
                print(f'{user_name}: already booked')
                return
            time.sleep(0.1)
            conn.execute(text('UPDATE seminar_tickets SET status=:status, version=version+1 WHERE id=:id'), {'id': ticket_id, 'status': 'booked_by_'+user_name})
        print(f'{user_name}: booked successfully')
    except OperationalError as exc:
        sqlstate = getattr(exc.orig, 'sqlstate', None)
        if sqlstate == '55P03':
            print(f'{user_name}: lock timeout')
        elif sqlstate == '40P01':
            print(f'{user_name}: deadlock detected')
        else:
            print(f'{user_name}: database error ({sqlstate})')


def book_ticket_optimistic(ticket_id, user_name):
    for attempt in range(1, 4):
        try:
            with engine.begin() as conn:
                row = conn.execute(text('SELECT status, version FROM seminar_tickets WHERE id=:id'), {'id': ticket_id}).one()
                if row.status != 'free':
                    print(f'{user_name}: already booked')
                    return
                time.sleep(0.1)
                result = conn.execute(text('UPDATE seminar_tickets SET status=:status, version=version+1 WHERE id=:id AND version=:old_version'), {'id': ticket_id, 'status': 'booked_by_'+user_name, 'old_version': row.version})
                success = result.rowcount == 1
            if success:
                print(f'{user_name}: booked successfully')
                return
            print(f'{user_name}: version conflict, attempt {attempt}')
        except OperationalError as exc:
            print(f'{user_name}: database error ({exc.orig.sqlstate})')
            return
    print(f'{user_name}: retry limit reached')


def run_test(function):
    reset_ticket()
    barrier = Barrier(5)

    def worker(i):
        barrier.wait()
        function(1, f'user{i}')

    start = time.perf_counter()
    with ThreadPoolExecutor(max_workers=5) as pool:
        list(pool.map(worker, range(1, 6)))
    with engine.connect() as conn:
        print('Final ticket:', conn.execute(text('SELECT * FROM seminar_tickets WHERE id=1')).one())
    print(f'Elapsed: {time.perf_counter()-start:.3f} s')


if __name__ == '__main__':
    print('=== Pessimistic locking ===')
    run_test(book_ticket_pessimistic)
    print('=== Optimistic locking ===')
    run_test(book_ticket_optimistic)
    engine.dispose()
