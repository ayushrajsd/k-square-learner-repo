
# ==========================================
# STAGE 1: BUILDER
# ==========================================
FROM python:3.12-slim-bookworm AS builder

WORKDIR /build

# Create virtual environment
RUN python -m venv /opt/venv

# Activate virtual environment through PATH
ENV PATH="/opt/venv/bin:$PATH"

# Copy dependency file
COPY requirements.txt .

# Install dependencies
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt


# ==========================================
# STAGE 2: PRODUCTION RUNTIME
# ==========================================
FROM python:3.12-slim-bookworm AS runtime

WORKDIR /app

# Python optimization
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PYTHONFAULTHANDLER=1 \
    PATH="/opt/venv/bin:$PATH"

# Create a dedicated non-root user and group
RUN groupadd --system --gid 10001 appgroup \
    && useradd --system \
       --uid 10001 \
       --gid 10001 \
       --home-dir /home/appuser \
       --create-home \
       --shell /usr/sbin/nologin \
       appuser

# Copy virtual environment from builder
COPY --from=builder /opt/venv /opt/venv

# Copy application with correct ownership
COPY --chown=10001:10001 app/ ./app/

# Run application as non-root user
USER 10001:10001

# Application port
EXPOSE 8000

# Health check using existing FastAPI endpoint
HEALTHCHECK --interval=30s \
    --timeout=5s \
    --start-period=20s \
    --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health', timeout=3)" || exit 1

# Start FastAPI application
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
