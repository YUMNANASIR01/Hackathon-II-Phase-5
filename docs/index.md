# Todo AI Chatbot Documentation

## Table of Contents
1. [Overview](#overview)
2. [Architecture](#architecture)
3. [Features](#features)
4. [Getting Started](#getting-started)
5. [API Reference](#api-reference)
6. [Natural Language Commands](#natural-language-commands)
7. [Database Schema](#database-schema)
8. [MCP Tools](#mcp-tools)
9. [Troubleshooting](#troubleshooting)

## Overview

The Todo AI Chatbot is an AI-powered application that allows users to manage their tasks through natural language commands. The system uses OpenAI's Assistant API and MCP (Model Context Protocol) tools to process user requests and perform task management operations.

### Key Technologies
- **Frontend**: OpenAI ChatKit
- **Backend**: Python FastAPI
- **AI Framework**: OpenAI Agents SDK
- **MCP Server**: Official MCP SDK
- **ORM**: SQLModel
- **Database**: Neon Serverless PostgreSQL
- **Authentication**: Better Auth

## Architecture

The system follows a stateless architecture with the following components:

```
┌─────────────────┐     ┌──────────────────────────────────────────────┐     ┌─────────────────┐       
│                 │     │              FastAPI Server                   │     │                 │      
│                 │     │  ┌────────────────────────────────────────┐  │     │                 │       
│  ChatKit UI     │────▶│  │         Chat Endpoint                  │  │     │    Neon DB      │       
│  (Frontend)     │     │  │  POST /api/chat                        │  │     │  (PostgreSQL)   │       
│                 │     │  └───────────────┬────────────────────────┘  │     │                 │       
│                 │     │                  │                           │     │  - tasks        │       
│                 │     │                  ▼                           │     │  - conversations│       
│                 │     │  ┌────────────────────────────────────────┐  │     │  - messages     │       
│                 │     │  │      OpenAI Agents SDK                 │  │     │                 │       
│                 │◀────│  │      (Agent + Runner)                  │  │     │                 │       
│                 │     │  └───────────────┬────────────────────────┘  │     │                 │       
│                 │     │                  │                           │     │                 │       
│                 │     │                  ▼                           │     │                 │       
│                 │     │  ┌────────────────────────────────────────┐  │────▶│                 │       
│                 │     │  │         MCP Server                 │  │     │                 │
│                 │     │  │  (MCP Tools for Task Operations)       │  │◀────│                 │       
│                 │     │  └────────────────────────────────────────┘  │     │                 │       
└─────────────────┘     └──────────────────────────────────────────────┘     └─────────────────┘       
```

## Features

### Natural Language Processing
- Understands commands like "Add a task to buy groceries"
- Processes requests like "Show me all my tasks"
- Handles completion requests like "Mark task 3 as complete"

### Task Management
- Create, read, update, delete tasks
- Mark tasks as complete/incomplete
- Filter tasks by status (all, pending, completed)

### Conversation Management
- Maintains conversation context
- Persists conversation history in database
- Stateless server design for scalability

### MCP Integration
- Standardized tools for AI interaction
- Tool composition for complex operations
- Error handling and validation

## Getting Started

### Prerequisites
- Python 3.13+
- Node.js 18+
- OpenAI API key (optional, fallback available)

### Installation

1. Clone the repository:
```bash
git clone <your-repo-url>
cd Hackathon-II-Phase-I
```

2. Install backend dependencies:
```bash
cd backend
pip install -r requirements.txt
# Or if using Poetry:
poetry install
```

3. Install frontend dependencies:
```bash
cd frontend
npm install
```

4. Set up environment variables:
```bash
# Copy .env.example to .env and update values
cp .env.example .env
# Add your OpenAI API key if available
```

### Running the Application

1. Start the backend:
```bash
cd backend
uvicorn main:app --reload --port 8000
```

2. Start the frontend:
```bash
cd frontend
npm run dev
```

3. Access the application:
- Frontend: http://localhost:3002
- API: http://localhost:8000

## API Reference

### Authentication Endpoints

#### POST /api/auth/signup
Create a new user account.

**Request Body:**
```json
{
  "email": "user@example.com",
  "name": "User Name",
  "password": "securepassword"
}
```

**Response:**
```json
{
  "access_token": "jwt_token",
  "token_type": "bearer",
  "user": {
    "id": "uuid",
    "email": "user@example.com",
    "name": "User Name",
    "created_at": "2023-01-01T00:00:00Z"
  }
}
```

#### POST /api/auth/signin
Sign in to an existing account.

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "securepassword"
}
```

**Response:**
```json
{
  "access_token": "jwt_token",
  "token_type": "bearer",
  "user": {
    "id": "uuid",
    "email": "user@example.com",
    "name": "User Name",
    "created_at": "2023-01-01T00:00:00Z"
  }
}
```

### Task Endpoints

#### POST /api/tasks/
Create a new task.

**Headers:**
```
Authorization: Bearer <token>
```

**Request Body:**
```json
{
  "title": "Task title",
  "description": "Task description (optional)"
}
```

**Response:**
```json
{
  "id": 1,
  "user_id": "uuid",
  "title": "Task title",
  "description": "Task description",
  "completed": false,
  "created_at": "2023-01-01T00:00:00Z",
  "updated_at": "2023-01-01T00:00:00Z"
}
```

#### GET /api/tasks/
Get all tasks for the user.

**Query Parameters:**
- `status`: Filter by status ("all", "pending", "completed") - default: "all"
- `sort`: Sort by ("created", "updated", "title") - default: "created"
- `skip`: Number of records to skip - default: 0
- `limit`: Maximum number of records to return - default: 100

**Response:**
```json
{
  "items": [
    {
      "id": 1,
      "user_id": "uuid",
      "title": "Task title",
      "description": "Task description",
      "completed": false,
      "created_at": "2023-01-01T00:00:00Z",
      "updated_at": "2023-01-01T00:00:00Z"
    }
  ],
  "total": 1,
  "limit": 100,
  "offset": 0
}
```

### Chat Endpoint

#### POST /api/{user_id}/chat
Send a message to the AI chatbot.

**Request Body:**
```json
{
  "conversation_id": 1, // Optional, creates new if not provided
  "message": "Add a task to buy groceries"
}
```

**Response:**
```json
{
  "conversation_id": 1,
  "response": "I've added the task 'Buy groceries' for you!",
  "tool_calls": [
    {
      "type": "add_task",
      "task_id": 5,
      "title": "Buy groceries"
    }
  ]
}
```

## Natural Language Commands

The AI chatbot understands the following commands:

### Task Creation
- "Add a task to buy groceries"
- "Create a task to call mom"
- "I need to remember to pay bills"
- "Add task: finish report"

### Task Listing
- "Show me all my tasks"
- "What tasks do I have?"
- "List all tasks"
- "What's pending?"
- "Show pending tasks"
- "What have I completed?"
- "Show completed tasks"

### Task Completion
- "Mark task 3 as complete"
- "Complete task 2"
- "Finish task 1"
- "Mark as done"
- "Complete the first task"

### Task Deletion
- "Delete task 2"
- "Remove the meeting task"
- "Cancel task 1"
- "Delete the first task"

### Task Updates
- "Change task 1 to 'Call mom tonight'"
- "Update task 3 to 'Buy groceries and fruits'"
- "Edit task 2 description to 'Important meeting with team'"
- "Rename task 1"

## Database Schema

### Task Table
| Column | Type | Description |
|--------|------|-------------|
| id | Integer | Primary key, auto-increment |
| user_id | UUID | Foreign key to user |
| title | String | Task title |
| description | String (nullable) | Task description |
| completed | Boolean | Completion status |
| created_at | DateTime | Creation timestamp |
| updated_at | DateTime | Last update timestamp |

### Conversation Table
| Column | Type | Description |
|--------|------|-------------|
| id | Integer | Primary key, auto-increment |
| user_id | UUID | Foreign key to user |
| created_at | DateTime | Creation timestamp |
| updated_at | DateTime | Last update timestamp |

### Message Table
| Column | Type | Description |
|--------|------|-------------|
| id | Integer | Primary key, auto-increment |
| user_id | UUID | Foreign key to user |
| conversation_id | Integer | Foreign key to conversation |
| role | String | "user" or "assistant" |
| content | String | Message content |
| created_at | DateTime | Creation timestamp |

## MCP Tools

The system exposes the following MCP tools for AI agents:

### add_task
Create a new task.

**Parameters:**
- `user_id` (string, required): User identifier
- `title` (string, required): Task title
- `description` (string, optional): Task description

**Returns:**
```json
{
  "task_id": 5,
  "status": "created",
  "title": "Buy groceries"
}
```

### list_tasks
Retrieve tasks from the list.

**Parameters:**
- `user_id` (string, required): User identifier
- `status` (string, optional): Status filter ("all", "pending", "completed")

**Returns:**
```json
[
  {
    "id": 1,
    "title": "Buy groceries",
    "completed": false,
    "description": "Milk, eggs, bread"
  }
]
```

### complete_task
Mark a task as complete.

**Parameters:**
- `user_id` (string, required): User identifier
- `task_id` (integer, required): ID of the task to complete

**Returns:**
```json
{
  "task_id": 3,
  "status": "completed",
  "title": "Call mom"
}
```

### delete_task
Remove a task from the list.

**Parameters:**
- `user_id` (string, required): User identifier
- `task_id` (integer, required): ID of the task to delete

**Returns:**
```json
{
  "task_id": 2,
  "status": "deleted",
  "title": "Old task"
}
```

### update_task
Modify task title or description.

**Parameters:**
- `user_id` (string, required): User identifier
- `task_id` (integer, required): ID of the task to update
- `title` (string, optional): New task title
- `description` (string, optional): New task description

**Returns:**
```json
{
  "task_id": 1,
  "status": "updated",
  "title": "Buy groceries and fruits"
}
```

## Troubleshooting

### Common Issues

#### OpenAI API Key Not Set
- **Problem**: OpenAI agent fails to initialize
- **Solution**: Set the `OPENAI_API_KEY` environment variable
- **Fallback**: The system will automatically use the SimpleAgent when OpenAI API is unavailable

#### Database Connection Issues
- **Problem**: Cannot connect to database
- **Solution**: Check database URL in environment variables
- **Check**: Ensure database service is running

#### CORS Errors
- **Problem**: Frontend cannot connect to backend
- **Solution**: Check CORS configuration in backend/main.py
- **Check**: Ensure frontend URL is in the allowed origins list

#### Authentication Issues
- **Problem**: Unauthorized access errors
- **Solution**: Verify JWT token is properly set in request headers
- **Check**: Token expiration and validity

### Performance Considerations

- The system is designed to be stateless for scalability
- Conversation history is loaded from database for each request
- For high-traffic applications, consider caching mechanisms
- MCP tools are executed synchronously, which may affect response time

### Error Handling

The system implements comprehensive error handling:
- Database operation errors are caught and logged
- Invalid user inputs are validated before processing
- MCP tool execution errors are handled gracefully
- Fallback mechanisms are in place for critical failures