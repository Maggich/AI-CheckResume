FROM python:3.11-slim

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

# --- system deps (ВАЖНО для ollama) ---
RUN apt-get update && apt-get install -y \
    curl \
    bash \
    ca-certificates \
    zstd \
    && rm -rf /var/lib/apt/lists/*

# --- install ollama ---
RUN curl -fsSL https://ollama.com/install.sh | sh

# --- python deps ---
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# --- app ---
COPY app ./app
RUN mkdir -p uploads

# --- startup script ---
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 8000 11434

CMD ["/start.sh"]