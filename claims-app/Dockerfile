# Day 1 start: this works on a laptop, but it is not ready for production.
# Today's task is to find what is wrong with it and fix it.
FROM python:3.12

WORKDIR /app
COPY . .
RUN pip install -r requirements.txt

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
