# Docker evidence

Run at 2026-11-25T23:59:59.4270338+03:00


## docker compose -f docker-compose.yml up -d --build --wait --wait-timeout 300

~~~text
#1 [internal] load local bake definitions
#1 reading from stdin 441B 0.0s done
#1 DONE 0.0s

#2 [internal] load build definition from Dockerfile
#2 transferring dockerfile: 280B done
#2 DONE 0.0s

#3 [internal] load metadata for docker.io/library/python:3.13-slim
#3 DONE 2.3s

#4 [internal] load .dockerignore
#4 transferring context: 134B 0.0s done
#4 DONE 0.0s

#5 [internal] load build context
#5 transferring context: 442B done
#5 DONE 0.0s

#6 [1/6] FROM docker.io/library/python:3.13-slim@sha256:7249d5587b78209a006dc4a3b5340678f84ea729239193aa559962cd8c1fce50
#6 resolve docker.io/library/python:3.13-slim@sha256:7249d5587b78209a006dc4a3b5340678f84ea729239193aa559962cd8c1fce50 0.1s done
#6 DONE 0.1s

#7 [3/6] COPY requirements.txt .
#7 CACHED

#8 [4/6] RUN pip install --no-cache-dir -r requirements.txt
#8 CACHED

#9 [2/6] WORKDIR /app
#9 CACHED

#10 [5/6] COPY app.py schema.sql questions.json ./
#10 CACHED

#11 [6/6] COPY documents/ ./documents/
#11 CACHED

#12 exporting to image
#12 exporting layers
#12 exporting layers done
#12 exporting manifest sha256:f40f63c3b345a8febebada5eca40d31e64a310a6316ab57cb135198aa7960ef3 done
#12 exporting config sha256:070a82b758fb0d856a46dca12e43c98866424a3f91f8b2e9a3e9421be40c3d9d done
#12 exporting attestation manifest sha256:ae8c12de18618c79616a90d73a5f0e0316dab886b8853b3014ba3d487b260eb8 0.1s done
#12 exporting manifest list sha256:5cd9efc268485ac853effc9ceb5874d6825261232d13f3f779ed5cc6c2394a90 0.0s done
#12 naming to docker.io/library/p2-rag-v3-rag:latest
#12 naming to docker.io/library/p2-rag-v3-rag:latest done
#12 unpacking to docker.io/library/p2-rag-v3-rag:latest 0.0s done
#12 DONE 0.2s

#13 resolving provenance for metadata file
#13 DONE 0.0s
 rag  Built
 Container p2-rag-v3-db-1  Running
 Container p2-rag-v3-rag-1  Recreate
 Container p2-rag-v3-rag-1  Recreated
 Container p2-rag-v3-db-1  Waiting
 Container p2-rag-v3-db-1  Healthy
 Container p2-rag-v3-rag-1  Starting
 Container p2-rag-v3-rag-1  Started
 Container p2-rag-v3-db-1  Waiting
 Container p2-rag-v3-rag-1  Waiting
 Container p2-rag-v3-db-1  Healthy
 Container p2-rag-v3-rag-1  Healthy
~~~

Exit code: 0

## docker compose -f docker-compose.yml ps -a

~~~text
NAME              IMAGE                                   COMMAND                  SERVICE   CREATED         STATUS                   PORTS
p2-rag-v3-db-1    pgvector/pgvector:0.8.7-pg17-bookworm   "docker-entrypoint.s…"   db        3 minutes ago   Up 3 minutes (healthy)   5432/tcp
p2-rag-v3-rag-1   p2-rag-v3-rag                           "python app.py serve"    rag       7 seconds ago   Up 6 seconds (healthy)   127.0.0.1:55373->8080/tcp
~~~

Exit code: 0

## docker ps --filter label=com.docker.compose.project=p2-rag-v3

~~~text
CONTAINER ID   IMAGE                                   COMMAND                  CREATED         STATUS                   PORTS                       NAMES
63e559cb434a   p2-rag-v3-rag                           "python app.py serve"    7 seconds ago   Up 6 seconds (healthy)   127.0.0.1:55373->8080/tcp   p2-rag-v3-rag-1
febbabaa5bd1   pgvector/pgvector:0.8.7-pg17-bookworm   "docker-entrypoint.s…"   3 minutes ago   Up 3 minutes (healthy)   5432/tcp                    p2-rag-v3-db-1
~~~

Exit code: 0

## docker compose -f docker-compose.yml exec -T db psql -U rag -d rag -c SELECT source, count(*) FROM chunks GROUP BY source ORDER BY source; SELECT indexname FROM pg_indexes WHERE tablename = 'chunks' ORDER BY indexname;

~~~text
         source         | count 
