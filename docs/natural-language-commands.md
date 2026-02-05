# Todo AI Chatbot - Natural Language Commands Guide

## Overview

The Todo AI Chatbot understands natural language commands for task management. This guide provides examples of supported commands and explains how the AI processes them.

## Command Categories

### 1. Task Creation

The AI chatbot recognizes various ways to create tasks:

#### Basic Task Creation
- "Add a task to buy groceries"
- "Create a task to call mom"
- "I need to remember to pay bills"
- "Add task: finish report"
- "Make a task to exercise"
- "New task: read a book"

#### With Descriptions
- "Add a task to buy groceries: milk, eggs, bread"
- "Create a task to call mom - schedule dentist appointment"
- "Add task to finish project with description: complete documentation and testing"

### 2. Task Listing

The AI can show different types of task lists:

#### All Tasks
- "Show me all my tasks"
- "What tasks do I have?"
- "List all tasks"
- "Show my todo list"
- "What's on my list?"

#### Pending Tasks
- "What's pending?"
- "Show pending tasks"
- "What do I need to do?"
- "Show incomplete tasks"
- "What's left to do?"

#### Completed Tasks
- "What have I completed?"
- "Show completed tasks"
- "What tasks are done?"
- "Show finished tasks"
- "What have I finished?"

### 3. Task Completion

The AI can mark tasks as complete in various ways:

#### By Task Number
- "Mark task 3 as complete"
- "Complete task 2"
- "Finish task 1"
- "Mark task 5 as done"
- "Complete task #3"

#### By Task Description
- "Mark as done" (completes the first pending task)
- "Complete the first task"
- "Finish the meeting task"
- "Mark 'buy groceries' as complete"

### 4. Task Deletion

The AI can remove tasks:

#### By Task Number
- "Delete task 2"
- "Remove task 1"
- "Cancel task 3"
- "Delete task #4"
- "Remove task number 5"

#### By Task Description
- "Delete the meeting task"
- "Remove 'buy groceries'"
- "Cancel the doctor appointment"
- "Delete the first task"

### 5. Task Updates

The AI can modify existing tasks:

#### Update Title
- "Change task 1 to 'Call mom tonight'"
- "Update task 3 to 'Buy groceries and fruits'"
- "Rename task 2 to 'Finish project'"
- "Edit task 1 title to 'Complete documentation'"

#### Update Description
- "Update task 1 description to 'Important meeting with team'"
- "Change task 2 description: 'Due by Friday'"
- "Edit task 3 notes to 'Call before 5 PM'"

## Command Processing

### How Commands Are Processed

1. **Input Analysis**: The AI analyzes the user's natural language input
2. **Intent Recognition**: Determines the user's intent (create, list, complete, delete, update)
3. **Entity Extraction**: Extracts relevant information (task titles, numbers, descriptions)
4. **Tool Selection**: Chooses the appropriate MCP tool to execute
5. **Action Execution**: Performs the requested action
6. **Response Generation**: Creates a natural language response

### Command Patterns

The AI recognizes these common patterns:

#### Creation Patterns
- `add/create/make/new + task + to/for + action`
- `I need to remember + action`
- `don't forget to + action`

#### Listing Patterns
- `show/list/view + tasks/all/pending/completed`
- `what + do I have/should I do/have I completed`
- `display + my + tasks/list`

#### Completion Patterns
- `mark/complete/finish + task + as done/complete`
- `done/finished + task`
- `cross off + task`

#### Deletion Patterns
- `delete/remove/cancel + task`
- `get rid of + task`
- `eliminate + task`

#### Update Patterns
- `change/update/edit/rename + task + to/as + new value`
- `modify + task + to + new value`

## Examples of Complex Commands

### Multi-step Commands
- "Add a task to buy groceries and then show me all my tasks"
- "Complete task 1 and add a new task to call the doctor"
- "Show pending tasks and mark the first one as done"

### Contextual Commands
- "Show me task 3" (after listing tasks)
- "Update that to 'Call mom tonight'" (referring to previously mentioned task)
- "Delete the one about groceries" (referring to a specific task)

## Tips for Better Results

### Be Specific
- Use clear, specific language
- Include relevant details when creating tasks
- Use task numbers when referring to specific tasks

### Use Natural Language
- Speak as you would to a human assistant
- Don't worry about exact syntax
- The AI is designed to understand various ways of expressing the same intent

### Handle Ambiguity
- If the AI doesn't understand, try rephrasing
- Be more specific if multiple interpretations are possible
- Use task numbers to avoid confusion

## Error Handling

### Common Issues and Solutions

#### Task Not Found
- **Issue**: "Task 3 not found"
- **Solution**: Check the task number with "Show all tasks" first

#### Ambiguous Commands
- **Issue**: AI asks for clarification
- **Solution**: Be more specific about which task you mean

#### Invalid Syntax
- **Issue**: AI doesn't understand the command
- **Solution**: Use simpler, more direct language

## Supported Phrases Summary

### Creation
- Add, Create, Make, New, I need to remember, Don't forget to

### Listing
- Show, List, View, Display, What, All, Pending, Completed, Done

### Completion
- Mark, Complete, Finish, Done, Finished, Cross off

### Deletion
- Delete, Remove, Cancel, Get rid of, Eliminate

### Updates
- Change, Update, Edit, Rename, Modify

## Limitations

### Current Limitations
- The AI may struggle with very complex, multi-clause sentences
- Task references by description (rather than number) may be ambiguous
- The AI doesn't support date/time scheduling (only task titles and descriptions)

### Planned Enhancements
- Date/time handling for tasks
- Recurring task creation
- Task categorization and tagging
- More sophisticated natural language understanding