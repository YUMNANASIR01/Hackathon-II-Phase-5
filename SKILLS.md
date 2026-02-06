# Skills System Documentation

**Project:** Hackathon Todo Application
**Version:** 1.0.0
**Last Updated:** February 6, 2026

---

## 📋 Overview

The Skills System defines all capabilities available to users through the AI assistant and API. Each skill represents a specific action or query that users can perform.

## 🎯 Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      Skills System                          │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│  ┌──────────────────┐      ┌──────────────────┐           │
│  │   Skill Registry │      │  Skill Executor  │           │
│  │  (skills.py/ts)  │◀────▶│   (handlers)     │           │
│  └──────────────────┘      └──────────────────┘           │
│           │                         │                      │
│           │                         │                      │
│           ▼                         ▼                      │
│  ┌──────────────────┐      ┌──────────────────┐           │
│  │  Skill Metadata  │      │   API Endpoints  │           │
│  │  (definitions)   │      │   (backend/API)  │           │
│  └──────────────────┘      └──────────────────┘           │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

---

## 📚 Skill Categories

### 1. Task Management (`task_management`)
Skills for creating, reading, updating, and deleting tasks.

### 2. Analytics (`analytics`)
Skills for viewing statistics and progress reports.

### 3. Conversation (`conversation`)
Skills for managing chat conversations with the AI.

### 4. User Management (`user_management`)
Skills for user account operations.

### 5. System (`system`)
System utilities and help commands.

### 6. Database (`database`)
Direct database operations (admin only).

---

## 🔐 Permission Levels

| Permission | Access Level | Description |
|------------|-------------|-------------|
| **PUBLIC** | Everyone | Available to all users (logged in or not) |
| **AUTHENTICATED** | Logged-in users | Requires valid JWT token |
| **ADMIN** | Administrators | Restricted to admin users only |

---

## 📖 Available Skills

### Task Management Skills

#### ➕ Create Task
**ID:** `create_task`
**Permission:** AUTHENTICATED
**Description:** Create a new task with title and optional description

**Parameters:**
- `title` (string, required): Title of the task
- `description` (string, optional): Detailed description

**Examples:**
- "Create a task called 'Buy groceries'"
- "Add a new task: Finish the report by Friday"
- "Create task: Call dentist with description: Schedule annual checkup"

**API Endpoint:**
```http
POST /api/tasks
Content-Type: application/json
Authorization: Bearer <token>

{
  "title": "Buy groceries",
  "description": "Milk, bread, eggs"
}
```

---

#### 📋 List Tasks
**ID:** `list_tasks`
**Permission:** AUTHENTICATED
**Description:** Get all tasks with optional filtering

**Parameters:**
- `status` (string, optional): Filter by "all", "pending", or "completed"
- `limit` (integer, optional): Max number of tasks (default: 20)
- `offset` (integer, optional): Number to skip (default: 0)

**Examples:**
- "Show me all my tasks"
- "List my pending tasks"
- "Get completed tasks"

**API Endpoint:**
```http
GET /api/tasks?status=pending&limit=10
Authorization: Bearer <token>
```

---

#### ✏️ Update Task
**ID:** `update_task`
**Permission:** AUTHENTICATED
**Description:** Update an existing task's title or description

**Parameters:**
- `task_id` (integer, required): ID of the task to update
- `title` (string, optional): New title
- `description` (string, optional): New description

**Examples:**
- "Update task 5 title to 'Complete project report'"
- "Change the description of task 3"

**API Endpoint:**
```http
PUT /api/tasks/5
Content-Type: application/json
Authorization: Bearer <token>

{
  "title": "Complete project report"
}
```

---

#### 🗑️ Delete Task
**ID:** `delete_task`
**Permission:** AUTHENTICATED
**Description:** Delete a task permanently

**Parameters:**
- `task_id` (integer, required): ID of the task to delete

**Examples:**
- "Delete task 7"
- "Remove task with id 3"

**API Endpoint:**
```http
DELETE /api/tasks/7
Authorization: Bearer <token>
```

