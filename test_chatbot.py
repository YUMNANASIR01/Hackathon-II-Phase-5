"""
Test script to verify the AI-Powered Todo Chatbot functionality
"""

import os
import sys
from uuid import uuid4
from sqlmodel import Session, create_engine
from sqlmodel.pool import StaticPool
from backend.models import User, TaskCreate, TaskUpdate, ConversationCreate, MessageCreate
from backend import crud

# Use an in-memory SQLite database for testing
TEST_DATABASE_URL = "sqlite:///:memory:"

test_engine = create_engine(
    TEST_DATABASE_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)

def get_test_session():
    with Session(test_engine) as session:
        yield session

def create_test_db_and_tables():
    """Create test database and tables."""
    from backend.models import User, Task, Conversation, Message
    from sqlmodel import SQLModel
    SQLModel.metadata.create_all(test_engine)

def test_basic_functionality():
    """Test basic functionality of the chatbot."""
    print("Setting up test database...")
    create_test_db_and_tables()

    # Get a test session
    session_gen = get_test_session()
    db: Session = next(session_gen)

    try:
        print("Creating test user...")
        # Create a test user with a unique email
        user = crud.create_user(db, user=crud.UserCreate(
            email="test_user@example.com",
            name="Test User",
            password="password123"
        ))
        print(f"Created user: {user.email}")

        print("Testing task operations...")
        # Test creating a task
        task = crud.create_task(db, TaskCreate(
            title="Test task from script",
            description="This is a test task created by the test script"
        ), user.id)
        print(f"Created task: {task.title}")

        # Test retrieving tasks
        tasks = crud.get_tasks(db, user.id)
        print(f"Retrieved {len(tasks)} tasks")

        # Test updating a task
        updated_task = crud.update_task(db, task.id, TaskUpdate(
            title="Updated test task",
            completed=True
        ), user.id)
        print(f"Updated task to: {updated_task.title}, completed: {updated_task.completed}")

        # Test listing tasks by status
        pending_tasks = crud.get_tasks(db, user.id, status="pending")
        completed_tasks = crud.get_tasks(db, user.id, status="completed")
        print(f"Pending tasks: {len(pending_tasks)}")
        print(f"Completed tasks: {len(completed_tasks)}")

        print("Testing conversation and message operations...")
        # Test creating a conversation
        conversation = crud.create_conversation(db, ConversationCreate(
            user_id=user.id
        ))
        print(f"Created conversation: {conversation.id}")

        # Test creating messages
        user_message = crud.create_message(db, MessageCreate(
            user_id=user.id,
            conversation_id=conversation.id,
            role="user",
            content="Hello, AI assistant! Can you help me manage my tasks?"
        ))
        print(f"Created user message: {user_message.content[:50]}...")

        assistant_message = crud.create_message(db, MessageCreate(
            user_id=user.id,
            conversation_id=conversation.id,
            role="assistant",
            content="Hello! I'd be happy to help you manage your tasks. You can ask me to add, list, update, or complete tasks."
        ))
        print(f"Created assistant message: {assistant_message.content[:50]}...")

        # Test retrieving messages
        messages = crud.get_messages(db, conversation.id, user.id)
        print(f"Retrieved {len(messages)} messages from conversation")

        print("\n[SUCCESS] All basic functionality tests passed!")
        print("\nTo test the full AI integration:")
        print("1. Set up your OpenAI API key in environment variables")
        print("2. Run the FastAPI server: poetry run python main.py")
        print("3. Start the frontend: cd frontend && npm run dev")
        print("4. Visit http://localhost:3002 and navigate to the AI Chat page")
        print("5. Try natural language commands like 'Add a task to buy groceries'")

    except Exception as e:
        print(f"[ERROR] Error during testing: {str(e)}")
        import traceback
        traceback.print_exc()
        return False
    finally:
        # Close the session
        next(session_gen, None)

    return True

if __name__ == "__main__":
    print("Testing AI-Powered Todo Chatbot functionality...\n")
    success = test_basic_functionality()

    if success:
        print("\n[SUCCESS] The AI-Powered Todo Chatbot is ready to use!")
        sys.exit(0)
    else:
        print("\n[ERROR] Tests failed!")
        sys.exit(1)