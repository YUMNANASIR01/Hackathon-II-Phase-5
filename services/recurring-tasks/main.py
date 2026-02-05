"""
Recurring Task Service - Handles automatic generation of recurring tasks
Integrates with Dapr for Pub/Sub and State Management
"""

from fastapi import FastAPI, Request
from pydantic import BaseModel
from datetime import datetime, timedelta
from typing import Optional, List
import httpx
import logging
import os

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Recurring Task Service", version="1.0.0")

# Configuration
DAPR_HTTP_PORT = os.getenv("DAPR_HTTP_PORT", "3500")
DAPR_URL = f"http://localhost:{DAPR_HTTP_PORT}"
PUBSUB_NAME = os.getenv("PUBSUB_NAME", "kafka-pubsub")
TASK_EVENTS_TOPIC = os.getenv("TASK_EVENTS_TOPIC", "task-events")
RECURRING_TASKS_TOPIC = os.getenv("RECURRING_TASKS_TOPIC", "recurring-tasks")

# Models
class TaskCompletedEvent(BaseModel):
    event_type: str
    task_id: int
    user_id: str
    title: str
    completed_at: datetime
    is_recurring: bool
    recurrence_pattern: Optional[str] = None  # daily, weekly, monthly
    recurrence_interval: Optional[int] = 1

class RecurringTaskConfig(BaseModel):
    task_id: int
    user_id: str
    title: str
    description: Optional[str] = None
    pattern: str  # daily, weekly, monthly, yearly
    interval: int = 1
    next_occurrence: datetime
    last_generated: Optional[datetime] = None


# Dapr Pub/Sub subscription
@app.get("/dapr/subscribe")
async def subscribe():
    """
    Register subscriptions with Dapr
    """
    subscriptions = [
        {
            "pubsubname": PUBSUB_NAME,
            "topic": TASK_EVENTS_TOPIC,
            "route": "/task-events"
        }
    ]
    logger.info(f"Subscriptions registered: {subscriptions}")
    return subscriptions


@app.post("/task-events")
async def handle_task_event(request: Request):
    """
    Handle task events from Kafka via Dapr
    """
    try:
        event = await request.json()
        logger.info(f"Received task event: {event}")

        data = event.get("data", {})
        event_type = data.get("event_type")

        # Only process completed events for recurring tasks
        if event_type == "completed":
            task_event = TaskCompletedEvent(**data)

            if task_event.is_recurring:
                await generate_next_occurrence(task_event)

        return {"status": "SUCCESS"}

    except Exception as e:
        logger.error(f"Error processing task event: {str(e)}")
        return {"status": "DROP"}


async def generate_next_occurrence(task_event: TaskCompletedEvent):
    """
    Generate the next occurrence of a recurring task
    """
    logger.info(f"Generating next occurrence for task {task_event.task_id}")

    try:
        # Calculate next occurrence date
        next_date = calculate_next_occurrence(
            task_event.completed_at,
            task_event.recurrence_pattern,
            task_event.recurrence_interval
        )

        # Create new task via backend API
        new_task = {
            "title": task_event.title,
            "completed": False,
            "is_recurring": True,
            "recurrence_pattern": task_event.recurrence_pattern,
            "recurrence_interval": task_event.recurrence_interval,
            "due_date": next_date.isoformat() if next_date else None,
            "parent_task_id": task_event.task_id
        }

        # Invoke backend service via Dapr service invocation
        await create_task_via_dapr(task_event.user_id, new_task)

        # Publish recurring task generated event
        await publish_recurring_task_event(task_event.task_id, task_event.user_id, next_date)

        logger.info(f"Next occurrence generated for task {task_event.task_id}")

    except Exception as e:
        logger.error(f"Failed to generate next occurrence: {str(e)}")


def calculate_next_occurrence(
    completed_at: datetime,
    pattern: str,
    interval: int
) -> Optional[datetime]:
    """
    Calculate the next occurrence date based on recurrence pattern
    """
    if pattern == "daily":
        return completed_at + timedelta(days=interval)
    elif pattern == "weekly":
        return completed_at + timedelta(weeks=interval)
    elif pattern == "monthly":
        # Approximate month as 30 days
        return completed_at + timedelta(days=30 * interval)
    elif pattern == "yearly":
        return completed_at + timedelta(days=365 * interval)
    else:
        logger.warning(f"Unknown recurrence pattern: {pattern}")
        return None


async def create_task_via_dapr(user_id: str, task_data: dict):
    """
    Create a new task by invoking backend service via Dapr
    """
    async with httpx.AsyncClient() as client:
        # Dapr service invocation URL
        invoke_url = f"{DAPR_URL}/v1.0/invoke/backend-service/method/api/tasks/"

        headers = {
            "Content-Type": "application/json",
            "Authorization": f"Bearer {user_id}"  # Simplified auth
        }

        response = await client.post(invoke_url, json=task_data, headers=headers)
        response.raise_for_status()

        logger.info(f"New recurring task created: {response.json()}")
        return response.json()


async def publish_recurring_task_event(task_id: int, user_id: str, next_date: datetime):
    """
    Publish recurring task generated event
    """
    async with httpx.AsyncClient() as client:
        publish_url = f"{DAPR_URL}/v1.0/publish/{PUBSUB_NAME}/{RECURRING_TASKS_TOPIC}"

        event_data = {
            "event_type": "recurring_task_generated",
            "original_task_id": task_id,
            "user_id": user_id,
            "next_occurrence": next_date.isoformat() if next_date else None,
            "timestamp": datetime.now().isoformat()
        }

        response = await client.post(publish_url, json=event_data)
        response.raise_for_status()

        logger.info(f"Recurring task event published for task {task_id}")


# Cron binding endpoint for periodic checks
@app.post("/recurring-task-check")
async def recurring_task_check(request: Request):
    """
    Triggered by Dapr cron binding to check for recurring tasks that need generation
    """
    try:
        logger.info("Running periodic recurring task check...")

        # In production:
        # 1. Query database for recurring tasks that are due
        # 2. Generate next occurrences
        # 3. Update last_generated timestamp

        return {"status": "SUCCESS"}

    except Exception as e:
        logger.error(f"Error in recurring task check: {str(e)}")
        return {"status": "RETRY"}


@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "service": "recurring-task-service",
        "timestamp": datetime.now().isoformat()
    }


@app.get("/metrics")
async def metrics():
    """Prometheus metrics endpoint"""
    return {
        "recurring_tasks_generated_total": 0,
        "recurring_tasks_failed_total": 0
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8003)
