FROM python:3.12-slim

WORKDIR /app

# Eerst alleen requirements kopiëren -> betere layer-caching bij codewijzigingen
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENV PORT=5051
EXPOSE 5051

CMD ["python", "app.py"]