------------------------+-------
 backups.docx           |     2
 business-travel.docx   |     2
 file-sharing.pdf       |     1
 incident-response.docx |     2
 it-equipment.docx      |     2
 visitor-access.docx    |     2
(6 rows)

               indexname                
----------------------------------------
 chunks_embedding_hnsw
 chunks_pkey
 chunks_search_gin
 chunks_source_location_part_number_key
(4 rows)

~~~

Exit code: 0

## HTTP health and answer

http://127.0.0.1:55373

~~~json
{
    "answer":  {
                   "answer":  "SEC-04: External file sharing SEC-04 requires AES-256 as the file encryption algorithm. [1]",
                   "mode":  "extractive",
                   "sources":  [
                                   {
                                       "id":  1,
                                       "document":  "file-sharing.pdf",
                                       "location":  "Страница 1",
                                       "text":  "SEC-04: External file sharing SEC-04 requires AES-256 as the file encryption algorithm. Use the approved file transfer portal and send the passphrase separately."
                                   }
                               ]
               },
    "health":  {
                   "status":  "ok",
                   "chunks":  11,
                   "embedding":  "hashed-trigrams"
               }
}
~~~

## docker compose -f docker-compose.yml exec -T rag python app.py evaluate

~~~text
{
  "vector": {
    "recall_at_3": 1.0,
    "mrr_at_3": 1.0,
    "answer_checks_passed": 7,
    "questions": 7,
    "details": [
      {
        "question": "За сколько рабочих дней подать заявку на ноутбук?",
        "expected": "it-equipment.docx",
        "top3": [
          "it-equipment.docx",
          "business-travel.docx",
          "it-equipment.docx"
        ],
        "rank": 1,
        "answer": "Заявку на ноутбук нужно подать минимум за три рабочих дня до даты выдачи. [1]",
        "answer_ok": true
      },
      {
        "question": "Как оформить гостевой пропуск VIS-17?",
        "expected": "visitor-access.docx",
        "top3": [
          "visitor-access.docx",
          "visitor-access.docx",
          "backups.docx"
        ],
        "rank": 1,
        "answer": "Чтобы оформить гостевой пропуск, заполни форму VIS-17 и отправь ее в бюро пропусков до 16:00 предыдущего дня. [1]",
        "answer_ok": true
      },
      {
        "question": "Какой лимит оплаты гостиницы в командировке?",
        "expected": "business-travel.docx",
        "top3": [
          "business-travel.docx",
          "backups.docx",
          "visitor-access.docx"
        ],
        "rank": 1,
        "answer": "Лимит оплаты гостиницы в командировке составляет 6500 рублей за ночь. [1]",
        "answer_ok": true
      },
      {
        "question": "Куда сообщить о недоступности сервиса?",
        "expected": "incident-response.docx",
        "top3": [
          "incident-response.docx",
          "visitor-access.docx",
          "business-travel.docx"
        ],
        "rank": 1,
        "answer": "О недоступности сервиса сообщают дежурному инженеру в канале incident-desk. [1]",
        "answer_ok": true
      },
      {
        "question": "Сколько суток хранится ночная копия?",
        "expected": "backups.docx",
        "top3": [
          "backups.docx",
          "business-travel.docx",
          "incident-response.docx"
        ],
        "rank": 1,
        "answer": "Ночная копия хранится 14 суток в отдельном хранилище. [1]",
        "answer_ok": true
      },
      {
        "question": "What file encryption algorithm does SEC-04 require?",
        "expected": "file-sharing.pdf",
        "top3": [
          "file-sharing.pdf",
          "business-travel.docx",
          "incident-response.docx"
        ],
        "rank": 1,
        "answer": "SEC-04: External file sharing SEC-04 requires AES-256 as the file encryption algorithm. [1]",
        "answer_ok": true
      },
      {
        "question": "Какая парковка предусмотрена для электросамокатов?",
        "expected": null,
        "top3": [
          "visitor-access.docx",
          "business-travel.docx",
          "visitor-access.docx"
        ],
        "rank": null,
        "answer": "В документах нет подтверждённого ответа.",
        "answer_ok": true
      }
    ]
  },
  "lexical": {
    "recall_at_3": 1.0,
    "mrr_at_3": 1.0,
    "answer_checks_passed": 7,
    "questions": 7,
    "details": [
      {
        "question": "За сколько рабочих дней подать заявку на ноутбук?",
        "expected": "it-equipment.docx",
        "top3": [
          "it-equipment.docx"
        ],
        "rank": 1,
        "answer": "Заявку на ноутбук нужно подать минимум за три рабочих дня до даты выдачи. [1]",
        "answer_ok": true
      },
      {
        "question": "Как оформить гостевой пропуск VIS-17?",
        "expected": "visitor-access.docx",
        "top3": [
          "visitor-access.docx"
        ],
        "rank": 1,
        "answer": "Чтобы оформить гостевой пропуск, заполни форму VIS-17 и отправь ее в бюро пропусков до 16:00 предыдущего дня. [1]",
        "answer_ok": true
      },
      {
        "question": "Какой лимит оплаты гостиницы в командировке?",
        "expected": "business-travel.docx",
        "top3": [
          "business-travel.docx"
        ],
        "rank": 1,
        "answer": "Лимит оплаты гостиницы в командировке составляет 6500 рублей за ночь. [1]",
        "answer_ok": true
      },
      {
        "question": "Куда сообщить о недоступности сервиса?",
        "expected": "incident-response.docx",
        "top3": [
          "incident-response.docx"
        ],
        "rank": 1,
        "answer": "О недоступности сервиса сообщают дежурному инженеру в канале incident-desk. [1]",
        "answer_ok": true
      },
      {
        "question": "Сколько суток хранится ночная копия?",
        "expected": "backups.docx",
        "top3": [
          "backups.docx"
        ],
        "rank": 1,
        "answer": "Ночная копия хранится 14 суток в отдельном хранилище. [1]",
        "answer_ok": true
      },
      {
        "question": "What file encryption algorithm does SEC-04 require?",
        "expected": "file-sharing.pdf",
        "top3": [
          "file-sharing.pdf"
        ],
        "rank": 1,
        "answer": "SEC-04: External file sharing SEC-04 requires AES-256 as the file encryption algorithm. [1]",
        "answer_ok": true
      },
      {
        "question": "Какая парковка предусмотрена для электросамокатов?",
        "expected": null,
        "top3": [],
        "rank": null,
        "answer": "В документах нет подтверждённого ответа.",
        "answer_ok": true
      }
    ]
  },
  "hybrid": {
    "recall_at_3": 1.0,
    "mrr_at_3": 1.0,
    "answer_checks_passed": 7,
    "questions": 7,
    "details": [
      {
        "question": "За сколько рабочих дней подать заявку на ноутбук?",
        "expected": "it-equipment.docx",
        "top3": [
          "it-equipment.docx",
          "business-travel.docx",
          "it-equipment.docx"
        ],
        "rank": 1,
        "answer": "Заявку на ноутбук нужно подать минимум за три рабочих дня до даты выдачи. [1]",
        "answer_ok": true
      },
      {
        "question": "Как оформить гостевой пропуск VIS-17?",
        "expected": "visitor-access.docx",
        "top3": [
          "visitor-access.docx",
          "visitor-access.docx",
          "backups.docx"
        ],
        "rank": 1,
        "answer": "Чтобы оформить гостевой пропуск, заполни форму VIS-17 и отправь ее в бюро пропусков до 16:00 предыдущего дня. [1]",
        "answer_ok": true
      },
      {
        "question": "Какой лимит оплаты гостиницы в командировке?",
        "expected": "business-travel.docx",
        "top3": [
          "business-travel.docx",
          "backups.docx",
          "visitor-access.docx"
        ],
        "rank": 1,
        "answer": "Лимит оплаты гостиницы в командировке составляет 6500 рублей за ночь. [1]",
        "answer_ok": true
      },
      {
        "question": "Куда сообщить о недоступности сервиса?",
        "expected": "incident-response.docx",
        "top3": [
          "incident-response.docx",
          "visitor-access.docx",
          "business-travel.docx"
        ],
        "rank": 1,
        "answer": "О недоступности сервиса сообщают дежурному инженеру в канале incident-desk. [1]",
        "answer_ok": true
      },
      {
        "question": "Сколько суток хранится ночная копия?",
        "expected": "backups.docx",
        "top3": [
          "backups.docx",
          "business-travel.docx",
          "incident-response.docx"
        ],
        "rank": 1,
        "answer": "Ночная копия хранится 14 суток в отдельном хранилище. [1]",
        "answer_ok": true
      },
      {
        "question": "What file encryption algorithm does SEC-04 require?",
        "expected": "file-sharing.pdf",
        "top3": [
          "file-sharing.pdf",
          "business-travel.docx",
          "incident-response.docx"
        ],
        "rank": 1,
        "answer": "SEC-04: External file sharing SEC-04 requires AES-256 as the file encryption algorithm. [1]",
        "answer_ok": true
      },
      {
        "question": "Какая парковка предусмотрена для электросамокатов?",
        "expected": null,
        "top3": [
          "visitor-access.docx",
          "business-travel.docx",
          "visitor-access.docx"
        ],
        "rank": null,
        "answer": "В документах нет подтверждённого ответа.",
        "answer_ok": true
      }
    ]
  }
}
~~~

Exit code: 0

Result: Compose, database, HTTP, and evaluation checks ran successfully.
