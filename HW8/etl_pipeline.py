import os
from pathlib import Path

import numpy as np
import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.exc import SQLAlchemyError


def main():
    rng = np.random.default_rng(42)
    flights = pd.DataFrame({
        'flight_id': np.arange(1, 10001),
        'airport_code': rng.choice(['DME', 'SVO', 'LED'], 10000),
        'distance': rng.integers(100, 5001, 10000)
    })
    engine = None
    try:
        engine = create_engine(os.environ['DATABASE_URL'])
        with engine.connect() as conn:
            conn.execute(text('''CREATE TABLE IF NOT EXISTS flights_synth (
                flight_id INT PRIMARY KEY,
                airport_code TEXT NOT NULL,
                distance INT NOT NULL
            )'''))
            conn.execute(text('DELETE FROM flights_synth'))
            conn.execute(text('''INSERT INTO flights_synth
                (flight_id, airport_code, distance)
                VALUES (:flight_id, :airport_code, :distance)'''),
                flights.to_dict(orient='records'))
            conn.commit()
            data = pd.read_sql(text('SELECT * FROM flights_synth'), conn)
    except (SQLAlchemyError, KeyError) as exc:
        print(f'Database error: {exc}')
        return 1
    finally:
        if engine is not None:
            engine.dispose()

    data['flight_type'] = np.select(
        [data['distance'] < 1000, data['distance'] <= 3000],
        ['short', 'medium'], default='long')
    filtered = data[(data['flight_type'] == 'long') & (data['airport_code'] == 'DME')]
    result = filtered.groupby('airport_code', as_index=False).agg(
        avg_distance=('distance', 'mean'), flight_count=('flight_id', 'count'))
    result.to_csv(Path(__file__).with_name('result.csv'), index=False)
    print(f'Loaded rows: {len(data)}')
    print(f'Filtered rows: {len(filtered)}')
    print(result.to_string(index=False))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
