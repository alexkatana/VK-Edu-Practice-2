FROM python:3.13-slim

WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app.py schema.sql questions.json ./
COPY documents/ ./documents/

USER 10001:10001
EXPOSE 8080
