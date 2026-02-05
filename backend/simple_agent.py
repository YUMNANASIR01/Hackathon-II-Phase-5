"""
Simple Chat Agent - Works without OpenAI API key
Properly handles tasks and responds based on actual todo data
WITH EMOJIS AND LINKS!
"""

import os
import re
from typing import Dict, Any, Optional, List
from sqlmodel import Session
from uuid import UUID

from backend import crud
from backend.models import TaskCreate, TaskUpdate, Task


class SimpleAgent:
    """A simple agent that responds to chat messages with task awareness and lots of emojis"""

    def __init__(self):
        """Initialize the simple agent"""
        pass

    def _log_response_time(self, start_time: float, response_type: str) -> None:
        """Log response generation time for debugging performance"""
        import time
        elapsed = time.time() - start_time
        print(f"⏱️ SimpleAgent response time [{response_type}]: {elapsed:.3f}s")

    def extract_task_title(self, message: str, keywords: List[str]) -> str:
        """Extract task title from user message"""
        for keyword in keywords:
            pattern = rf"{keyword}\s+(.+?)(?:\s+to\s+|\.|\!|$)"
            match = re.search(pattern, message, re.IGNORECASE)
            if match:
                return match.group(1).strip()

        # Try to extract everything after the keyword
        for keyword in keywords:
            if keyword.lower() in message.lower():
                text = message.lower().split(keyword.lower(), 1)[1].strip()
                # Remove common words at the beginning
                text = re.sub(r'^(to|a|an|the)\s+', '', text, flags=re.IGNORECASE)
                if text and len(text) > 2:
                    return text.replace("a task ", "").replace("task ", "").strip()

        return ""

    def extract_task_number(self, message: str) -> Optional[int]:
        """Extract task number from message like 'task 3' or 'number 1'"""
        # Look for patterns like "task 3", "number 5", "#2", etc.
        patterns = [
            r'task\s+(\d+)',
            r'number\s+(\d+)',
            r'#(\d+)',
            r'item\s+(\d+)',
            r'\b(\d+)\b(?=\s*$|\s+to\s+|\s+with\s+)'  # Last number in message
        ]

        for pattern in patterns:
            match = re.search(pattern, message, re.IGNORECASE)
            if match:
                return int(match.group(1))

        return None

    def extract_new_task_title(self, message: str) -> Optional[str]:
        """Extract new title for task update like 'update to new title'"""
        # Look for patterns like "update to hi" or "change to hello"
        patterns = [
            r'(?:update|change|edit|modify|rename)\s+to\s+(.+?)(?:\s*$|\s+[,.])',
            r'(?:update|change|edit)\s+(?:to|as)\s+(.+?)(?:\s*$)',
            # Handle patterns like "update a task 1 to hello ali"
            r'(?:update|change|edit|modify|rename)\s+a?\s*task\s+\d+\s+to\s+(.+?)(?:\s*$|\s+[,.])',
        ]

        for pattern in patterns:
            match = re.search(pattern, message, re.IGNORECASE)
            if match:
                new_title = match.group(1).strip().rstrip('.,')
                if new_title:
                    return new_title

        return None

    def run_conversation(
        self,
        user_id: UUID,
        conversation_id: int,
        user_message: str,
        db: Session,
    ) -> Dict[str, Any]:
        """
        Process a user message and return a response based on actual tasks

        Args:
            user_id: The ID of the user
            conversation_id: The ID of the conversation
            user_message: The message from the user
            db: Database session

        Returns:
            Dictionary with response and tool_calls
        """
        import time
        start_time = time.time()

        message_lower = user_message.lower().strip()

        # Get user's tasks for context - LIMITED to 20 recent tasks for FAST performance
        try:
            all_tasks = crud.get_tasks(db, user_id=user_id, status="all", sort="created", skip=0, limit=20)
            tasks = all_tasks if all_tasks else []
        except Exception as e:
            print(f"❌ Error fetching tasks: {str(e)}")
            tasks = []

        task_count = len(tasks) if tasks else 0
        completed_tasks = [t for t in tasks if t.completed] if tasks else []
        pending_tasks = [t for t in tasks if not t.completed] if tasks else []
        completed_count = len(completed_tasks)
        pending_count = len(pending_tasks)

        # ===== VIEW SPECIFIC TASK (MUST BE BEFORE GENERIC HANDLERS) =====
        if any(keyword in message_lower for keyword in ["view task", "show task", "task number", "which is task"]):
            task_num = self.extract_task_number(message_lower)
            if task_num is None:
                return {
                    "response": "📋 Which task would you like to view?\n\n🔗 Examples:\n• 'View task 1'\n• 'Show task 2'\n• 'Task number 3'\n• 'Which is task 1'",
                    "tool_calls": [],
                }

            if task_num < 1 or task_num > task_count:
                return {
                    "response": f"❌ Task #{task_num} not found!\n\n📊 You only have {task_count} tasks.\n\n💡 Try:\n• 'View task 1'\n• 'Show tasks' - See all tasks",
                    "tool_calls": [],
                }

            selected_task = tasks[task_num - 1]
            status = "✅ COMPLETED" if selected_task.completed else "⏳ PENDING"
            response = f"📝 Task #{task_num}\n\n"
            response += f"Title: {selected_task.title}\n"
            response += f"Status: {status}\n"
            if selected_task.description:
                response += f"Description: {selected_task.description}\n"
            # Format the created_at datetime in a more readable format
            from datetime import datetime
            created_at_str = selected_task.created_at.strftime("%Y-%m-%d %H:%M") if isinstance(selected_task.created_at, datetime) else str(selected_task.created_at)
            response += f"Created: {created_at_str}\n\n"
            response += f"🔗 Actions:\n"
            response += f"✅ 'Mark task {task_num} as done' - Complete this task\n"
            response += f"📝 'Update task {task_num} to new title' - Edit title\n"
            response += f"🗑️ 'Delete task {task_num}' - Remove this task"
            self._log_response_time(start_time, "VIEW_TASK")
            return {"response": response, "tool_calls": []}

        # ===== UPDATE/EDIT SPECIFIC TASK (MUST BE BEFORE GENERIC HANDLERS) =====
        elif any(keyword in message_lower for keyword in ["update task", "edit task", "change task", "rename task", "modify task", "update a task", "change a task"]) or "update" in message_lower or "edit" in message_lower or "change" in message_lower:
            # Look for task number in the message
            task_num = self.extract_task_number(message_lower)

            # If no task number found, try to extract it from patterns like "task no1" or "task 1"
            if task_num is None:
                import re
                task_num_match = re.search(r'(?:task|no\.?|number)\s*(\d+)', message_lower, re.IGNORECASE)
                if task_num_match:
                    task_num = int(task_num_match.group(1))

            # If still no task number, ask for it
            if task_num is None:
                return {
                    "response": "📝 Which task would you like to update?\n\n🔗 Examples:\n• 'Update task 1 to new title'\n• 'Edit task 2 to hello'\n• 'Change task 3 to completed'\n• 'Update a task 1 to new title'",
                    "tool_calls": [],
                }

            if task_num < 1 or task_num > task_count:
                return {
                    "response": f"❌ Task #{task_num} not found!\n\n📊 You only have {task_count} tasks.",
                    "tool_calls": [],
                }

            # Extract new title - look for patterns like "to new_title" or "in new_title"
            new_title = None
            import re
            # Look for "to [new title]" pattern
            to_match = re.search(r'(?:to|as|in)\s+(.+?)(?:\.|$)', message_lower, re.IGNORECASE)
            if to_match:
                new_title = to_match.group(1).strip()

            if new_title is None:
                return {
                    "response": f"📝 Task #{task_num}: '{tasks[task_num - 1].title}'\n\n💡 What should I change it to?\n\n🔗 Example:\n• 'Update task {task_num} to new title'",
                    "tool_calls": [],
                }

            selected_task = tasks[task_num - 1]
            old_title = selected_task.title

            try:
                crud.update_task(
                    db=db,
                    task_id=selected_task.id,
                    task_in=TaskUpdate(title=new_title),
                    user_id=user_id,
                )
                response = f"✅ Task Updated! 🎉\n\n"
                response += f"📝 Task #{task_num}\n"
                response += f"Before: {old_title}\n"
                response += f"After: {new_title}\n\n"
                response += f"🔗 Next Steps:\n"
                response += f"📋 'Show tasks' - View all tasks\n"
                response += f"✅ 'Mark task {task_num} as done' - Complete it\n"
                response += f"📊 'Stats' - Check progress"
                self._log_response_time(start_time, "UPDATE_TASK")
                return {
                    "response": response,
                    "tool_calls": [{"type": "update_task", "task_id": selected_task.id, "new_title": new_title}],
                }
            except Exception as e:
                return {
                    "response": f"😞 Couldn't update task.\n\n❌ Error: {str(e)}\n\n💡 Try again!",
                    "tool_calls": [],
                }

        # ===== DELETE SPECIFIC TASK (MUST BE BEFORE GENERIC DELETE) =====
        elif any(keyword in message_lower for keyword in ["delete task", "remove task", "drop task"]) and any(char.isdigit() for char in message_lower):
            task_num = self.extract_task_number(message_lower)

            if task_num is None:
                return {
                    "response": "🗑️ Which task should I delete?\n\n🔗 Examples:\n• 'Delete task 1'\n• 'Remove task 2'\n• 'Drop task 3'",
                    "tool_calls": [],
                }

            if task_num < 1 or task_num > task_count:
                return {
                    "response": f"❌ Task #{task_num} not found!\n\n📊 You only have {task_count} tasks.",
                    "tool_calls": [],
                }

            selected_task = tasks[task_num - 1]

            try:
                crud.delete_task(db=db, task_id=selected_task.id, user_id=user_id)
                response = f"🗑️ Task Deleted! ✨\n\n"
                response += f"📝 Task #{task_num}: '{selected_task.title}' removed.\n\n"
                response += f"📊 Updated Stats:\n"
                response += f"🎯 Total: {task_count - 1}\n"
                response += f"⏳ Pending: {pending_count if selected_task.completed else pending_count - 1}\n"
                response += f"✅ Completed: {completed_count if not selected_task.completed else completed_count - 1}\n\n"
                response += f"🔗 Options:\n"
                response += f"📋 'Show tasks' - View remaining\n"
                response += f"📝 'Add a task' - Create new task\n"
                response += f"📊 'Stats' - Check progress"
                self._log_response_time(start_time, "DELETE_SPECIFIC_TASK")
                return {
                    "response": response,
                    "tool_calls": [{"type": "delete_task", "task_id": selected_task.id}],
                }
            except Exception as e:
                return {
                    "response": f"😞 Couldn't delete task.\n\n❌ Error: {str(e)}\n\n💡 Try again!",
                    "tool_calls": [],
                }

        # ===== ADD/CREATE TASK =====
        elif any(word in message_lower for word in ["add", "create", "new task", "add a task", "make task", "a new task"]):
            keywords = ["add", "create", "task to", "task for", "add a task", "a new task"]
            task_title = self.extract_task_title(user_message, keywords)

            if not task_title:
                # Ask user for task title
                return {
                    "response": "📝 Sure! What task would you like me to add? 🤔\n\n💬 Example: 'Add a task to buy groceries' 🛒\n\n🎯 Go ahead, tell me what needs to be done! ✨",
                    "tool_calls": [],
                }

            try:
                # Check if a similar task was just created to prevent duplicates
                existing_tasks = crud.get_tasks(db, user_id=user_id, status="all", sort="created", skip=0, limit=10)
                for existing_task in existing_tasks:
                    if existing_task.title.strip().lower() == task_title.strip().lower() and not existing_task.completed:
                        # Task with same title already exists and is not completed
                        response = f"📋 Task already exists! 🤔\n\n📝 Title: {task_title}\n\n💡 This task is already in your list. Would you like to mark it as done or delete it?\n\n✅ 'Mark as done' - Complete this task\n🗑️ 'Delete task' - Remove this task"
                        return {
                            "response": response,
                            "tool_calls": [],
                        }

                new_task = crud.create_task(
                    db=db,
                    task=TaskCreate(title=task_title),
                    user_id=user_id,
                )
                response = f"✅ Task Created Successfully! 🎉\n\n"
                response += f"📝 Title: {task_title}\n"
                response += f"🎯 Task ID: #{new_task.id}\n"
                response += f"📊 Total Tasks: {task_count + 1}\n"
                response += f"⏳ Pending: {pending_count + 1}\n"
                response += f"✅ Completed: {completed_count}\n\n"
                response += f"💪 Great! Keep up the good work! 🚀\n\n"
                response += f"🔗 Next Steps:\n"
                response += f"📋 'Show tasks' - View all your tasks\n"
                response += f"✅ 'Mark as done' - Complete a task\n"
                response += f"📊 'Stats' - Check your progress"
                self._log_response_time(start_time, "CREATE_TASK")
                return {
                    "response": response,
                    "tool_calls": [{"type": "create_task", "task_id": new_task.id, "title": task_title}],
                }
            except Exception as e:
                self._log_response_time(start_time, "CREATE_TASK_ERROR")
                return {
                    "response": f"😞 Sorry, I couldn't create the task.\n\n❌ Error: {str(e)}\n\n💡 Try again with a different task name!",
                    "tool_calls": [],
                }

        # ===== LIST/SHOW ALL TASKS =====
        elif any(word in message_lower for word in ["list", "show", "all tasks", "tasks", "view tasks"]):
            if task_count == 0:
                return {
                    "response": "📋 You have no tasks yet! 😊\n\n💡 Want to create one?\n🔗 Just say: 'Add a task to...' ✨\n\n📝 Examples:\n• Add a task to exercise\n• Add a task to read a book\n• Add a task to call mom",
                    "tool_calls": [],
                }

            response = "📋 Here are all your tasks:\n\n"
            for i, task in enumerate(tasks, 1):
                status = "✅" if task.completed else "⏳"
                response += f"{status} {i}. {task.title}\n"

            response += f"\n📊 Summary:\n"
            response += f"🎯 Total: {task_count}\n"
            response += f"✅ Completed: {completed_count}\n"
            response += f"⏳ Pending: {pending_count}\n\n"
            response += f"🔗 Actions:\n"
            response += f"✅ 'Mark as done' - Complete task\n"
            response += f"🗑️ 'Delete task' - Remove task\n"
            response += f"📊 'Stats' - View statistics"

            self._log_response_time(start_time, "LIST_TASKS")
            return {
                "response": response,
                "tool_calls": [{"type": "list_tasks", "count": task_count}],
            }

        # ===== SHOW PENDING TASKS =====
        elif any(word in message_lower for word in ["pending", "todo", "what's pending", "pending tasks", "incomplete"]):
            if pending_count == 0:
                return {
                    "response": "🎉 Excellent! You have no pending tasks! 🌟\n\n✨ All tasks are completed!\n\n🏆 You're awesome! 💪\n\n🔗 Next Steps:\n📝 'Add a task' - Create more tasks\n📋 'Show tasks' - View all tasks",
                    "tool_calls": [],
                }

            response = f"⏳ You have {pending_count} pending task(s): 📌\n\n"
            for i, task in enumerate(pending_tasks, 1):
                response += f"{i}. 📝 {task.title}\n"

            response += f"\n💪 Let's complete them!\n\n"
            response += f"🔗 Actions:\n"
            response += f"✅ 'Mark as done' - Complete a task\n"
            response += f"📊 'Stats' - Check progress\n"
            response += f"📋 'Show tasks' - View all tasks"
            return {"response": response, "tool_calls": []}

        # ===== SHOW COMPLETED TASKS =====
        elif any(word in message_lower for word in ["completed", "done", "finished", "completed tasks"]):
            if completed_count == 0:
                return {
                    "response": "📝 No completed tasks yet! 😊\n\n⏳ Complete some tasks to see them here.\n\n🔗 Try this:\n✅ 'Mark as done' - Complete a pending task\n📋 'Show tasks' - View all your tasks",
                    "tool_calls": [],
                }

            response = f"✅ You have completed {completed_count} task(s)! 🎉\n\n"
            for i, task in enumerate(completed_tasks, 1):
                response += f"✅ {i}. {task.title}\n"

            response += f"\n🎉 Great job!\n\n"
            response += f"🏆 Progress: {int((completed_count/task_count)*100)}% Complete!\n\n"
            response += f"🔗 Keep it going:\n"
            response += f"📝 'Add a task' - Add more tasks\n"
            response += f"✅ 'Mark as done' - Complete more\n"
            response += f"📊 'Stats' - Track your progress"
            return {"response": response, "tool_calls": []}

        # ===== MARK TASK AS COMPLETE =====
        elif any(word in message_lower for word in ["complete", "done", "mark done", "finish", "mark complete"]) and any(char.isdigit() for char in message_lower):
            # User specified a task number like "mark as done task 2"
            task_num = self.extract_task_number(message_lower)

            # If no task number found, try to extract it from various patterns
            if task_num is None:
                import re
                # Look for patterns like "task no 1", "task number 1", "task 1", etc.
                patterns = [
                    r'(?:task|no\.?|number)\s*(\d+)',
                    r'^(\d+)\.',  # Pattern like "1. is mark as done"
                    r'^(\d+)\s+is',  # Pattern like "1 is mark as done"
                ]

                for pattern in patterns:
                    match = re.search(pattern, message_lower, re.IGNORECASE)
                    if match:
                        task_num = int(match.group(1))
                        break

            if task_num is None:
                return {
                    "response": "✅ Which task would you like to mark as complete?\n\n🔗 Examples:\n• 'Mark task 1 as done'\n• 'Complete task 2'\n• 'Mark as done task 3'",
                    "tool_calls": [],
                }

            if task_num < 1 or task_num > task_count:
                return {
                    "response": f"❌ Task #{task_num} not found!\n\n📊 You only have {task_count} tasks.",
                    "tool_calls": [],
                }

            selected_task = tasks[task_num - 1]

            if selected_task.completed:
                return {
                    "response": f"✅ Task #{task_num} is already completed!\n\n📝 Title: {selected_task.title}",
                    "tool_calls": [],
                }

            try:
                crud.update_task(
                    db=db,
                    task_id=selected_task.id,
                    task_in=TaskUpdate(completed=True),
                    user_id=user_id,
                )
                response = f"✅ Task Completed! 🎉\n\n"
                response += f"📝 Task #{task_num}: '{selected_task.title}' is now complete.\n\n"
                response += f"📊 Progress Update:\n"
                response += f"⏳ Pending: {pending_count - 1}\n"
                response += f"✅ Completed: {completed_count + 1}\n"
                response += f"🎯 Total: {task_count}\n\n"
                response += f"💪 Keep going! {pending_count - 1} more to go! 🚀\n\n"
                response += f"🔗 Next Actions:\n"
                response += f"✅ 'Mark as done' - Complete another\n"
                response += f"📋 'Show tasks' - View all tasks\n"
                response += f"📊 'Stats' - Check your progress"
                return {
                    "response": response,
                    "tool_calls": [{"type": "complete_task", "task_id": selected_task.id}],
                }
            except Exception as e:
                return {
                    "response": f"😞 Couldn't mark task as complete.\n\n❌ Error: {str(e)}\n\n💡 Try again!",
                    "tool_calls": [],
                }
        elif any(word in message_lower for word in ["complete", "done", "mark done", "finish", "mark complete"]):
            # User wants to mark the first pending task as complete (no number specified)
            if pending_count == 0:
                return {
                    "response": "🎉 No pending tasks to complete! 🌟\n\nAll done! 🏆\n\n✨ You've completed everything!\n\n🔗 Options:\n📝 'Add a task' - Create new tasks\n📋 'Show tasks' - View all tasks",
                    "tool_calls": [],
                }

            # Mark first pending task as complete
            first_pending = pending_tasks[0]
            try:
                crud.update_task(
                    db=db,
                    task_id=first_pending.id,
                    task_in=TaskUpdate(completed=True),
                    user_id=user_id,
                )
                response = f"✅ Task Completed! 🎉\n\n"
                response += f"📝 '{first_pending.title}' is now complete.\n\n"
                response += f"📊 Progress Update:\n"
                response += f"⏳ Pending: {pending_count - 1}\n"
                response += f"✅ Completed: {completed_count + 1}\n"
                response += f"🎯 Total: {task_count}\n\n"
                response += f"💪 Keep going! {pending_count - 1} more to go! 🚀\n\n"
                response += f"🔗 Next Actions:\n"
                response += f"✅ 'Mark as done' - Complete another\n"
                response += f"📋 'Show tasks' - View all tasks\n"
                response += f"📊 'Stats' - Check your progress"
                return {
                    "response": response,
                    "tool_calls": [{"type": "complete_task", "task_id": first_pending.id}],
                }
            except Exception as e:
                return {
                    "response": f"😞 Couldn't mark task as complete.\n\n❌ Error: {str(e)}\n\n💡 Try again!",
                    "tool_calls": [],
                }

        # ===== TASK STATS =====
        elif any(word in message_lower for word in ["stats", "status", "summary", "progress", "how many"]):
            response = f"📊 Your Task Statistics:\n\n"
            response += f"🎯 Total Tasks: {task_count}\n"
            response += f"✅ Completed: {completed_count}"
            if task_count > 0:
                completion_percent = int((completed_count / task_count) * 100)
                response += f" ({completion_percent}%)"
            response += f"\n⏳ Pending: {pending_count}\n\n"

            if pending_count > 0:
                response += f"🎯 Next Task:\n📝 {pending_tasks[0].title}\n\n"
            else:
                response += f"🎉 All tasks completed!\n\n"

            response += f"🏆 Progress Bar:\n"
            if task_count > 0:
                filled = int((completed_count / task_count) * 10)
                progress_bar = "█" * filled + "░" * (10 - filled)
                response += f"[{progress_bar}] {int((completed_count/task_count)*100)}%\n\n"

            response += f"🔗 Actions:\n"
            response += f"📝 'Add a task' - Create new task\n"
            response += f"✅ 'Mark as done' - Complete task\n"
            response += f"📋 'Show tasks' - View all tasks"
            return {"response": response, "tool_calls": []}

        # ===== HELP =====
        elif any(word in message_lower for word in ["help", "how", "what can you", "capabilities"]):
            response = f"🤖 I can help you with your tasks! 💪\n\n"
            response += f"Here's what I can do:\n\n"
            response += f"📝 Add Tasks:\n'Add a task to buy groceries' 🛒\n\n"
            response += f"📋 List Tasks:\n'Show my tasks' or 'List all tasks' 📌\n\n"
            response += f"⏳ Pending Tasks:\n'What tasks are pending?' ⏳\n\n"
            response += f"✅ Completed Tasks:\n'Show completed tasks' ✅\n\n"
            response += f"✅ Mark Complete:\n'Mark as done' or 'Complete task' 🎉\n\n"
            response += f"🗑️ Delete Task:\n'Delete task' or 'Remove task' 🗑️\n\n"
            response += f"📊 Stats:\n'Show statistics' or 'Progress' 📊\n\n"
            response += f"💡 Just ask naturally! 🎯"
            return {"response": response, "tool_calls": []}

        # ===== GREETING MESSAGES (CHECKED LAST - ONLY AT START OF MESSAGE) =====
        elif message_lower.startswith(("hello", "hi", "hey", "greetings", "namaste", "salam")) or message_lower.strip() in ["hello", "hi", "hey", "greetings", "namaste", "salam"]:
            response = f"👋 Hey there! I'm your AI Todo Assistant 🤖\n\n"
            response += f"📊 Your Task Statistics:\n"
            response += f"🎯 Total Tasks: {task_count}\n"
            response += f"✅ Completed: {completed_count}\n"
            response += f"⏳ Pending: {pending_count}\n\n"
            response += f"🔗 Quick Links:\n"
            response += f"📝 'Add a task' - Create new task\n"
            response += f"📋 'Show tasks' - View all tasks\n"
            response += f"⏳ 'Pending' - See pending tasks\n"
            response += f"📊 'Stats' - Show statistics\n\n"
            response += f"💡 How can I help you today?"
            self._log_response_time(start_time, "GREETING")
            return {"response": response, "tool_calls": []}

        # ===== DEFAULT RESPONSE =====
        else:
            response = f"💭 I understood you said: '{user_message}'\n\n"
            response += f"📊 Current Status:\n"
            response += f"🎯 Total Tasks: {task_count}\n"
            response += f"⏳ Pending: {pending_count}\n"
            response += f"✅ Completed: {completed_count}\n\n"
            response += f"💡 I can help you:\n"
            response += f"📝 Add new tasks\n"
            response += f"📋 View your tasks\n"
            response += f"✅ Mark tasks as complete\n"
            response += f"🗑️ Delete tasks\n"
            response += f"📊 Check statistics\n\n"
            response += f"🔗 Try saying:\n"
            response += f"• 'Add a task' 📝\n"
            response += f"• 'Show tasks' 📋\n"
            response += f"• 'Help' 🆘"
            self._log_response_time(start_time, "DEFAULT")
            return {"response": response, "tool_calls": []}
