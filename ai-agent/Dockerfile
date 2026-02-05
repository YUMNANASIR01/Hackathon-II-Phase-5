# ai-agent/Dockerfile
FROM python:3.13-slim

WORKDIR /app

# Copy all necessary files for package installation
COPY pyproject.toml README.md ./
COPY backend ./backend

RUN pip install --no-cache-dir .

# Copy remaining application code
COPY . .

# Set Python path
ENV PYTHONPATH=/app

# Create non-root user
RUN useradd -m -u 1001 agentuser && chown -R agentuser:agentuser /app
USER agentuser

# Expose port 8001
EXPOSE 8001

# Run the application
CMD ["python", "main.py"]