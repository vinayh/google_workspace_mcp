FROM docker.io/library/python:3.11-slim

WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Install uv for faster dependency management
RUN pip install --no-cache-dir uv

COPY pyproject.toml uv.lock README.md LICENSE main.py fastmcp_server.py ./
COPY auth/ auth/
COPY core/ core/
COPY gappsscript/ gappsscript/
COPY gcalendar/ gcalendar/
COPY gchat/ gchat/
COPY gcontacts/ gcontacts/
COPY gdocs/ gdocs/
COPY gdrive/ gdrive/
COPY gforms/ gforms/
COPY gmail/ gmail/
COPY gsearch/ gsearch/
COPY gsheets/ gsheets/
COPY gslides/ gslides/
COPY gtasks/ gtasks/
COPY skills/ skills/

# Install Python dependencies using uv sync
RUN uv sync --frozen --no-dev --extra disk

# Create non-root user for security
RUN useradd --create-home --shell /bin/bash app

# Give read and write access to the store_creds volume
RUN mkdir -p /app/store_creds \
    && chown -R app:app /app/store_creds \
    && chmod 700 /app/store_creds

USER app

# Expose port (use default of 80 if PORT not set — this deployment standardizes on :80)
EXPOSE 80
# Expose additional port if PORT environment variable is set to a different value
ARG PORT
EXPOSE ${PORT:-80}

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD sh -c 'curl -f http://localhost:${PORT:-80}/health || exit 1'

# Set environment variables for Python startup args
ENV TOOL_TIER="core"
ENV TOOLS=""

# Use entrypoint for the base command and CMD for args
ENTRYPOINT ["/bin/sh", "-c"]
CMD ["exec /app/.venv/bin/python main.py --transport streamable-http --single-user ${TOOL_TIER:+--tool-tier \"$TOOL_TIER\"} ${TOOLS:+--tools $TOOLS}"]
