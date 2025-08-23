FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

# системні залежності (netcat для очікування БД)
RUN apt-get update -y && apt-get install -y --no-install-recommends netcat-traditional \
 && rm -rf /var/lib/apt/lists/*

# залежності Python
COPY requirements.txt /requirements.txt
RUN pip install -r /requirements.txt

# entrypoint (лежить у батьківській теці відносно /app)
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh
