CREATE EXTENSION IF NOT EXISTS vector;

CREATE TABLE IF NOT EXISTS chunks (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    source text NOT NULL,
    location text NOT NULL,
    part_number integer NOT NULL,
    body text NOT NULL,
    embedding vector(1024) NOT NULL,
    search_text tsvector GENERATED ALWAYS AS (
        to_tsvector('russian'::regconfig, body)
    ) STORED,
    UNIQUE (source, location, part_number)
);

CREATE INDEX IF NOT EXISTS chunks_embedding_hnsw
    ON chunks USING hnsw (embedding vector_cosine_ops) WITH (m = 16, ef_construction = 64);

CREATE INDEX IF NOT EXISTS chunks_search_gin ON chunks USING gin (search_text);

CREATE TABLE IF NOT EXISTS corpus_state (
    id boolean PRIMARY KEY DEFAULT true CHECK (id),
    fingerprint text NOT NULL
);
