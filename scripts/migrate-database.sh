#!/bin/bash

# Database Migration Script for Phase V Features
# Adds support for recurring tasks, reminders, and advanced features

set -e

echo "========================================="
echo "Phase V Database Migration"
echo "========================================="
echo ""

# Load environment variables
if [ -f .env ]; then
    export $(cat .env | grep -v '^#' | xargs)
fi

# Check if DATABASE_URL is set
if [ -z "$DATABASE_URL" ]; then
    echo "Error: DATABASE_URL not set"
    echo "Please set DATABASE_URL environment variable or create .env file"
    exit 1
fi

echo "Database URL: ${DATABASE_URL:0:30}..."
echo ""

# Create migration SQL
cat > /tmp/phase5_migration.sql << 'EOF'
-- Phase V Database Migration
-- Adds recurring tasks, reminders, priorities, tags, and advanced features

-- Add new columns to tasks table
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS priority VARCHAR(10) DEFAULT 'medium';
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS tags TEXT[];
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS due_date TIMESTAMP;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS reminder_date TIMESTAMP;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS reminder_sent BOOLEAN DEFAULT FALSE;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS is_recurring BOOLEAN DEFAULT FALSE;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS recurrence_pattern VARCHAR(20);
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS recurrence_interval INTEGER DEFAULT 1;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS parent_task_id INTEGER;
ALTER TABLE tasks ADD COLUMN IF NOT EXISTS search_vector tsvector;

-- Add indexes for performance
CREATE INDEX IF NOT EXISTS idx_tasks_priority ON tasks(priority);
CREATE INDEX IF NOT EXISTS idx_tasks_due_date ON tasks(due_date);
CREATE INDEX IF NOT EXISTS idx_tasks_reminder_date ON tasks(reminder_date);
CREATE INDEX IF NOT EXISTS idx_tasks_is_recurring ON tasks(is_recurring);
CREATE INDEX IF NOT EXISTS idx_tasks_tags ON tasks USING GIN(tags);
CREATE INDEX IF NOT EXISTS idx_tasks_search_vector ON tasks USING GIN(search_vector);
CREATE INDEX IF NOT EXISTS idx_tasks_parent_task_id ON tasks(parent_task_id);

-- Create function to update search vector
CREATE OR REPLACE FUNCTION tasks_search_vector_update() RETURNS trigger AS $$
BEGIN
    NEW.search_vector :=
        setweight(to_tsvector('english', COALESCE(NEW.title, '')), 'A') ||
        setweight(to_tsvector('english', COALESCE(NEW.description, '')), 'B');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for search vector
DROP TRIGGER IF EXISTS tasks_search_vector_trigger ON tasks;
CREATE TRIGGER tasks_search_vector_trigger
    BEFORE INSERT OR UPDATE ON tasks
    FOR EACH ROW
    EXECUTE FUNCTION tasks_search_vector_update();

-- Update existing rows with search vector
UPDATE tasks SET search_vector =
    setweight(to_tsvector('english', COALESCE(title, '')), 'A') ||
    setweight(to_tsvector('english', COALESCE(description, '')), 'B')
WHERE search_vector IS NULL;

