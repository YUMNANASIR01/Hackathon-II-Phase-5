# Quick Start: AI Chatbot in Todo App

## What You Get

A **non-intrusive AI chatbot** that:
- ✅ Doesn't clutter the navigation bar
- ✅ Appears as a floating button on the tasks page
- ✅ Opens as a full-screen, clean chat interface
- ✅ Closes easily to return to tasks
- ✅ Only accessible to logged-in users

## How It Works (User Perspective)

### 1. User is in Tasks Page
- See your task list with filters
- Notice a **purple circle button** in bottom-right corner

### 2. Click the Floating Button
- Button shows a message icon
- Smooth hover animation on mouseover

### 3. Chat Interface Opens
- Full-screen, professional chat experience
- No navbar or other distractions
- Clean dark theme with gradients

### 4. Interact with AI
- Type messages to manage tasks
- Examples: "Add a task", "List all pending tasks", etc.
- Click close button (X) to return to tasks

## File Locations

### Main Chat Files
```
app/(chat)/modal/
├── layout.tsx         ← Protection & routing
└── page.tsx          ← Chat interface

components/chat/
├── FloatingChatButton.tsx  ← The button
└── index.ts          ← Exports
```

### Modified Files
```
components/layout/Navbar.tsx         ← Removed chat link
components/tasks/TaskList.tsx        ← Added chat button
```

## How to Customize

### Change Button Position
**File:** `components/chat/FloatingChatButton.tsx` (line 7-8)
```typescript
// Current: bottom-right
className="fixed bottom-8 right-8 ..."

// Change to:
// bottom-left: "fixed bottom-8 left-8 ..."
// top-right: "fixed top-8 right-8 ..."
// etc.
```

### Change Button Color
**File:** `components/chat/FloatingChatButton.tsx` (line 8)
```typescript
// Current: purple gradient
"bg-gradient-to-br from-purple-600 to-purple-700"

// Change to:
// Blue: "bg-gradient-to-br from-blue-600 to-blue-700"
// Red: "bg-gradient-to-br from-red-600 to-red-700"
// Green: "bg-gradient-to-br from-green-600 to-green-700"
```

### Change Chat Background
**File:** `app/(chat)/modal/page.tsx` (line 131)
```typescript
// Current: slate gradient
<div className="min-h-screen bg-gradient-to-br from-slate-900 via-slate-800 to-slate-900">

// Change colors to any Tailwind color
```

## Backend Setup

To make the chatbot actually work, implement this in your backend:

```python
from fastapi import APIRouter, Depends
from pydantic import BaseModel

router = APIRouter(prefix="/api", tags=["chat"])

class ChatRequest(BaseModel):
    conversation_id: Optional[int] = None
    message: str

class ChatResponse(BaseModel):
    conversation_id: int
    response: str

@router.post("/chat")
async def chat(
    request: ChatRequest,
    current_user = Depends(get_current_user_from_header)
):
    # TODO: Implement chat logic
    # - Save conversation if new
    # - Process user message
    # - Generate AI response
    # - Return formatted response

    return ChatResponse(
        conversation_id=conversation_id,
        response="Hello! How can I help you manage your tasks?"
    )
```

## Testing

### 1. Start Frontend
```bash
cd frontend
npm run dev
```

### 2. Navigate to Tasks
```
http://localhost:3002/tasks
```

### 3. Look for Purple Button
- Should be visible in bottom-right corner
- Hover to see animation

### 4. Click Button
- Should navigate to `/chat`
- Should show full-screen chat interface
- Should NOT show navbar

### 5. Test Close Button
- Click X in header
- Should return to `/tasks`

## Troubleshooting

| Issue | Solution |
|-------|----------|
| Button not showing | Check you're on `/tasks` page, not just any page |
| Button blocked by other content | Adjust z-index in FloatingChatButton (add `z-50`) |
| Chat shows navbar | Verify `(chat)` route group has own layout |
| Messages not sending | Backend `/api/chat` endpoint not implemented |
| Auth redirect | Make sure you're logged in first |

## Architecture Overview

```
Next.js Route Groups (separates layouts):

(auth)/              →  No navbar, auth pages only
├── login/
└── register/

(dashboard)/         →  Shows navbar, main app
├── tasks/
├── tasks/new/
└── tasks/[id]/

(chat)/              →  No navbar, chat only ✨
└── modal/
    └── chat page
```

**Why separate route groups?**
- Each group can have its own layout
- Dashboard shows navbar to all pages
- Chat hides navbar for clean experience
- Auth pages are completely separate

## Key Features

✅ **Professional Design**
- Dark theme with gradients
- Smooth animations
- Responsive on all devices

✅ **User Friendly**
- One-click access to chat
- Easy close button
- Clear example prompts
- Timestamp on messages

✅ **Secure**
- Auth required
- JWT token verified
- User isolation

✅ **Extensible**
- Easy to customize colors
- Easy to change position
- Easy to add features

## Next Steps

1. **Implement Backend Chat Endpoint**
   - Create POST `/api/chat`
   - Connect to your AI service or NLP engine
   - Save conversations to database

2. **Add Task Context to Chat**
   - Pass current user's tasks to AI
   - Allow AI to suggest and create tasks
   - Show task context in chat

3. **Enhance UI**
   - Add quick action buttons
   - Show conversation history
   - Add typing indicators
   - Rich message formatting

4. **Integrate AI Service**
   - Connect to OpenAI, Anthropic, or local LLM
   - Add prompt engineering
   - Train on task management context

## Resources

- **Next.js Route Groups:** https://nextjs.org/docs/app/building-your-application/routing/route-groups
- **Tailwind CSS:** https://tailwindcss.com/docs
- **FastAPI:** https://fastapi.tiangolo.com/
- **Your Specs:** Check `specs/phase2-web/` for full requirements

---

**Status:** ✅ Frontend Ready | ⏳ Backend Pending
**Time to Implement:** ~2-3 hours for basic backend chat endpoint
