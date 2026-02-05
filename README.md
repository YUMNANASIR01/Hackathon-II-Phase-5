# Cloud Native AI-Powered Todo Chatbot

Welcome to the Cloud Native AI-Powered Todo Chatbot! This application combines natural language processing with task management to create an intuitive way to manage your todos through conversation, deployed on a local Kubernetes cluster with AI-assisted operations.

## 🚀 Features

- **Natural Language Processing**: Interact with your todo list using natural language
- **AI-Powered Assistant**: Intelligent task management through OpenAI GPT models
- **Conversation History**: Persistent chat sessions with context
- **Full Task Management**: Create, read, update, and delete tasks via chat
- **Secure Authentication**: JWT-based user authentication
- **Responsive UI**: Modern frontend with Next.js and Tailwind CSS
- **Kubernetes Deployment**: Containerized application with Helm charts and AI-assisted operations

## 🛠️ Tech Stack

- **Frontend**: Next.js 16+, React, TypeScript, Tailwind CSS
- **Backend**: Python, FastAPI, SQLModel
- **Database**: PostgreSQL (with SQLite for development)
- **AI Framework**: OpenAI Assistant API
- **Authentication**: Custom JWT-based auth
- **MCP Server**: Model Context Protocol server for tool integration
- **Containerization**: Docker with AI-assisted containerization (Gordon)
- **Orchestration**: Kubernetes with Helm charts
- **AI Operations**: kubectl-ai and Kagent for intelligent Kubernetes management

## 🏗️ Architecture

```
┌─────────────────┐     ┌──────────────────────────────────────────────┐     ┌─────────────────┐
│                 │     │               FastAPI Server                 │     │                 │
│                 │     │  ┌────────────────────────────────────────┐  │     │    Neon DB      │
│  ChatKit UI     │────▶│  │           Chat Endpoint              │  │     │  (PostgreSQL)   │
│  (Frontend)     │     │  │  POST /api/{user_id}/chat           │  │     │                 │
│                 │     │  └───────────────┬────────────────────────┘  │     │  - tasks        │
│                 │     │                  │                           │     │  - conversations│
│                 │     │                  ▼                           │     │  - messages     │
│                 │     │  ┌────────────────────────────────────────┐  │     │                 │
│                 │◀────│  │        OpenAI Agents SDK             │  │     │                 │
│                 │     │  │        (Agent + Assistant)           │  │     │                 │
│                 │     │  └───────────────┬────────────────────────┘  │     │                 │
│                 │     │                  │                           │     │                 │
│                 │     │                  ▼                           │     │                 │
│                 │     │  ┌────────────────────────────────────────┐  │────▶│                 │
│                 │     │  │           MCP Server                 │  │     │                 │
│                 │     │  │  (MCP Tools for Task Operations)     │  │◀────│                 │
│                 │     │  └────────────────────────────────────────┘  │     │                 │
└─────────────────┘     └──────────────────────────────────────────────┘     └─────────────────┘
```

## 📋 Database Models

### Task
- `id`: Integer (Primary Key)
- `user_id`: UUID (Foreign Key)
- `title`: String
- `description`: String (Optional)
- `completed`: Boolean (Default: False)
- `created_at`: DateTime
- `updated_at`: DateTime

### Conversation
- `id`: Integer (Primary Key)
- `user_id`: UUID (Foreign Key)
- `created_at`: DateTime
- `updated_at`: DateTime

### Message
- `id`: Integer (Primary Key)
- `user_id`: UUID (Foreign Key)
- `conversation_id`: Integer (Foreign Key)
- `role`: String ("user" or "assistant")
- `content`: String
- `created_at`: DateTime

## 🚀 Getting Started

### Prerequisites

- Python 3.13+
- Node.js 18+
- Poetry (for Python dependency management)
- npm or yarn (for frontend)
- Docker Desktop or Minikube
- kubectl
- Helm

### Backend Setup

1. **Install Python dependencies:**
   ```bash
   poetry install
   ```

2. **Set up environment variables:**
   Create a `.env` file in the backend directory with:
   ```env
   DATABASE_URL=sqlite:///tasks.db  # or your PostgreSQL connection string
   OPENAI_API_KEY=your_openai_api_key_here
   SECRET_KEY=your_secret_key_here
   ALGORITHM=HS256
   ACCESS_TOKEN_EXPIRE_MINUTES=30
   ```

3. **Run the backend server:**
   ```bash
   poetry run python main.py
   ```

### Frontend Setup

1. **Navigate to the frontend directory:**
   ```bash
   cd frontend
   ```

2. **Install dependencies:**
   ```bash
   npm install
   ```

3. **Set up environment variables:**
   Create a `.env.local` file in the frontend directory with:
   ```env
   NEXT_PUBLIC_API_BASE_URL=http://localhost:8000
   NEXT_PUBLIC_OPENAI_DOMAIN_KEY=your_domain_key_here  # Required for ChatKit
   ```

4. **Run the development server:**
   ```bash
   npm run dev
   ```

### OpenAI ChatKit Setup

Before deploying your chatbot frontend, you must configure OpenAI's domain allowlist for security:

