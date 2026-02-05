# Todo AI Chatbot - API Reference

## Overview

This document provides detailed information about the Todo AI Chatbot API endpoints, request/response formats, and authentication mechanisms.

## Authentication

All API endpoints (except health check and authentication endpoints) require a valid JWT token in the Authorization header:

```
Authorization: Bearer <jwt_token>
```

### Sign Up

**Endpoint:** `POST /api/auth/signup`

Create a new user account.

#### Request Body
```json
{
  "email": "user@example.com",
  "name": "User Name",
  "password": "securepassword"
}
```

#### Response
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

#### Example Request
```bash
curl -X POST http://localhost:8000/api/auth/signup \
  -H "Content-Type: application/json" \
  -d '{
    "email": "newuser@example.com",
    "name": "New User",
    "password": "securepassword"
  }'
```

### Sign In

**Endpoint:** `POST /api/auth/signin`

Sign in to an existing account.

#### Request Body
```json
{
  "email": "user@example.com",
  "password": "securepassword"
}
```

#### Response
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

#### Example Request
```bash
curl -X POST http://localhost:8000/api/auth/signin \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "securepassword"
  }'
```

### Get Current User

**Endpoint:** `GET /api/auth/me`

Get information about the currently authenticated user.

#### Headers
```
Authorization: Bearer <jwt_token>
```

#### Response
```json
{
  "id": "uuid",
  "email": "user@example.com",
  "name": "User Name",
  "created_at": "2023-01-01T00:00:00Z"
}
```

#### Example Request
```bash
curl -X GET http://localhost:8000/api/auth/me \
  -H "Authorization: Bearer <jwt_token>"
```

## Task Management

### Create Task

**Endpoint:** `POST /api/tasks/`

Create a new task for the authenticated user.

#### Headers
```
Authorization: Bearer <jwt_token>
Content-Type: application/json
```

#### Request Body
```json
{
  "title": "Task title",
  "description": "Task description (optional)"
}
```

#### Response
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

#### Example Request
```bash
curl -X POST http://localhost:8000/api/tasks/ \
  -H "Authorization: Bearer <jwt_token>" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Buy groceries",
    "description": "Milk, eggs, bread"
  }'
```

### Get Tasks

**Endpoint:** `GET /api/tasks/`

Get all tasks for the authenticated user.

#### Headers
```
Authorization: Bearer <jwt_token>
```

#### Query Parameters
- `status` (optional): Filter by status ("all", "pending", "completed") - default: "all"
- `sort` (optional): Sort by ("created", "updated", "title") - default: "created"
- `skip` (optional): Number of records to skip - default: 0
- `limit` (optional): Maximum number of records to return - default: 100

#### Response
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

#### Example Request
```bash
curl -X GET "http://localhost:8000/api/tasks/?status=pending&limit=10" \
  -H "Authorization: Bearer <jwt_token>"
```

### Get Single Task

**Endpoint:** `GET /api/tasks/{task_id}`

Get a specific task by ID.

#### Path Parameters
- `task_id`: The ID of the task to retrieve

#### Headers
```
Authorization: Bearer <jwt_token>
```

#### Response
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

#### Example Request
```bash
curl -X GET http://localhost:8000/api/tasks/1 \
  -H "Authorization: Bearer <jwt_token>"
```

### Update Task

**Endpoint:** `PUT /api/tasks/{task_id}`

Update a specific task by ID.

#### Path Parameters
- `task_id`: The ID of the task to update

#### Headers
```
Authorization: Bearer <jwt_token>
Content-Type: application/json
```

#### Request Body
```json
{
  "title": "New task title (optional)",
  "description": "New task description (optional)",
  "completed": false
}
```

#### Response
```json
{
  "id": 1,
  "user_id": "uuid",
  "title": "New task title",
  "description": "New task description",
  "completed": false,
  "created_at": "2023-01-01T00:00:00Z",
  "updated_at": "2023-01-01T00:00:00Z"
}
```

#### Example Request
```bash
curl -X PUT http://localhost:8000/api/tasks/1 \
  -H "Authorization: Bearer <jwt_token>" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "Updated task title",
    "completed": true
  }'
```

### Delete Task

**Endpoint:** `DELETE /api/tasks/{task_id}`

Delete a specific task by ID.

#### Path Parameters
- `task_id`: The ID of the task to delete

#### Headers
```
Authorization: Bearer <jwt_token>
```

#### Response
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

#### Example Request
```bash
curl -X DELETE http://localhost:8000/api/tasks/1 \
  -H "Authorization: Bearer <jwt_token>"
```

### Complete Task

**Endpoint:** `PATCH /api/tasks/{task_id}/complete`

Mark a specific task as complete.

#### Path Parameters
- `task_id`: The ID of the task to mark as complete

#### Headers
```
Authorization: Bearer <jwt_token>
```

#### Response
```json
{
  "id": 1,
  "user_id": "uuid",
  "title": "Task title",
  "description": "Task description",
  "completed": true,
  "created_at": "2023-01-01T00:00:00Z",
  "updated_at": "2023-01-01T00:00:00Z"
}
```

#### Example Request
```bash
curl -X PATCH http://localhost:8000/api/tasks/1/complete \
  -H "Authorization: Bearer <jwt_token>"
```

## Chat Endpoint

### Send Message to AI Chatbot

**Endpoint:** `POST /api/{user_id}/chat`

Send a message to the AI chatbot and receive a response.

#### Path Parameters
- `user_id`: The UUID of the authenticated user

#### Headers
```
Content-Type: application/json
```

#### Request Body
```json
{
  "conversation_id": 1, // Optional, creates new if not provided
  "message": "Add a task to buy groceries"
}
```

#### Response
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

#### Example Request
```bash
curl -X POST http://localhost:8000/api/123e4567-e89b-12d3-a456-426614174000/chat \
  -H "Content-Type: application/json" \
  -d '{
    "message": "Add a task to buy groceries"
  }'
```

## Health Check

### Health Check Endpoint

**Endpoint:** `GET /api/health`

Check the health status of the API.

#### Response
```json
{
  "status": "ok"
}
```

#### Example Request
```bash
curl -X GET http://localhost:8000/api/health
```

## Error Responses

The API returns standard HTTP error codes with descriptive messages:

- `400 Bad Request`: Invalid request parameters or body
- `401 Unauthorized`: Missing or invalid authentication token
- `404 Not Found`: Requested resource does not exist
- `500 Internal Server Error`: Server-side error occurred

### Error Response Format
```json
{
  "detail": "Error message describing the issue"
}
```

## Rate Limiting

The API implements rate limiting to prevent abuse:
- Authentication endpoints: 10 requests per minute per IP
- Task management endpoints: 100 requests per minute per user
- Chat endpoint: 30 requests per minute per user