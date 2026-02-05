"""
Notification Service - Consumes reminder events and sends notifications
Integrates with Dapr for Pub/Sub and State Management
"""

from fastapi import FastAPI, Request
from pydantic import BaseModel
from datetime import datetime
from typing import Optional, Dict, Any
import httpx
import logging
import os

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

app = FastAPI(title="Notification Service", version="1.0.0")

# Configuration
DAPR_HTTP_PORT = os.getenv("DAPR_HTTP_PORT", "3500")
DAPR_URL = f"http://localhost:{DAPR_HTTP_PORT}"
PUBSUB_NAME = os.getenv("PUBSUB_NAME", "kafka-pubsub")
REMINDER_TOPIC = os.getenv("REMINDER_TOPIC", "reminders")

# Models
class ReminderEvent(BaseModel):
    task_id: int
    title: str
    due_at: datetime
    remind_at: datetime
    user_id: str
    notification_type: str = "email"  # email, push, sms

class NotificationStatus(BaseModel):
    notification_id: str
    task_id: int
    user_id: str
    status: str  # sent, failed, pending
    sent_at: Optional[datetime] = None
    error: Optional[str] = None


# Dapr Pub/Sub subscription endpoint
@app.get("/dapr/subscribe")
async def subscribe():
    """
    Dapr calls this endpoint to discover subscriptions
    """
    subscriptions = [
        {
            "pubsubname": PUBSUB_NAME,
            "topic": REMINDER_TOPIC,
            "route": "/reminders"
        }
    ]
    logger.info(f"Subscriptions registered: {subscriptions}")
    return subscriptions


@app.post("/reminders")
async def handle_reminder(request: Request):
    """
    Handle reminder events from Kafka via Dapr Pub/Sub
    """
    try:
        # Parse Dapr CloudEvent
        event = await request.json()
        logger.info(f"Received reminder event: {event}")

        # Extract data from CloudEvent
        data = event.get("data", {})
        reminder = ReminderEvent(**data)

        # Process reminder
        await send_notification(reminder)

        # Return success to Dapr
        return {"status": "SUCCESS"}

    except Exception as e:
        logger.error(f"Error processing reminder: {str(e)}")
        # Return DROP to prevent retry (or RETRY to retry)
        return {"status": "DROP"}


async def send_notification(reminder: ReminderEvent):
    """
    Send notification to user
    In production, integrate with email service, push notification service, etc.
    """
    logger.info(f"Sending notification for task {reminder.task_id} to user {reminder.user_id}")

    notification_id = f"notif-{reminder.task_id}-{int(datetime.now().timestamp())}"

    try:
        # Simulate sending notification
        # In production: integrate with SendGrid, Twilio, Firebase, etc.
        notification_message = f"""
        Reminder: {reminder.title}
        Due at: {reminder.due_at}
        Task ID: {reminder.task_id}
        """

        logger.info(f"Notification sent: {notification_message}")

        # Store notification status in Dapr state store
        status = NotificationStatus(
            notification_id=notification_id,
            task_id=reminder.task_id,
            user_id=reminder.user_id,
            status="sent",
            sent_at=datetime.now()
        )

        await save_notification_status(status)

        # Publish notification sent event
        await publish_notification_event(reminder.task_id, reminder.user_id, "sent")

    except Exception as e:
        logger.error(f"Failed to send notification: {str(e)}")

        # Store failure status
        status = NotificationStatus(
            notification_id=notification_id,
            task_id=reminder.task_id,
            user_id=reminder.user_id,
            status="failed",
            error=str(e)
        )

        await save_notification_status(status)


async def save_notification_status(status: NotificationStatus):
    """
    Save notification status to Dapr state store
    """
    async with httpx.AsyncClient() as client:
        state_url = f"{DAPR_URL}/v1.0/state/statestore"
        state_data = [
            {
                "key": f"notification-{status.notification_id}",
                "value": status.dict()
            }
        ]

        response = await client.post(state_url, json=state_data)
        response.raise_for_status()
        logger.info(f"Notification status saved: {status.notification_id}")


async def publish_notification_event(task_id: int, user_id: str, status: str):
    """
    Publish notification event to Kafka via Dapr
    """
    async with httpx.AsyncClient() as client:
        publish_url = f"{DAPR_URL}/v1.0/publish/{PUBSUB_NAME}/task-updates"
        event_data = {
            "event_type": "notification_sent",
            "task_id": task_id,
            "user_id": user_id,
            "status": status,
            "timestamp": datetime.now().isoformat()
        }

        response = await client.post(publish_url, json=event_data)
        response.raise_for_status()
        logger.info(f"Notification event published for task {task_id}")


# Cron binding endpoint for periodic reminder checks
@app.post("/reminder-check")
async def reminder_check(request: Request):
    """
    Triggered by Dapr cron binding to check for due reminders
    """
    try:
        logger.info("Running periodic reminder check...")

        # Query database for tasks with due reminders
        # This would typically query the database directly or via backend API
        # For now, this is a placeholder

        # In production:
        # 1. Query tasks with remind_at <= now() and reminder_sent = false
        # 2. For each task, publish reminder event to Kafka
        # 3. Mark reminder as sent in database

        return {"status": "SUCCESS"}

    except Exception as e:
        logger.error(f"Error in reminder check: {str(e)}")
        return {"status": "RETRY"}


@app.get("/health")
async def health_check():
    """Health check endpoint"""
    return {
        "status": "healthy",
        "service": "notification-service",
        "timestamp": datetime.now().isoformat()
    }


@app.get("/metrics")
async def metrics():
    """
    Prometheus metrics endpoint
    In production, use prometheus_client library
    """
    return {
        "notifications_sent_total": 0,
        "notifications_failed_total": 0,
        "notifications_pending_total": 0
    }


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8002)
