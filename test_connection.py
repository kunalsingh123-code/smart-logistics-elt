
import os
from dotenv import load_dotenv
from sqlalchemy import create_engine, text, URL

# Load database credentials
load_dotenv()

# Build database connection
connection_url = URL.create(
    drivername="postgresql+psycopg2",
    username=os.getenv("DB_USER"),
    password=os.getenv("DB_PASSWORD"),
    host=os.getenv("DB_HOST"),
    port=int(os.getenv("DB_PORT")),
    database=os.getenv("DB_NAME")
)

engine = create_engine(connection_url)

# Test connection
with engine.connect() as connection:
    result = connection.execute(
        text("SELECT current_database();")
    )
    print("Connected Database:", result.scalar())

print("Python PostgreSQL connection successful!")