---

#### ✅ Complete Task
**ID:** `complete_task`
**Permission:** AUTHENTICATED
**Description:** Mark a task as completed

**Parameters:**
- `task_id` (integer, required): ID of the task

**Examples:**
- "Mark task 5 as complete"
- "Complete task 12"

**API Endpoint:**
```http
PATCH /api/tasks/5/complete
Authorization: Bearer <token>
```

---

#### ↩️ Uncomplete Task
**ID:** `uncomplete_task`
**Permission:** AUTHENTICATED
**Description:** Mark a completed task as pending again

**Parameters:**
- `task_id` (integer, required): ID of the task

**Examples:**
- "Mark task 5 as pending"
- "Reopen task 3"

**API Endpoint:**
```http
PATCH /api/tasks/5/complete
Authorization: Bearer <token>
```

---

### Analytics Skills

#### 📊 Task Statistics
**ID:** `task_statistics`
**Permission:** AUTHENTICATED
**Description:** Get statistics about user's tasks

**Parameters:** None

**Examples:**
- "Show me my task statistics"
- "How many tasks do I have?"
- "What's my completion rate?"

**Response Example:**
```json
{
  "total": 25,
  "pending": 10,
  "completed": 15,
  "completion_rate": 0.6,
  "created_today": 3,
  "completed_today": 5
}
```

---

#### 📈 Task Progress
**ID:** `task_progress`
**Permission:** AUTHENTICATED
**Description:** Get progress tracking for tasks

**Parameters:**
- `time_period` (string, optional): "today", "week", "month" (default: "week")

**Examples:**
- "Show my progress this week"
- "How many tasks did I complete today?"
- "Monthly progress report"

---

### Conversation Skills

#### 💬 Create Conversation
**ID:** `create_conversation`
**Permission:** AUTHENTICATED
**Description:** Start a new conversation thread

**Parameters:**
- `title` (string, optional): Title for the conversation

**Examples:**
- "Start a new conversation"
- "Create a conversation about project planning"

---

#### 📝 List Conversations
**ID:** `list_conversations`
**Permission:** AUTHENTICATED
**Description:** Get all conversations for the current user

**Examples:**
- "Show my conversations"
- "List all chat histories"

---

### System Skills

#### ❓ Help
**ID:** `help`
**Permission:** PUBLIC
**Description:** Get help about available commands and skills

**Parameters:**
- `skill_id` (string, optional): Specific skill to get help for

**Examples:**
- "Help"
- "What can you do?"
- "Show me available commands"
- "How do I create a task?"

---

#### ℹ️ System Information
**ID:** `system_info`
**Permission:** AUTHENTICATED
**Description:** Get information about the system

**Examples:**
- "System information"
- "What version is this?"
- "System status"

---

## 💻 Usage

### Backend (Python)

```python
from backend.skills import skill_registry, get_skill, get_user_skills

# Get all skills
all_skills = skill_registry.get_all()

# Get a specific skill
create_task_skill = get_skill("create_task")

# Get skills by category
from backend.skills import SkillCategory
task_skills = skill_registry.get_by_category(SkillCategory.TASK_MANAGEMENT)

# Get skills for a user
user_skills = get_user_skills("authenticated")

# Search for skills
search_results = skill_registry.search("task")

# Convert to dict (for API response)
skills_dict = skill_registry.to_dict()
```

### Frontend (TypeScript)

```typescript
import {
  skillRegistry,
  getSkill,
  getUserSkills,
  generateSkillHelp,
  SkillCategory,
} from '@/lib/skills';

// Get all skills
const allSkills = skillRegistry.getAll();

// Get a specific skill
const createTaskSkill = getSkill('create_task');

// Get skills by category
const taskSkills = skillRegistry.getByCategory(SkillCategory.TASK_MANAGEMENT);

// Get skills for current user
const userSkills = getUserSkills('authenticated');

// Search for skills
const results = skillRegistry.search('create');

// Generate help text
if (createTaskSkill) {
  const helpText = generateSkillHelp(createTaskSkill);
  console.log(helpText);
}
```

