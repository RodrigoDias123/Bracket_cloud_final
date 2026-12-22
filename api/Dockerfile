# Imagem da API da Bracket. O contexto de build é src/:
#   docker build -f api/Dockerfile -t bracket-api:1.0 src

# O uv instala as dependências. Fica só no primeiro stage.
FROM ghcr.io/astral-sh/uv:0.14.0 AS uv

# --- Stage 1: instalar as dependências ---
FROM python:3.14-alpine3.22 AS build
COPY --from=uv /uv /bin/uv

# Usa o Python da imagem em vez de descarregar outro, copia os ficheiros em vez de
# criar ligações para a cache e compila-os já, para a API arrancar mais depressa.
ENV UV_PYTHON_DOWNLOADS=never \
    UV_LINK_MODE=copy \
    UV_COMPILE_BYTECODE=1

WORKDIR /app

# Só estes dois ficheiros: enquanto não mudarem, o Docker aproveita a cache
# e não volta a instalar tudo quando o código muda.
COPY backend/pyproject.toml backend/uv.lock ./
RUN uv sync --locked --no-dev --no-cache

# --- Stage 2: só o que é preciso para correr ---
FROM python:3.14-alpine3.22

# O UID é um número para o Kubernetes conseguir confirmar o runAsNonRoot.
RUN addgroup -g 10001 bracket && adduser -D -H -u 10001 -G bracket bracket

ENV PATH="/app/.venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app

COPY --from=build /app/.venv ./.venv
COPY backend/alembic.ini ./
COPY backend/alembic ./alembic
# A Bracket importa este ficheiro de testes ao arrancar; sem ele a API falha.
COPY backend/tests/__init__.py ./tests/
COPY backend/tests/integration_tests/__init__.py backend/tests/integration_tests/mocks.py ./tests/integration_tests/
COPY backend/bracket ./bracket

# A API guarda aqui os logótipos. É a única pasta da app onde pode escrever.
RUN mkdir static && chown 10001:10001 static

USER 10001:10001

EXPOSE 8400

CMD ["gunicorn", "-k", "uvicorn.workers.UvicornWorker", "bracket.app:app", "--bind", "0.0.0.0:8400", "--workers", "1"]
