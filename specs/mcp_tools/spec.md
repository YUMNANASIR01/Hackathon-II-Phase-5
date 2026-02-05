# MCP Tools Specification

## Overview
This specification defines the MCP (Model Context Protocol) tools for the Todo Chatbot application. These tools provide standardized interfaces for AI agents to interact with the application's task management functionality.

## Tool: add_task

### Purpose
Create a new task

### Parameters
- `user_id` (string, required): User identifier
- `title` (string, required): Task title
- `description` (string, optional): Task description

### Returns
- `task_id` (integer): ID of the created task
- `status` (string): Status of the operation ("created")
- `title` (string): Title of the created task

### Example Input
```json
{
  "user_id": "ziakhan", 
  "title": "Buy groceries", 
  "description": "Milk, eggs, bread"
}
```

### Example Output
```json
{
  "task_id": 5, 
  "status": "created", 
  "title": "Buy groceries"
}
```

## Tool: list_tasks

### Purpose
Retrieve tasks from the list

### Parameters
- `user_id` (string, required): User identifier
- `status` (string, optional): Status filter ("all", "pending", "completed")

### Returns
- Array of task objects with fields: id, title, completed, description

### Example Input
```json
{
  "user_id": "ziakhan",
  "status": "pending"
}
```

### Example Output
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

## Tool: complete_task

### Purpose
Mark a task as complete

### Parameters
- `user_id` (string, required): User identifier
- `task_id` (integer, required): ID of the task to complete

### Returns
- `task_id` (integer): ID of the completed task
- `status` (string): Status of the operation ("completed")
- `title` (string): Title of the completed task

### Example Input
```json
{
  "user_id": "ziakhan",
  "task_id": 3
}
```

### Example Output
```json
{
  "task_id": 3, 
  "status": "completed", 
  "title": "Call mom"
}
```

## Tool: delete_task

### Purpose
Remove a task from the list

### Parameters
- `user_id` (string, required): User identifier
- `task_id` (integer, required): ID of the task to delete

### Returns
- `task_id` (integer): ID of the deleted task
- `status` (string): Status of the operation ("deleted")
- `title` (string): Title of the deleted task

### Example Input
```json
{
  "user_id": "ziakhan",
  "task_id": 2
}
```

### Example Output
```json
{
  "task_id": 2, 
  "status": "deleted", 
  "title": "Old task"
}
```

## Tool: update_task

### Purpose
Modify task title or description

### Parameters
- `user_id` (string, required): User identifier
- `task_id` (integer, required): ID of the task to update
- `title` (string, optional): New task title
- `description` (string, optional): New task description

### Returns
- `task_id` (integer): ID of the updated task
- `status` (string): Status of the operation ("updated")
- `title` (string): Title of the updated task

### Example Input
```json
{
  "user_id": "ziakhan",
  "task_id": 1, 
  "title": "Buy groceries and fruits"
}
```

### Example Output
```json
{
  "task_id": 1, 
  "status": "updated", 
  "title": "Buy groceries and fruits"
}
```

## Error Handling
- All tools should gracefully handle errors
- Return appropriate error messages when tasks are not found
- Validate user permissions before performing operations
- Handle database connection issues appropriately