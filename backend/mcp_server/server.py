"""
MCP (Model Context Protocol) Server for the AI-Powered Todo Chatbot

This server exposes task operations as MCP tools that can be used by AI agents.
"""

import asyncio
import json
import logging
from typing import Dict, Any, List
from uuid import UUID
from sqlmodel import Session

from mcp.server import Server
from mcp.types import Tool, TextContent
from mcp.shared import jsonrpc

from .. import crud
from ..models import TaskCreate, TaskUpdate

# Initialize MCP server
mcp_server = Server("todo-chatbot-mcp-server")

# Store the database session globally for this example
# In a production environment, you'd want to handle sessions differently
def get_db_session():
    from ..database import get_session
    return get_session()

@mcp_server.list_tools()
async def list_tools() -> List[Tool]:
    """List all available tools for the AI agent."""
    return [
        Tool(
            name="add_task",
            description="Create a new task",
            input_schema={
                "type": "object",
                "properties": {
                    "user_id": {"type": "string", "description": "User ID"},
                    "title": {"type": "string", "description": "Task title"},
                    "description": {"type": "string", "description": "Task description (optional)"}
                },
                "required": ["user_id", "title"]
            }
        ),
        Tool(
            name="list_tasks",
            description="Retrieve tasks from the list",
            input_schema={
                "type": "object",
                "properties": {
                    "user_id": {"type": "string", "description": "User ID"},
                    "status": {"type": "string", "description": "Status filter: all, pending, completed (optional)"}
                },
                "required": ["user_id"]
            }
        ),
        Tool(
            name="complete_task",
            description="Mark a task as complete",
            input_schema={
                "type": "object",
                "properties": {
                    "user_id": {"type": "string", "description": "User ID"},
                    "task_id": {"type": "integer", "description": "Task ID to complete"}
                },
                "required": ["user_id", "task_id"]
            }
        ),
        Tool(
            name="delete_task",
            description="Remove a task from the list",
            input_schema={
                "type": "object",
                "properties": {
                    "user_id": {"type": "string", "description": "User ID"},
                    "task_id": {"type": "integer", "description": "Task ID to delete"}
                },
                "required": ["user_id", "task_id"]
            }
        ),
        Tool(
            name="update_task",
            description="Modify task title or description",
            input_schema={
                "type": "object",
                "properties": {
                    "user_id": {"type": "string", "description": "User ID"},
                    "task_id": {"type": "integer", "description": "Task ID to update"},
                    "title": {"type": "string", "description": "New task title (optional)"},
                    "description": {"type": "string", "description": "New task description (optional)"}
                },
                "required": ["user_id", "task_id"]
            }
        )
    ]


@mcp_server.call_tool()
async def call_tool(name: str, arguments: Dict[str, Any]) -> List[TextContent]:
    """Handle tool calls from the AI agent."""
    # Get a database session
    session_gen = get_db_session()
    db: Session = next(session_gen)
    
    try:
        user_id = UUID(arguments.get("user_id"))
        
        if name == "add_task":
            title = arguments.get("title")
            description = arguments.get("description", "")
            
            task_create = TaskCreate(title=title, description=description)
            task = crud.create_task(db, task_create, user_id)
            
            result = {
                "task_id": task.id,
                "status": "created",
                "title": task.title
            }
            
        elif name == "list_tasks":
            status = arguments.get("status", "all")
            tasks = crud.get_tasks(db, user_id=user_id, status=status)
            
            result = [
                {
                    "id": task.id,
                    "title": task.title,
                    "completed": task.completed,
                    "description": task.description
                }
                for task in tasks
            ]
            
        elif name == "complete_task":
            task_id = arguments.get("task_id")
            task = crud.get_task(db, task_id, user_id)
            
            if not task:
                raise ValueError(f"Task {task_id} not found")
            
            task_update = TaskUpdate(completed=True)
            updated_task = crud.update_task(db, task_id, task_update, user_id)
            
            result = {
                "task_id": updated_task.id,
                "status": "completed",
                "title": updated_task.title
            }
            
        elif name == "delete_task":
            task_id = arguments.get("task_id")
            task = crud.get_task(db, task_id, user_id)
            
            if not task:
                raise ValueError(f"Task {task_id} not found")
            
            deleted_task = crud.delete_task(db, task_id, user_id)
            
            result = {
                "task_id": deleted_task.id,
                "status": "deleted",
                "title": deleted_task.title
            }
            
        elif name == "update_task":
            task_id = arguments.get("task_id")
            title = arguments.get("title")
            description = arguments.get("description")
            
            # Prepare update data
            update_data = {}
            if title is not None:
                update_data["title"] = title
            if description is not None:
                update_data["description"] = description
                
            task_update = TaskUpdate(**update_data)
            updated_task = crud.update_task(db, task_id, task_update, user_id)
            
            if not updated_task:
                raise ValueError(f"Task {task_id} not found")
            
            result = {
                "task_id": updated_task.id,
                "status": "updated",
                "title": updated_task.title
            }
            
        else:
            raise ValueError(f"Unknown tool: {name}")
        
        return [TextContent(type="text", text=json.dumps(result))]
    
    except Exception as e:
        raise RuntimeError(f"Error executing tool: {str(e)}")
    
    finally:
        # Close the database session
        next(session_gen, None)


# Function to start the MCP server
async def start_mcp_server():
    """Start the MCP server."""
    from mcp.stdio import stdio_server
    
    async with stdio_server() as (read_stream, write_stream):
        await mcp_server.run(read_stream, write_stream)


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO)
    asyncio.run(start_mcp_server())