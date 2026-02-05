# Todo AI Chatbot - Architecture & Design

## System Architecture

### High-Level Architecture

The Todo AI Chatbot follows a microservices-like architecture with a stateless design for scalability:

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

### Component Breakdown

#### Frontend (OpenAI ChatKit)
- **Technology**: React-based UI
- **Responsibility**: User interface and interaction
- **Features**: Chat interface, task management views, authentication UI

#### FastAPI Backend
- **Technology**: Python FastAPI
- **Responsibility**: API endpoints, request handling, authentication
- **Features**: 
  - RESTful API endpoints
  - JWT-based authentication
  - Request/response validation
  - Error handling

#### OpenAI Agents SDK
- **Technology**: OpenAI Assistant API
- **Responsibility**: Natural language processing and intent recognition
- **Features**:
  - Thread-based conversation management
  - Function tool integration
  - Response generation

#### MCP Server
- **Technology**: Model Context Protocol server
- **Responsibility**: Exposing application functionality as tools for AI
- **Features**:
  - Standardized tool interfaces
  - Function tool execution
  - Error handling for tool calls

#### Database Layer
- **Technology**: SQLModel with PostgreSQL
- **Responsibility**: Data persistence and retrieval
- **Features**:
  - Task management
  - Conversation history
  - User authentication data

## Design Patterns

### Stateless Architecture Pattern

The system implements a stateless design where the server doesn't hold conversation state:

```python
# Conversation state is retrieved from database for each request
def chat_endpoint(user_id, chat_request, db):
    # 1. Fetch conversation history from database
    conversation = get_conversation(db, chat_request.conversation_id, user_id)
    messages = get_messages(db, conversation.id, user_id)
    
    # 2. Build message array for agent
    thread_messages = build_thread_from_db(messages)
    thread_messages.append({"role": "user", "content": chat_request.message})
    
    # 3. Process with AI agent
    response = agent.run_conversation(thread_messages)
    
    # 4. Store results in database
    store_message(db, user_id, conversation.id, "user", chat_request.message)
    store_message(db, user_id, conversation.id, "assistant", response)
    
    # 5. Return response (server holds no state)
    return {"response": response, "conversation_id": conversation.id}
```

### Tool Composition Pattern

MCP tools can be composed for complex operations:

```python
# Example of tool composition in agent
def process_complex_request():
    # First, list tasks to find specific one
    tasks = list_tasks(user_id="user123", status="pending")
    
    # Then, update the specific task
    if tasks:
        update_task(user_id="user123", task_id=tasks[0].id, title="Updated title")
        
    # Finally, confirm completion
    return "Updated the first pending task for you!"
```

### Fallback Pattern

The system implements a fallback mechanism when OpenAI API is unavailable:

```python
def chat_endpoint(user_id, chat_request, db):
    try:
        # Try OpenAI Agent first
        from backend.agent import TodoAgent
        agent = TodoAgent()
        result = agent.run_conversation(...)
    except Exception as e:
        # Fallback to SimpleAgent
        from backend.simple_agent import SimpleAgent
        agent = SimpleAgent()
        result = agent.run_conversation(...)
```

## Database Design

### Entity Relationship Diagram

```
    User
      │
      ├─────── Task
      │           │
      │           └── (1 to many)
      │
      ├─────── Conversation
      │           │
      │           └── (1 to many)
      │
      └─────── Message
                  │
                  └── (1 to many)
```

### Table Schemas

#### User Table
```sql
CREATE TABLE user (
    id UUID PRIMARY KEY,
    email VARCHAR UNIQUE NOT NULL,
    name VARCHAR,
    password_hash VARCHAR NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### Task Table
```sql
CREATE TABLE task (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES user(id),
    title VARCHAR NOT NULL,
    description TEXT,
    completed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### Conversation Table
```sql
CREATE TABLE conversation (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES user(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

#### Message Table
```sql
CREATE TABLE message (
    id SERIAL PRIMARY KEY,
    user_id UUID REFERENCES user(id),
    conversation_id INTEGER REFERENCES conversation(id),
    role VARCHAR CHECK (role IN ('user', 'assistant')),
    content TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
```

## API Design

### RESTful Endpoints

The API follows RESTful principles:

- `POST /api/auth/signup` - Create user account
- `POST /api/auth/signin` - Authenticate user
- `GET /api/auth/me` - Get current user
- `POST /api/tasks/` - Create task
- `GET /api/tasks/` - List tasks
- `GET /api/tasks/{id}` - Get specific task
- `PUT /api/tasks/{id}` - Update task
- `DELETE /api/tasks/{id}` - Delete task
- `PATCH /api/tasks/{id}/complete` - Complete task
- `POST /api/{user_id}/chat` - Chat with AI assistant

### Request/Response Validation

All endpoints use Pydantic models for validation:

```python
class TaskCreate(BaseModel):
    title: str
    description: Optional[str] = None

class ChatRequest(BaseModel):
    conversation_id: Optional[int] = None
    message: str
    model_config = ConfigDict(extra="forbid")
```

## Security Design

### Authentication

- JWT-based authentication
- Password hashing with bcrypt
- Secure token generation and validation
- Token expiration handling

### Authorization

- User-specific data access
- Role-based permissions (currently user-only)
- Input validation and sanitization

### Data Protection

- Encrypted password storage
- Secure API endpoints
- Input validation to prevent injection attacks

## Scalability Considerations

### Stateless Design Benefits

- **Horizontal Scaling**: Any server instance can handle any request
- **Resilience**: Server restarts don't lose conversation state
- **Load Balancing**: Requests can be distributed across multiple instances
- **Caching**: Responses can be cached effectively

### Potential Bottlenecks

- Database connection pooling
- OpenAI API rate limits
- MCP server performance
- Network latency for external API calls

## Error Handling Design

### Comprehensive Error Handling

```python
@app.exception_handler(RequestValidationError)
async def validation_exception_handler(request, exc):
    return JSONResponse(
        status_code=422,
        content={"detail": exc.errors()}
    )

@app.exception_handler(HTTPException)
async def http_exception_handler(request, exc):
    return JSONResponse(
        status_code=exc.status_code,
        content={"detail": exc.detail}
    )
```

### Graceful Degradation

- Fallback to SimpleAgent when OpenAI API fails
- Database connection retry logic
- User-friendly error messages
- Detailed logging for debugging

## Performance Considerations

### Database Optimization

- Proper indexing on frequently queried fields
- Connection pooling
- Efficient query patterns
- Pagination for large datasets

### API Optimization

- Request/response compression
- Caching for frequently accessed data
- Asynchronous processing where appropriate
- Rate limiting to prevent abuse

This architecture provides a robust, scalable foundation for the Todo AI Chatbot while maintaining the flexibility to add new features and handle increased load.