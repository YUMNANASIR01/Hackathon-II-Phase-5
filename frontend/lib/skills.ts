/**
 * Skills System for Frontend
 * Defines available AI assistant skills and their configurations
 */

export enum SkillCategory {
  TASK_MANAGEMENT = 'task_management',
  USER_MANAGEMENT = 'user_management',
  ANALYTICS = 'analytics',
  CONVERSATION = 'conversation',
  DATABASE = 'database',
  SYSTEM = 'system',
}

export enum SkillPermission {
  PUBLIC = 'public',
  AUTHENTICATED = 'authenticated',
  ADMIN = 'admin',
}

export interface SkillParameter {
  name: string;
  type: string;
  description: string;
  required: boolean;
  default?: any;
}

export interface Skill {
  id: string;
  name: string;
  description: string;
  category: SkillCategory;
  permission: SkillPermission;
  parameters: SkillParameter[];
  examples: string[];
  icon?: string;
}

// ============================================================================
// TASK MANAGEMENT SKILLS
// ============================================================================

export const SKILL_CREATE_TASK: Skill = {
  id: 'create_task',
  name: 'Create Task',
  description: 'Create a new task with title and optional description',
  category: SkillCategory.TASK_MANAGEMENT,
  permission: SkillPermission.AUTHENTICATED,
  icon: '➕',
  parameters: [
    {
      name: 'title',
      type: 'string',
      description: 'Title of the task',
      required: true,
    },
    {
      name: 'description',
      type: 'string',
      description: 'Detailed description of the task',
      required: false,
      default: '',
    },
  ],
  examples: [
    'Create a task called "Buy groceries"',
    'Add a new task: Finish the report by Friday',
    'Create task: Call dentist with description: Schedule annual checkup',
  ],
};

export const SKILL_LIST_TASKS: Skill = {
  id: 'list_tasks',
  name: 'List Tasks',
  description: 'Get all tasks with optional filtering',
  category: SkillCategory.TASK_MANAGEMENT,
  permission: SkillPermission.AUTHENTICATED,
  icon: '📋',
  parameters: [
    {
      name: 'status',
      type: 'string',
      description: 'Filter by status: "all", "pending", or "completed"',
      required: false,
      default: 'all',
    },
  ],
  examples: [
    'Show me all my tasks',
    'List my pending tasks',
    'Get completed tasks',
  ],
};

export const SKILL_UPDATE_TASK: Skill = {
  id: 'update_task',
  name: 'Update Task',
  description: "Update an existing task's title or description",
  category: SkillCategory.TASK_MANAGEMENT,
  permission: SkillPermission.AUTHENTICATED,
  icon: '✏️',
  parameters: [
    {
      name: 'task_id',
      type: 'integer',
      description: 'ID of the task to update',
      required: true,
    },
    {
      name: 'title',
      type: 'string',
      description: 'New title for the task',
      required: false,
    },
    {
      name: 'description',
      type: 'string',
      description: 'New description for the task',
      required: false,
    },
  ],
  examples: [
    'Update task 5 title to "Complete project report"',
    'Change the description of task 3',
  ],
};

export const SKILL_DELETE_TASK: Skill = {
  id: 'delete_task',
  name: 'Delete Task',
  description: 'Delete a task permanently',
  category: SkillCategory.TASK_MANAGEMENT,
  permission: SkillPermission.AUTHENTICATED,
  icon: '🗑️',
  parameters: [
    {
      name: 'task_id',
      type: 'integer',
      description: 'ID of the task to delete',
      required: true,
    },
  ],
  examples: ['Delete task 7', 'Remove task with id 3'],
};

export const SKILL_COMPLETE_TASK: Skill = {
  id: 'complete_task',
  name: 'Complete Task',
  description: 'Mark a task as completed',
  category: SkillCategory.TASK_MANAGEMENT,
  permission: SkillPermission.AUTHENTICATED,
  icon: '✅',
  parameters: [
    {
      name: 'task_id',
      type: 'integer',
      description: 'ID of the task to mark as complete',
      required: true,
    },
  ],
  examples: ['Mark task 5 as complete', 'Complete task 12'],
};

// ============================================================================
// ANALYTICS SKILLS
// ============================================================================

export const SKILL_TASK_STATISTICS: Skill = {
  id: 'task_statistics',
  name: 'Task Statistics',
  description: "Get statistics about user's tasks",
  category: SkillCategory.ANALYTICS,
  permission: SkillPermission.AUTHENTICATED,
  icon: '📊',
  parameters: [],
  examples: [
    'Show me my task statistics',
    'How many tasks do I have?',
    "What's my completion rate?",
  ],
};

export const SKILL_TASK_PROGRESS: Skill = {
  id: 'task_progress',
  name: 'Task Progress',
  description: 'Get progress tracking for tasks',
  category: SkillCategory.ANALYTICS,
  permission: SkillPermission.AUTHENTICATED,
  icon: '📈',
  parameters: [
    {
      name: 'time_period',
      type: 'string',
      description: 'Time period: "today", "week", "month"',
      required: false,
      default: 'week',
    },
  ],
  examples: ['Show my progress this week', 'How many tasks did I complete today?'],
};

