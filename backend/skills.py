"""
Skills System for Todo Application
Defines available skills/capabilities for the AI agent
"""

from typing import Dict, List, Any, Callable, Optional
from dataclasses import dataclass, field
from enum import Enum


class SkillCategory(str, Enum):
    """Categories of skills available in the system"""
    TASK_MANAGEMENT = "task_management"
    USER_MANAGEMENT = "user_management"
    ANALYTICS = "analytics"
    CONVERSATION = "conversation"
    DATABASE = "database"
    SYSTEM = "system"


class SkillPermission(str, Enum):
    """Permission levels required for skills"""
    PUBLIC = "public"           # Anyone can use
    AUTHENTICATED = "authenticated"  # Requires login
    ADMIN = "admin"             # Admin only


@dataclass
class SkillParameter:
    """Definition of a skill parameter"""
    name: str
    type: str
    description: str
    required: bool = True
    default: Any = None

    def to_dict(self) -> Dict[str, Any]:
        return {
            "name": self.name,
            "type": self.type,
            "description": self.description,
            "required": self.required,
            "default": self.default
        }


@dataclass
class Skill:
    """Definition of a skill/capability"""
    id: str
    name: str
    description: str
    category: SkillCategory
    permission: SkillPermission
    parameters: List[SkillParameter] = field(default_factory=list)
    examples: List[str] = field(default_factory=list)
    handler: Optional[Callable] = None

    def to_dict(self) -> Dict[str, Any]:
        return {
            "id": self.id,
            "name": self.name,
            "description": self.description,
            "category": self.category.value,
            "permission": self.permission.value,
            "parameters": [p.to_dict() for p in self.parameters],
            "examples": self.examples
        }


# ============================================================================
# TASK MANAGEMENT SKILLS
# ============================================================================

SKILL_CREATE_TASK = Skill(
    id="create_task",
    name="Create Task",
    description="Create a new task with title and optional description",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="title",
            type="string",
            description="Title of the task",
            required=True
        ),
        SkillParameter(
            name="description",
            type="string",
            description="Detailed description of the task",
            required=False,
            default=""
        )
    ],
    examples=[
        "Create a task called 'Buy groceries'",
        "Add a new task: Finish the report by Friday",
        "Create task: Call dentist with description: Schedule annual checkup"
    ]
)

SKILL_LIST_TASKS = Skill(
    id="list_tasks",
    name="List Tasks",
    description="Get all tasks for the current user with optional filtering",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="status",
            type="string",
            description="Filter by status: 'all', 'pending', or 'completed'",
            required=False,
            default="all"
        ),
        SkillParameter(
            name="limit",
            type="integer",
            description="Maximum number of tasks to return",
            required=False,
            default=20
        ),
        SkillParameter(
            name="offset",
            type="integer",
            description="Number of tasks to skip",
            required=False,
            default=0
        )
    ],
    examples=[
        "Show me all my tasks",
        "List my pending tasks",
        "Get completed tasks",
        "Show the first 10 tasks"
    ]
)

SKILL_UPDATE_TASK = Skill(
    id="update_task",
    name="Update Task",
    description="Update an existing task's title or description",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="task_id",
            type="integer",
            description="ID of the task to update",
            required=True
        ),
        SkillParameter(
            name="title",
            type="string",
            description="New title for the task",
            required=False
        ),
        SkillParameter(
            name="description",
            type="string",
            description="New description for the task",
            required=False
        )
    ],
    examples=[
        "Update task 5 title to 'Complete project report'",
        "Change the description of task 3",
        "Rename task 10 to 'Call mom'"
    ]
)

SKILL_DELETE_TASK = Skill(
    id="delete_task",
    name="Delete Task",
    description="Delete a task permanently",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="task_id",
            type="integer",
            description="ID of the task to delete",
            required=True
        )
    ],
    examples=[
        "Delete task 7",
        "Remove task with id 3",
        "Delete the task about groceries"
    ]
)

SKILL_COMPLETE_TASK = Skill(
    id="complete_task",
    name="Complete Task",
    description="Mark a task as completed",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="task_id",
            type="integer",
            description="ID of the task to mark as complete",
            required=True
        )
    ],
    examples=[
        "Mark task 5 as complete",
        "Complete task 12",
        "Finish task about report"
    ]
)

SKILL_UNCOMPLETE_TASK = Skill(
    id="uncomplete_task",
    name="Uncomplete Task",
    description="Mark a completed task as pending again",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="task_id",
            type="integer",
            description="ID of the task to mark as pending",
            required=True
        )
    ],
    examples=[
        "Mark task 5 as pending",
        "Uncomplete task 12",
        "Reopen task 3"
    ]
)

# ============================================================================
# ANALYTICS SKILLS
# ============================================================================

SKILL_TASK_STATISTICS = Skill(
    id="task_statistics",
    name="Task Statistics",
    description="Get statistics about user's tasks",
    category=SkillCategory.ANALYTICS,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[],
    examples=[
        "Show me my task statistics",
        "How many tasks do I have?",
        "Give me a summary of my tasks",
        "What's my completion rate?"
    ]
)