---

## 🔧 Adding New Skills

### Step 1: Define the Skill (Backend)

```python
# In backend/skills.py

SKILL_YOUR_NEW_SKILL = Skill(
    id="your_skill_id",
    name="Your Skill Name",
    description="What your skill does",
    category=SkillCategory.TASK_MANAGEMENT,
    permission=SkillPermission.AUTHENTICATED,
    parameters=[
        SkillParameter(
            name="param_name",
            type="string",
            description="Parameter description",
            required=True
        )
    ],
    examples=[
        "Example usage 1",
        "Example usage 2"
    ]
)

# Register in SkillRegistry._register_default_skills()
```

### Step 2: Define the Skill (Frontend)

```typescript
// In frontend/lib/skills.ts

export const SKILL_YOUR_NEW_SKILL: Skill = {
  id: 'your_skill_id',
  name: 'Your Skill Name',
  description: 'What your skill does',
  category: SkillCategory.TASK_MANAGEMENT,
  permission: SkillPermission.AUTHENTICATED,
  icon: '🎯',
  parameters: [
    {
      name: 'param_name',
      type: 'string',
      description: 'Parameter description',
      required: true,
    },
  ],
  examples: ['Example usage 1', 'Example usage 2'],
};

// Add to registerDefaultSkills() in SkillRegistry
```

### Step 3: Implement the Handler

```python
# In backend/routes/ or backend/services/

@app.post("/api/your-endpoint")
async def your_endpoint_handler(
    param_name: str,
    user_id: UUID = Depends(get_current_user),
    db: Session = Depends(get_session)
):
    # Your implementation here
    pass
```

### Step 4: Document It

Add the skill to this documentation file with:
- Full description
- Parameters
- Examples
- API endpoint details

---

## 🧪 Testing Skills

```python
# Test in backend/tests/test_skills.py

def test_skill_registry():
    from backend.skills import skill_registry

    # Test getting all skills
    all_skills = skill_registry.get_all()
    assert len(all_skills) > 0

    # Test getting specific skill
    create_task = skill_registry.get("create_task")
    assert create_task is not None
    assert create_task.name == "Create Task"

    # Test search
    results = skill_registry.search("task")
    assert len(results) > 0
```

---

## 📊 Skill Metrics

Track skill usage for analytics:

```python
# Log skill usage
from backend.models import SkillUsage

async def log_skill_usage(
    user_id: UUID,
    skill_id: str,
    success: bool,
    execution_time: float
):
    usage = SkillUsage(
        user_id=user_id,
        skill_id=skill_id,
        success=success,
        execution_time=execution_time
    )
    db.add(usage)
    db.commit()
```

---

## 🚀 Best Practices

1. **Naming Convention**
   - Use `SKILL_` prefix for skill constants
   - Use snake_case for skill IDs
   - Use descriptive names

2. **Parameters**
   - Always provide descriptions
   - Mark required vs optional clearly
   - Provide sensible defaults

3. **Examples**
   - Include 2-3 natural language examples
   - Show different ways to invoke the skill
   - Cover common use cases

4. **Permissions**
   - Default to AUTHENTICATED for most skills
   - Only use PUBLIC for truly public operations
   - Reserve ADMIN for sensitive operations

5. **Categories**
   - Group related skills together
   - Use existing categories when possible
   - Create new categories sparingly

---

## 📝 Version History

| Version | Date | Changes |
|---------|------|---------|
| 1.0.0 | 2026-02-06 | Initial skills system implementation |

---

## 🔗 Related Files

- `backend/skills.py` - Backend skill definitions
- `frontend/lib/skills.ts` - Frontend skill definitions
- `backend/routes/` - Skill handlers (API endpoints)
- `CONSTITUTION.md` - Project governance and requirements

---

**Document Status:** ACTIVE
**Maintained By:** Development Team
**Next Review:** March 1, 2026
