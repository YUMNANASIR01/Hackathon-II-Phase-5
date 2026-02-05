"""
Agent implementation for the AI-Powered Todo Chatbot

This agent uses OpenAI's Assistant API to process natural language requests
and performs actions using database operations.
"""

import os
import sys
import os
from typing import List, Dict, Any, Optional
from openai import OpenAI
from openai.types.beta.threads.run import Run
from sqlmodel import Session
from uuid import UUID
import json

# Add the parent directory to the path to resolve imports
sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from backend import crud
from backend.models import TaskCreate, TaskUpdate

class TodoAgent:
    def __init__(self, api_key: Optional[str] = None):
        # Use the provided API key or get from environment
        api_key = api_key or os.getenv("OPENAI_API_KEY")
        if not api_key:
            # Instead of raising an error, we'll log that OpenAI is not available
            # This allows the system to continue working with the SimpleAgent as primary
            print("⚠️ OpenAI API key not found. The OpenAI agent will not be available.")
            print("The system will rely on the SimpleAgent for chat functionality.")
            raise ValueError("OpenAI API key is required. Set OPENAI_API_KEY environment variable.")

        self.client = OpenAI(api_key=api_key)

        # Create an assistant for our todo application with function tools
        # These tools map to the same functionality as specified in the MCP requirements
        self.assistant = self.client.beta.assistants.create(
            name="Todo Assistant",
            description="An AI assistant that helps users manage their todo lists using natural language. When creating a task, do not include any date or time in the task title. Dates and times should be part of the description if provided by the user.",
            model="gpt-4.1-mini",  # Using gpt-4.1-mini as requested
            tools=[
                {
                    "type": "function",
                    "function": {
                        "name": "add_task",
                        "description": "Create a new task",
                        "parameters": {
                            "type": "object",
                            "properties": {
                                "user_id": {"type": "string", "description": "User ID"},
                                "title": {"type": "string", "description": "Task title"},
                                "description": {"type": "string", "description": "Task description (optional)"}
                            },
                            "required": ["user_id", "title"]
                        }
                    }
                },
                {
                    "type": "function",
                    "function": {
                        "name": "list_tasks",
                        "description": "Retrieve tasks from the list",
                        "parameters": {
                            "type": "object",
                            "properties": {
                                "user_id": {"type": "string", "description": "User ID"},
                                "status": {"type": "string", "description": "Status filter: all, pending, completed (optional)"}
                            },
                            "required": ["user_id"]
                        }
                    }
                },
                {
                    "type": "function",
                    "function": {
                        "name": "complete_task",
                        "description": "Mark a task as complete",
                        "parameters": {
                            "type": "object",
                            "properties": {
                                "user_id": {"type": "string", "description": "User ID"},
                                "task_id": {"type": "integer", "description": "Task ID to complete"}
                            },
                            "required": ["user_id", "task_id"]
                        }
                    }
                },
                {
                    "type": "function",
                    "function": {
                        "name": "delete_task",
                        "description": "Remove a task from the list",
                        "parameters": {
                            "type": "object",
                            "properties": {
                                "user_id": {"type": "string", "description": "User ID"},
                                "task_id": {"type": "integer", "description": "Task ID to delete"}
                            },
                            "required": ["user_id", "task_id"]
                        }
                    }
                },
                {
                    "type": "function",
                    "function": {
                        "name": "update_task",
                        "description": "Modify task title or description",
                        "parameters": {
                            "type": "object",
                            "properties": {
                                "user_id": {"type": "string", "description": "User ID"},
                                "task_id": {"type": "integer", "description": "Task ID to update"},
                                "title": {"type": "string", "description": "New task title (optional)"},
                                "description": {"type": "string", "description": "New task description (optional)"}
                            },
                            "required": ["user_id", "task_id"]
                        }
                    }
                }
            ]
        )

    def run_conversation(self,
                        user_id: UUID,
                        conversation_id: int,
                        user_message: str,
                        db: Session) -> Dict[str, Any]:
        """
        Run a conversation with the AI agent using the thread-based approach
        """
        # Get conversation history from database
        messages = crud.get_messages(db, conversation_id, user_id)

        # Create a thread for this conversation
        thread_messages = []
        for msg in messages:
            role = "user" if msg.role == "user" else "assistant"
            thread_messages.append({"role": role, "content": msg.content})

        # Add the new user message
        thread_messages.append({"role": "user", "content": user_message})

        # Create thread with the conversation history
        thread = self.client.beta.threads.create(messages=thread_messages)

        # Run the assistant
        run = self.client.beta.threads.runs.create(
            thread_id=thread.id,
            assistant_id=self.assistant.id
        )

        # Wait for the run to complete and process tool calls
        final_response = self._wait_for_run_and_process_tool_calls(run, thread.id, user_id, db)

        return final_response

    def _wait_for_run_and_process_tool_calls(self, run: Run, thread_id: str, user_id: UUID, db: Session) -> Dict[str, Any]:
        """
        Wait for the run to complete and process any tool calls
        """
        import time

        while run.status in ["queued", "in_progress", "requires_action"]:
            if run.status == "requires_action":
                # Process tool calls
                tool_calls = run.required_action.submit_tool_outputs.tool_calls
                tool_outputs = []

                for tool_call in tool_calls:
                    function_name = tool_call.function.name
                    function_args = json.loads(tool_call.function.arguments)

                    # Execute the appropriate function based on the tool call
                    # This is where we connect to our backend operations (simulating MCP tools)
                    result = self._execute_tool_call(function_name, function_args, user_id, db)

                    tool_outputs.append({
                        "tool_call_id": tool_call.id,
                        "output": json.dumps(result)
                    })

                # Submit tool outputs back to the thread
                run = self.client.beta.threads.runs.submit_tool_outputs(
                    thread_id=thread_id,
                    run_id=run.id,
                    tool_outputs=tool_outputs
                )
            else:
                # Wait a bit before checking again
                time.sleep(0.5)
                run = self.client.beta.threads.runs.retrieve(thread_id=thread_id, run_id=run.id)

        # Get the final messages from the thread
        messages = self.client.beta.threads.messages.list(thread_id=thread_id)

        # Extract the assistant's response
        assistant_response = ""
        for msg in reversed(messages.data):  # Get the latest message
            if msg.role == "assistant":
                # Handle different content types
                content_blocks = []
                for content_block in msg.content:
                    if content_block.type == "text":
                        content_blocks.append(content_block.text.value)
                    elif content_block.type == "image_file":
                        content_blocks.append("[Image]")
                assistant_response = " ".join(content_blocks)
                break

        # Return the response and tool calls for logging
        return {
            "response": assistant_response,
            "tool_calls": [tc.dict() for tc in tool_calls] if 'tool_calls' in locals() else []
        }

    def _execute_tool_call(self, function_name: str, function_args: Dict[str, Any], user_id: UUID, db: Session) -> Any:
        """
        Execute the appropriate tool call based on the function name
        This simulates calling MCP tools but actually calls our backend operations
        """
        if function_name == "add_task":
            title = function_args.get("title")
            description = function_args.get("description", "")

            task_create = TaskCreate(title=title, description=description)
            task = crud.create_task(db, task_create, user_id)

            return {
                "task_id": task.id,
                "status": "created",
                "title": task.title
            }

        elif function_name == "list_tasks":
            status = function_args.get("status", "all")
            tasks = crud.get_tasks(db, user_id=user_id, status=status)

            return [
                {
                    "id": task.id,
                    "title": task.title,
                    "completed": task.completed,
                    "description": task.description
                }
                for task in tasks
            ]

        elif function_name == "complete_task":
            task_id = function_args.get("task_id")
            task = crud.get_task(db, task_id, user_id)

            if not task:
                return {"error": f"Task {task_id} not found"}

            task_update = TaskUpdate(completed=True)
            updated_task = crud.update_task(db, task_id, task_update, user_id)

            return {
                "task_id": updated_task.id,
                "status": "completed",
                "title": updated_task.title
            }

        elif function_name == "delete_task":
            task_id = function_args.get("task_id")
            task = crud.get_task(db, task_id, user_id)

            if not task:
                return {"error": f"Task {task_id} not found"}

            deleted_task = crud.delete_task(db, task_id, user_id)

            return {
                "task_id": deleted_task.id,
                "status": "deleted",
                "title": deleted_task.title
            }

        elif function_name == "update_task":
            task_id = function_args.get("task_id")
            title = function_args.get("title")
            description = function_args.get("description")

            # Prepare update data
            update_data = {}
            if title is not None:
                update_data["title"] = title
            if description is not None:
                update_data["description"] = description

            task_update = TaskUpdate(**update_data)
            updated_task = crud.update_task(db, task_id, task_update, user_id)

            if not updated_task:
                return {"error": f"Task {task_id} not found"}

            return {
                "task_id": updated_task.id,
                "status": "updated",
                "title": updated_task.title
            }

        else:
            return {"error": f"Unknown function: {function_name}"}

    def cleanup(self):
        """
        Clean up resources - delete the assistant when done
        """
        try:
            self.client.beta.assistants.delete(self.assistant.id)
        except Exception:
            pass  # Ignore errors during cleanup