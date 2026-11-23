FROM python:3.12-slim

RUN useradd --system --no-create-home elo

WORKDIR /app
COPY app.py /app/app.py

ENV PORT=8081
ENV ELO_K=32

USER elo
EXPOSE 8081

CMD ["python3", "/app/app.py"]
