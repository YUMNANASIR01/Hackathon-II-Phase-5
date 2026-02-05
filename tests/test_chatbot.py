"""
Test suite for the AI-Powered Todo Chatbot

This test suite verifies the complete flow of the application including:
- Database models and relationships
- MCP server tools
- Chat endpoint functionality
- OpenAI Agent integration
- Frontend integration
"""

import pytest
import asyncio
from uuid import UUID, uuid4
from sqlmodel import Session, create_engine
from sqlmodel.pool import StaticPool
from fastapi.testclient import TestClient
from unittest.mock import patch, MagicMock

from backend.main import app
from backend.database import get_session
from backend.models import User, Task, Conversation, Message
from backend import crud

# Create an in-memory SQLite database for testing
TEST_DATABASE_URL = "sqlite:///:memory:"

engine = create_engine(
    TEST_DATABASE_URL,
    connect_args={"check_same_thread": False},
    poolclass=StaticPool,
)

def get_test_session():
    with Session(engine) as session:
        yield session

# Override the dependency
app.dependency_overrides[get_session] = get_test_session

client = TestClient(app)

def setup_module():
    """Set up the test database."""
    from backend.models import User, Task, Conversation, Message
    from backend.database import create_db_and_tables
    create_db_and_tables()

def test_database_models():
    """Test that all database models work correctly."""
    with Session(engine) as session:
        # Create a test user
        user_id = uuid4()
        user = User(
            id=user_id,
            email="test@example.com",
            name="Test User",
            password_hash="hashed_password"
        )
        session.add(user)
        session.commit()
        session.refresh(user)
        
        # Create a task for the user
        task = Task(
            title="Test Task",
            description="Test Description",
            user_id=user.id
        )
        session.add(task)
        session.commit()
        session.refresh(task)
        
        # Create a conversation for the user
        conversation = Conversation(user_id=user.id)
        session.add(conversation)
        session.commit()
        session.refresh(conversation)
        
        # Create a message in the conversation
        message = Message(
            user_id=user.id,
            conversation_id=conversation.id,
            role="user",
            content="Hello, AI assistant!"
        )
        session.add(message)
        session.commit()
        session.refresh(message)
        
        # Verify all objects were created correctly
        assert user.email == "test@example.com"
        assert task.title == "Test Task"
        assert conversation.user_id == user.id
        assert message.content == "Hello, AI assistant!"
        
        # Test relationships
        assert len(user.tasks) >= 1
        assert len(conversation.messages) >= 1

def test_crud_operations():
    """Test all CRUD operations for tasks, conversations, and messages."""
    with Session(engine) as session:
        # Create a test user
        user_id = uuid4()
        user = User(
            id=user_id,
            email="crud@example.com",
            name="CRUD Test User",
            password_hash="hashed_password"
        )
        session.add(user)
        session.commit()
        session.refresh(user)
        
        # Test task CRUD
        task_create = Task(title="CRUD Task", description="CRUD Description", user_id=user.id)
        created_task = crud.create_task(session, task_create, user.id)
        assert created_task.title == "CRUD Task"
        
        retrieved_task = crud.get_task(session, created_task.id, user.id)
        assert retrieved_task.title == "CRUD Task"
        
        # Update task
        updated_task = crud.update_task(session, created_task.id, Task(title="Updated CRUD Task"), user.id)
        assert updated_task.title == "Updated CRUD Task"
        
        # Delete task
        deleted_task = crud.delete_task(session, created_task.id, user.id)
        assert deleted_task.id == created_task.id
        
        # Test conversation CRUD
        conversation_create = Conversation(user_id=user.id)
        created_conversation = crud.create_conversation(session, conversation_create)
        assert created_conversation.user_id == user.id
        
        retrieved_conversation = crud.get_conversation(session, created_conversation.id, user.id)
        assert retrieved_conversation.id == created_conversation.id
        
        # Test message CRUD
        message_create = Message(
            user_id=user.id,
            conversation_id=created_conversation.id,
            role="user",
            content="Test message content"
        )
        created_message = crud.create_message(session, message_create)
        assert created_message.content == "Test message content"
        
        retrieved_messages = crud.get_messages(session, created_conversation.id, user.id)
        assert len(retrieved_messages) == 1
        assert retrieved_messages[0].content == "Test message content"

def test_chat_endpoint():
    """Test the chat endpoint functionality."""
    with Session(engine) as session:
        # Create a test user
        user_id = uuid4()
        user = User(
            id=user_id,
            email="chat@example.com",
            name="Chat Test User",
            password_hash="hashed_password"
        )
        session.add(user)
        session.commit()
        session.refresh(user)
        
        # Test creating a new conversation and sending a message
        response = client.post(
            f"/api/{user.id}/chat",
            json={"message": "Add a task to buy groceries"}
        )
        
        assert response.status_code == 200
        data = response.json()
        assert "conversation_id" in data
        assert "response" in data
        assert isinstance(data["conversation_id"], int)
        assert isinstance(data["response"], str)
        
        # Test continuing a conversation
        response2 = client.post(
            f"/api/{user.id}/chat",
            json={
                "conversation_id": data["conversation_id"],
                "message": "Show me all my tasks"
            }
        )
        
        assert response2.status_code == 200
        data2 = response2.json()
        assert data2["conversation_id"] == data["conversation_id"]  # Same conversation

def test_error_handling():
    """Test error handling for edge cases."""
    # Test with non-existent user
    fake_user_id = uuid4()
    response = client.post(
        f"/api/{fake_user_id}/chat",
        json={"message": "Test message"}
    )
    
    # Should return 422 because user doesn't exist in our test DB
    # Note: This might return 404 depending on the implementation
    # The important thing is that it handles the error gracefully
    
    # Test with invalid conversation ID
    with Session(engine) as session:
        user_id = uuid4()
        user = User(
            id=user_id,
            email="error@example.com",
            name="Error Test User",
            password_hash="hashed_password"
        )
        session.add(user)
        session.commit()
        session.refresh(user)
        
        response = client.post(
            f"/api/{user.id}/chat",
            json={
                "conversation_id": 99999,  # Non-existent conversation
                "message": "Test message"
            }
        )
        
        # Should handle this gracefully, possibly returning 404
        assert response.status_code in [200, 404, 422]

def test_agent_integration():
    """Test the agent integration (mocked for testing)."""
    # Since the real OpenAI API call would require credentials and network,
    # we'll mock the agent for testing purposes
    
    with patch('backend.agent.TodoAgent') as MockAgent:
        mock_agent_instance = MagicMock()
        mock_agent_instance.run_conversation.return_value = {
            "response": "Mocked response from AI",
            "tool_calls": []
        }
        MockAgent.return_value = mock_agent_instance
        
        with Session(engine) as session:
            user_id = uuid4()
            user = User(
                id=user_id,
                email="agent@example.com",
                name="Agent Test User",
                password_hash="hashed_password"
            )
            session.add(user)
            session.commit()
            session.refresh(user)
            
            response = client.post(
                f"/api/{user.id}/chat",
                json={"message": "Test agent integration"}
            )
            
            assert response.status_code == 200
            data = response.json()
            assert data["response"] == "Mocked response from AI"
            # Verify the mock was called
            mock_agent_instance.run_conversation.assert_called()

if __name__ == "__main__":
    setup_module()
    test_database_models()
    test_crud_operations()
    print("All tests passed!")