1. Deploy your frontend first to get a production URL:
   - Vercel: `https://your-app.vercel.app`
   - GitHub Pages: `https://username.github.io/repo-name`
   - Custom domain: `https://yourdomain.com`

2. Add your domain to OpenAI's allowlist:
   - Navigate to: https://platform.openai.com/settings/organization/security/domain-allowlist
   - Click "Add domain"
   - Enter your frontend URL (without trailing slash)
   - Save changes

3. Get your ChatKit domain key:
   - After adding the domain, OpenAI will provide a domain key
   - Add it to your frontend environment variables as `NEXT_PUBLIC_OPENAI_DOMAIN_KEY`

## 🤖 Natural Language Commands

The chatbot understands various commands for task management:

| User Says | Agent Action |
|-----------|--------------|
| "Add a task to buy groceries" | Creates a new task with title "buy groceries" |
| "Show me all my tasks" | Lists all tasks |
| "What's pending?" | Lists pending tasks |
| "Mark task 3 as complete" | Marks task with ID 3 as complete |
| "Delete the meeting task" | Deletes the specified task |
| "Change task 1 to 'Call mom tonight'" | Updates task title |
| "I need to remember to pay bills" | Creates a new task with title "pay bills" |
| "What have I completed?" | Lists completed tasks |

## 🛠️ API Endpoints

### Chat Endpoint
- **POST** `/api/{user_id}/chat`
- **Headers**: Authorization Bearer token
- **Request Body**:
  ```json
  {
    "conversation_id": 123, // Optional, creates new if not provided
    "message": "Your message here"
  }
  ```
- **Response**:
  ```json
  {
    "conversation_id": 123,
    "response": "AI response here",
    "tool_calls": [] // Array of tools called by the AI
  }
  ```

### Authentication Endpoints
- `POST /api/auth/signup` - User registration
- `POST /api/auth/signin` - User login
- `GET /api/auth/me` - Get current user info
- `POST /api/auth/signout` - User logout

### Task Endpoints
- `POST /api/tasks/` - Create task
- `GET /api/tasks/` - List tasks
- `GET /api/tasks/{task_id}` - Get specific task
- `PUT /api/tasks/{task_id}` - Update task
- `DELETE /api/tasks/{task_id}` - Delete task
- `PATCH /api/tasks/{task_id}/complete` - Mark task as complete

## 🧪 Running Tests

To run the test suite:
```bash
poetry run pytest
```

## 🚀 Deployment

### Phase IV: Local Kubernetes Deployment

This project includes a complete Kubernetes deployment setup with AI-assisted operations:

#### Containerization with Gordon (Docker AI Agent)
- Automated Dockerfile generation and optimization
- Multi-stage build optimization
- Security scanning and dependency analysis
- Multi-platform support

#### Helm Chart Deployment
- Complete Helm chart with all application components
- Configurable deployments for frontend, backend, and AI agent
- Secret and ConfigMap management
- Custom values support for different environments

#### AI-Assisted Kubernetes Operations
- **kubectl-ai**: Natural language Kubernetes commands
- **Kagent**: Intelligent Kubernetes operations and monitoring
- Automated scaling and self-healing capabilities
- Performance analysis and optimization recommendations

#### Local Deployment Steps
1. **Start Minikube**:
   ```bash
   minikube start
   ```

2. **Build and Load Docker Images**:
   ```bash
   # Backend
   docker build -t todo-backend:v1 -f backend/Dockerfile .
   minikube image load todo-backend:v1

   # Frontend
   docker build -t todo-frontend:v1 -f frontend/Dockerfile .
   minikube image load todo-frontend:v1

   # AI Agent
   docker build -t todo-agent:v5 -f ai-agent/Dockerfile .
   minikube image load todo-agent:v5
   ```

3. **Deploy with Helm**:
   ```bash
   cd k8s/helm/todo-app
   helm install todo-app .
   ```

4. **Access the Application**:
   ```bash
   # Get the frontend service URL
   minikube service todo-frontend --url
   ```

### Backend (FastAPI)
Deploy to platforms like:
- Railway
- Heroku
- AWS
- Google Cloud
- Kubernetes (via Helm charts)

### Frontend (Next.js)
Deploy to:
- Vercel (recommended)
- Netlify
- AWS Amplify
- Kubernetes (via Helm charts)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add some amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🆘 Support

If you have any questions or issues, please open an issue in the repository.

## 📚 Phase Documentation

- **Phase I**: Console-based Todo Application
- **Phase II**: Web-based Todo Application
- **Phase III**: AI-Powered Todo Chatbot
- **Phase IV**: Local Kubernetes Deployment with AI-Assisted Operations
  - Complete Kubernetes deployment guide available in [PHASE4_README.md](PHASE4_README.md)
- **Phase V**: Advanced Cloud Deployment with Kafka and Dapr
  - Advanced features (Recurring Tasks, Due Dates, Reminders, Priorities, Tags)
  - Event-driven architecture with Kafka
  - Dapr integration (Pub/Sub, State, Jobs API, Secrets)
  - Cloud deployment (Azure AKS, Google GKE, Oracle OKE)
  - CI/CD with GitHub Actions
  - Complete guide available in [PHASE5_README.md](PHASE5_README.md)