// ============================================================================
// SYSTEM SKILLS
// ============================================================================

export const SKILL_HELP: Skill = {
  id: 'help',
  name: 'Help',
  description: 'Get help about available commands and skills',
  category: SkillCategory.SYSTEM,
  permission: SkillPermission.PUBLIC,
  icon: '❓',
  parameters: [],
  examples: ['Help', 'What can you do?', 'Show me available commands'],
};

// ============================================================================
// SKILL REGISTRY
// ============================================================================

export class SkillRegistry {
  private skills: Map<string, Skill>;

  constructor() {
    this.skills = new Map();
    this.registerDefaultSkills();
  }

  private registerDefaultSkills() {
    const defaultSkills = [
      // Task Management
      SKILL_CREATE_TASK,
      SKILL_LIST_TASKS,
      SKILL_UPDATE_TASK,
      SKILL_DELETE_TASK,
      SKILL_COMPLETE_TASK,

      // Analytics
      SKILL_TASK_STATISTICS,
      SKILL_TASK_PROGRESS,

      // System
      SKILL_HELP,
    ];

    defaultSkills.forEach((skill) => this.register(skill));
  }

  register(skill: Skill) {
    this.skills.set(skill.id, skill);
  }

  get(skillId: string): Skill | undefined {
    return this.skills.get(skillId);
  }

  getAll(): Skill[] {
    return Array.from(this.skills.values());
  }

  getByCategory(category: SkillCategory): Skill[] {
    return this.getAll().filter((s) => s.category === category);
  }

  getByPermission(permission: SkillPermission): Skill[] {
    return this.getAll().filter((s) => s.permission === permission);
  }

  search(query: string): Skill[] {
    const lowerQuery = query.toLowerCase();
    return this.getAll().filter(
      (s) =>
        s.name.toLowerCase().includes(lowerQuery) ||
        s.description.toLowerCase().includes(lowerQuery) ||
        s.examples.some((ex) => ex.toLowerCase().includes(lowerQuery))
    );
  }

  getUserSkills(userRole: string = 'authenticated'): Skill[] {
    if (userRole === 'admin') {
      return this.getAll();
    } else if (userRole === 'authenticated') {
      return this.getAll().filter(
        (s) =>
          s.permission === SkillPermission.PUBLIC ||
          s.permission === SkillPermission.AUTHENTICATED
      );
    } else {
      return this.getByPermission(SkillPermission.PUBLIC);
    }
  }
}

// Global skill registry instance
export const skillRegistry = new SkillRegistry();

// ============================================================================
// UTILITY FUNCTIONS
// ============================================================================

export function getSkill(skillId: string): Skill | undefined {
  return skillRegistry.get(skillId);
}

export function getAllSkills(): Skill[] {
  return skillRegistry.getAll();
}

export function getSkillsByCategory(category: SkillCategory): Skill[] {
  return skillRegistry.getByCategory(category);
}

export function searchSkills(query: string): Skill[] {
  return skillRegistry.search(query);
}

export function getUserSkills(userRole: string = 'authenticated'): Skill[] {
  return skillRegistry.getUserSkills(userRole);
}

/**
 * Format skill examples for display
 */
export function formatSkillExamples(skill: Skill): string {
  return skill.examples.map((ex, i) => `${i + 1}. ${ex}`).join('\n');
}

/**
 * Generate help text for a skill
 */
export function generateSkillHelp(skill: Skill): string {
  let help = `**${skill.icon || ''} ${skill.name}**\n\n`;
  help += `${skill.description}\n\n`;

  if (skill.parameters.length > 0) {
    help += '**Parameters:**\n';
    skill.parameters.forEach((param) => {
      const required = param.required ? '(required)' : '(optional)';
      help += `- **${param.name}** ${required}: ${param.description}\n`;
    });
    help += '\n';
  }

  if (skill.examples.length > 0) {
    help += '**Examples:**\n';
    skill.examples.forEach((example) => {
      help += `- "${example}"\n`;
    });
  }

  return help;
}

/**
 * Generate help text for all skills
 */
export function generateAllSkillsHelp(): string {
  let help = '# Available Skills\n\n';

  const categories = Object.values(SkillCategory);

  categories.forEach((category) => {
    const skills = getSkillsByCategory(category);
    if (skills.length === 0) return;

    help += `## ${category.replace('_', ' ').toUpperCase()}\n\n`;

    skills.forEach((skill) => {
      help += `### ${skill.icon || ''} ${skill.name}\n`;
      help += `${skill.description}\n\n`;
      help += `**Examples:**\n`;
      skill.examples.forEach((example) => {
        help += `- "${example}"\n`;
      });
      help += '\n';
    });
  });

  return help;
}
