"""
Database Migration Script

This script handles database migrations for the AI-Powered Todo Chatbot.
It creates the necessary tables for Tasks, Conversations, and Messages.
"""

import os
from sqlmodel import SQLModel, create_engine, Session
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Get database URL from environment or use default
DATABASE_URL = os.getenv("DATABASE_URL", "sqlite:///tasks.db")

# Adjust connect_args based on the database type
connect_args = {}
if DATABASE_URL.startswith("sqlite"):
    connect_args = {"check_same_thread": False}

# For PostgreSQL, we don't need special connect_args, but we'll set pool settings
pool_kwargs = {}
if DATABASE_URL.startswith("postgresql"):
    pool_kwargs = {
        "pool_size": 20,
        "max_overflow": 0,
        "pool_pre_ping": True,
        "pool_recycle": 300,
    }

engine = create_engine(DATABASE_URL, echo=True, connect_args=connect_args, **pool_kwargs)

def run_migrations():
    """Run all database migrations."""
    print("Starting database migrations...")
    
    # Import all models to register them with SQLModel
    from models import Task, User, Conversation, Message
    
    # Create all tables
    SQLModel.metadata.create_all(engine)
    
    print("Database migrations completed successfully!")

def get_db_session():
    """Get a database session."""
    with Session(engine) as session:
        yield session

if __name__ == "__main__":
    run_migrations()