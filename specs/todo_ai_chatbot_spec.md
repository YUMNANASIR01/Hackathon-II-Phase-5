# Todo AI Chatbot - Phase III Specification

## Overview
This document specifies the AI-powered chatbot interface for managing todos through natural language using MCP (Model Context Protocol) server architecture and using Claude Code and Spec-Kit Plus.

## Development Approach
Use the Agentic Dev Stack workflow: Write spec → Generate plan → Break into tasks → Implement via Claude Code. No manual coding allowed. We will review the process, prompts, and iterations to judge each phase and project.

## Architecture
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

## Technology Stack
- Frontend: OpenAI ChatKit
- Backend: Python FastAPI
- AI Framework: OpenAI Agents SDK
- MCP Server: Official MCP SDK
- ORM: SQLModel
- Database: Neon Serverless PostgreSQL
- Authentication: Better Auth

## Database Models
- **Task**: user_id, id, title, description, completed, created_at, updated_at
- **Conversation**: user_id, id, created_at, updated_at
- **Message**: user_id, id, conversation_id, role (user/assistant), content, created_at

## Chat API Endpoint
- Method: POST
- Endpoint: /api/{user_id}/chat
- Description: Send message & get AI response

### Request
- conversation_id (integer, optional): Existing conversation ID (creates new if not provided)
- message (string, required): User's natural language message

### Response
- conversation_id (integer): The conversation ID
- response (string): AI assistant's response
- tool_calls (array): List of MCP tools invoked

## MCP Tools
The MCP server exposes the following tools for the AI agent:
- add_task: Create a new task
- list_tasks: Retrieve tasks from the list
- complete_task: Mark a task as complete
- delete_task: Remove a task from the list
- update_task: Modify task title or description

## Conversation Flow (Stateless Request Cycle)
1. Receive user message
2. Fetch conversation history from database
3. Build message array for agent (history + new message)
4. Store user message in database
5. Run agent with MCP tools
6. Agent invokes appropriate MCP tool(s)
7. Store assistant response in database
8. Return response to client
9. Server holds NO state (ready for next request)

## Key Architecture Benefits
- MCP Tools: Standardized interface for AI to interact with your app
- Single Endpoint: Simpler API — AI handles routing to tools
- Stateless Server: Scalable, resilient, horizontally scalable
- Tool Composition: Agent can chain multiple tools in one turn

## Key Stateless Architecture Benefits
- Scalability: Any server instance can handle any request
- Resilience: Server restarts don't lose conversation state
- Horizontal scaling: Load balancer can route to any backend
- Testability: Each request is independent and reproducible