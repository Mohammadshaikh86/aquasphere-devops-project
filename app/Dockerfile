FROM python:3.12-slim

WORKDIR /app

# Install dependencies first (better Docker layer caching)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app.py .

# Run as a non-root user (basic security hardening)
RUN useradd --create-home appuser
USER appuser

EXPOSE 5000

ENV PORT=5000

# Gunicorn = production WSGI server, 2 worker processes
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "app:app"]