-- Create notifications table
CREATE TABLE IF NOT EXISTS notifications (
    id SERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    task_id INTEGER REFERENCES tasks(id) ON DELETE CASCADE,
    type VARCHAR(20) NOT NULL,
    title VARCHAR(255) NOT NULL,
    message TEXT,
    read BOOLEAN DEFAULT FALSE,
    sent BOOLEAN DEFAULT FALSE,
    sent_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_task_id ON notifications(task_id);
CREATE INDEX IF NOT EXISTS idx_notifications_read ON notifications(read);
CREATE INDEX IF NOT EXISTS idx_notifications_sent ON notifications(sent);

-- Create audit_log table for event tracking
CREATE TABLE IF NOT EXISTS audit_log (
    id SERIAL PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    task_id INTEGER REFERENCES tasks(id) ON DELETE SET NULL,
    event_type VARCHAR(50) NOT NULL,
    event_data JSONB,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_audit_log_user_id ON audit_log(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_task_id ON audit_log(task_id);
CREATE INDEX IF NOT EXISTS idx_audit_log_event_type ON audit_log(event_type);
CREATE INDEX IF NOT EXISTS idx_audit_log_created_at ON audit_log(created_at);
CREATE INDEX IF NOT EXISTS idx_audit_log_event_data ON audit_log USING GIN(event_data);

-- Create Dapr state table
CREATE TABLE IF NOT EXISTS dapr_state (
    key VARCHAR(255) PRIMARY KEY,
    value JSONB NOT NULL,
    etag VARCHAR(50),
    metadata JSONB,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_dapr_state_updated_at ON dapr_state(updated_at);

-- Create Dapr metadata table
CREATE TABLE IF NOT EXISTS dapr_metadata (
    key VARCHAR(255) PRIMARY KEY,
    value TEXT NOT NULL
);

-- Add constraints
ALTER TABLE tasks ADD CONSTRAINT chk_priority
    CHECK (priority IN ('low', 'medium', 'high', 'urgent'));

ALTER TABLE tasks ADD CONSTRAINT chk_recurrence_pattern
    CHECK (recurrence_pattern IN ('daily', 'weekly', 'monthly', 'yearly') OR recurrence_pattern IS NULL);

-- Create view for active tasks with reminders
CREATE OR REPLACE VIEW tasks_with_pending_reminders AS
SELECT
    t.*,
    u.email,
    u.name as user_name
FROM tasks t
JOIN users u ON t.user_id = u.id
WHERE
    t.completed = FALSE
    AND t.reminder_date IS NOT NULL
    AND t.reminder_date <= CURRENT_TIMESTAMP
    AND t.reminder_sent = FALSE;

-- Create view for recurring tasks
CREATE OR REPLACE VIEW recurring_tasks AS
SELECT
    t.*,
    u.email,
    u.name as user_name
FROM tasks t
JOIN users u ON t.user_id = u.id
WHERE
    t.is_recurring = TRUE
    AND t.completed = TRUE;

-- Create function to get task statistics
CREATE OR REPLACE FUNCTION get_task_statistics(p_user_id UUID)
RETURNS TABLE (
    total_tasks BIGINT,
    completed_tasks BIGINT,
    pending_tasks BIGINT,
    overdue_tasks BIGINT,
    high_priority_tasks BIGINT,
    tasks_with_reminders BIGINT
) AS $$
BEGIN
    RETURN QUERY
    SELECT
        COUNT(*) as total_tasks,
        COUNT(*) FILTER (WHERE completed = TRUE) as completed_tasks,
        COUNT(*) FILTER (WHERE completed = FALSE) as pending_tasks,
        COUNT(*) FILTER (WHERE completed = FALSE AND due_date < CURRENT_TIMESTAMP) as overdue_tasks,
        COUNT(*) FILTER (WHERE priority = 'high' OR priority = 'urgent') as high_priority_tasks,
        COUNT(*) FILTER (WHERE reminder_date IS NOT NULL) as tasks_with_reminders
    FROM tasks
    WHERE user_id = p_user_id;
END;
$$ LANGUAGE plpgsql;

-- Insert sample data for testing (optional)
-- Uncomment if you want sample data
/*
INSERT INTO tasks (user_id, title, description, priority, tags, due_date, is_recurring, recurrence_pattern)
SELECT
    id,
    'Sample Recurring Task',
    'This is a sample recurring task',
    'medium',
    ARRAY['sample', 'recurring'],
    CURRENT_TIMESTAMP + INTERVAL '7 days',
    TRUE,
    'weekly'
FROM users
LIMIT 1
ON CONFLICT DO NOTHING;
*/

-- Migration complete
SELECT 'Phase V migration completed successfully!' as status;

EOF

echo "Running migration..."
echo ""

# Run migration using psql
if command -v psql &> /dev/null; then
    psql "$DATABASE_URL" -f /tmp/phase5_migration.sql
else
    echo "Error: psql not found. Please install PostgreSQL client."
    echo "Alternatively, run the migration SQL manually:"
    echo ""
    cat /tmp/phase5_migration.sql
    exit 1
fi

echo ""
echo "========================================="
echo "Migration completed successfully!"
echo "========================================="
echo ""
echo "New features added:"
echo "  ✓ Task priorities (low, medium, high, urgent)"
echo "  ✓ Task tags (array of strings)"
echo "  ✓ Due dates and reminders"
echo "  ✓ Recurring tasks support"
echo "  ✓ Full-text search"
echo "  ✓ Notifications table"
echo "  ✓ Audit log table"
echo "  ✓ Dapr state management tables"
echo ""
echo "Next steps:"
echo "  1. Update backend models to use new fields"
echo "  2. Implement recurring task logic"
echo "  3. Implement reminder notifications"
echo "  4. Add search functionality"
echo ""

# Cleanup
rm /tmp/phase5_migration.sql