SKILL_TASK_PROGRESS = Skill(
    id="task_progress",
    name="Task Progress",
    description="Get progress tracking for tasks",
    category=SkillCategory.ANALYTICS,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="time_period",
            type="string",
            description="Time period for progress: 'today', 'week', 'month'",
            required=False,
            default="week"
        )
    ],
    examples=[
        "Show my progress this week",
        "How many tasks did I complete today?",
        "Monthly progress report"
    ]
)

# ============================================================================
# CONVERSATION SKILLS
# ============================================================================

SKILL_CREATE_CONVERSATION = Skill(
    id="create_conversation",
    name="Create Conversation",
    description="Start a new conversation thread",
    category=SkillCategory.CONVERSATION,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="title",
            type="string",
            description="Title for the conversation",
            required=False,
            default="New Conversation"
        )
    ],
    examples=[
        "Start a new conversation",
        "Create a conversation about project planning"
    ]
)

SKILL_LIST_CONVERSATIONS = Skill(
    id="list_conversations",
    name="List Conversations",
    description="Get all conversations for the current user",
    category=SkillCategory.CONVERSATION,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[],
    examples=[
        "Show my conversations",
        "List all chat histories"
    ]
)

# ============================================================================
# SYSTEM SKILLS
# ============================================================================

SKILL_HELP = Skill(
    id="help",
    name="Help",
    description="Get help about available commands and skills",
    category=SkillCategory.SYSTEM,
    permission=SkillPermission.PUBLIC,
    parameters=[
        SkillParameter(
            name="skill_id",
            type="string",
            description="Specific skill to get help for",
            required=False
        )
    ],
    examples=[
        "Help",
        "What can you do?",
        "Show me available commands",
        "How do I create a task?"
    ]
)

SKILL_SYSTEM_INFO = Skill(
    id="system_info",
    name="System Information",
    description="Get information about the system",
    category=SkillCategory.SYSTEM,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[],
    examples=[
        "System information",
        "What version is this?",
        "System status"
    ]
)


# ============================================================================
# SKILL REGISTRY
# ============================================================================

class SkillRegistry:
    """Central registry for all skills"""

    def __init__(self):
        self._skills: Dict[str, Skill] = {}
        self._register_default_skills()

    def _register_default_skills(self):
        """Register all default skills"""
        default_skills = [
            # Task Management
            SKILL_CREATE_TASK,
            SKILL_LIST_TASKS,
            SKILL_UPDATE_TASK,
            SKILL_DELETE_TASK,
            SKILL_COMPLETE_TASK,
            SKILL_UNCOMPLETE_TASK,

            # Analytics
            SKILL_TASK_STATISTICS,
            SKILL_TASK_PROGRESS,

            # Conversation
            SKILL_CREATE_CONVERSATION,
            SKILL_LIST_CONVERSATIONS,

            # System
            SKILL_HELP,
            SKILL_SYSTEM_INFO,
        ]

        for skill in default_skills:
            self.register(skill)

    def register(self, skill: Skill):
        """Register a new skill"""
        self._skills[skill.id] = skill

    def get(self, skill_id: str) -> Optional[Skill]:
        """Get a skill by ID"""
        return self._skills.get(skill_id)

    def get_all(self) -> List[Skill]:
        """Get all registered skills"""
        return list(self._skills.values())

    def get_by_category(self, category: SkillCategory) -> List[Skill]:
        """Get all skills in a category"""
        return [s for s in self._skills.values() if s.category == category]

    def get_by_permission(self, permission: SkillPermission) -> List[Skill]:
        """Get all skills with a specific permission level"""
        return [s for s in self._skills.values() if s.permission == permission]

    def search(self, query: str) -> List[Skill]:
        """Search skills by name or description"""
        query_lower = query.lower()
        return [
            s for s in self._skills.values()
            if query_lower in s.name.lower() or query_lower in s.description.lower()
        ]

    def to_dict(self) -> Dict[str, Any]:
        """Convert all skills to dictionary format"""
        return {
            "skills": [s.to_dict() for s in self._skills.values()],
            "categories": [c.value for c in SkillCategory],
            "permissions": [p.value for p in SkillPermission]
        }


# Global skill registry instance
skill_registry = SkillRegistry()


# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

def get_skill(skill_id: str) -> Optional[Skill]:
    """Get a skill by ID"""
    return skill_registry.get(skill_id)


def get_all_skills() -> List[Skill]:
    """Get all available skills"""
    return skill_registry.get_all()


def get_skills_by_category(category: SkillCategory) -> List[Skill]:
    """Get skills by category"""
    return skill_registry.get_by_category(category)


def search_skills(query: str) -> List[Skill]:
    """Search for skills"""
    return skill_registry.search(query)


def get_user_skills(user_role: str = "authenticated") -> List[Skill]:
    """Get skills available to a user based on their role"""
    if user_role == "admin":
        return skill_registry.get_all()
    elif user_role == "authenticated":
        return [
            s for s in skill_registry.get_all()
            if s.permission in [SkillPermission.PUBLIC, SkillPermission.AUTHENTICATED]
        ]
    else:  # public
        return skill_registry.get_by_permission(SkillPermission.PUBLIC)
