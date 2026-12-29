import os
import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import URL, create_engine, text

load_dotenv()

engine = create_engine(URL.create(
    "mysql+pymysql",
    username=os.environ["MYSQL_USER"],
    password=os.environ["MYSQL_PASSWORD"],
    host=os.environ["MYSQL_HOST"],
    port=int(os.environ["MYSQL_PORT"]),
    database=os.environ["MYSQL_DATABASE"],
    query={"charset": "utf8mb4"},
))

# Parent tables first, then child tables
TABLES = ["users", "locations", "listings", "property_details",
          "listing_features", "listing_stats", "photos"]

with engine.begin() as con:
    # Clear old rows, so the script can be run again
    for name in reversed(TABLES):
        con.execute(text(f"DELETE FROM {name}"))

    for name in TABLES:
        df = pd.read_csv(f"data/clean/{name}.csv", dtype=object)
        df = df.where(df.notna(), None)
        df.to_sql(name, con, if_exists="append", index=False,
                  chunksize=2000, method="multi")
        count = con.execute(text(f"SELECT COUNT(*) FROM {name}")).scalar()
        print(f"{name:<18}{count:>9}", "OK" if count == len(df) else "ERROR")