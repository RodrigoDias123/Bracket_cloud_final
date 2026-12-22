# Imagem do frontend da Bracket. O contexto de build é src/:
#   docker build -f frontend/Dockerfile -t bracket-frontend:1.0 src

# --- Stage 1: construir o site ---
FROM node:24-alpine3.22 AS build

# A Bracket não diz a versão do pnpm, por isso fixamo-la aqui.
RUN npm install -g pnpm@10.34.10

WORKDIR /app

# Só estes dois ficheiros: enquanto não mudarem, o Docker aproveita a cache
# e não volta a instalar tudo quando o código muda.
COPY frontend/package.json frontend/pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile

COPY frontend/ ./

# Endereço da API. Fica gravado no JavaScript durante o build e é público:
# nunca pôr aqui um segredo.
ARG VITE_API_BASE_URL=/api

# Chave pública de testes do hCaptcha, a mesma que a Bracket usa em desenvolvimento.
# Sem ela o captcha não aparece e a API recusa o registo de utilizadores.
ARG VITE_HCAPTCHA_SITE_KEY=10000000-ffff-ffff-ffff-000000000001

RUN pnpm run build

# --- Stage 2: só o nginx e o site ---
FROM nginx:1.29-alpine3.22

# Sem root, o nginx só pode escrever em /tmp e usar portas acima de 1024.
COPY <<'EOF' /etc/nginx/nginx.conf
worker_processes 1;
pid /tmp/nginx.pid;

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    client_body_temp_path /tmp/client_body;
    proxy_temp_path /tmp/proxy;
    fastcgi_temp_path /tmp/fastcgi;
    uwsgi_temp_path /tmp/uwsgi;
    scgi_temp_path /tmp/scgi;

    access_log /dev/stdout;
    error_log /dev/stderr warn;

    server {
        listen 8080;
        root /usr/share/nginx/html;

        # Para os health checks.
        location = /healthz {
            access_log off;
            default_type text/plain;
            return 200 "ok\n";
        }

        # Rotas como /clubs não são ficheiros: devolve o site e o React trata delas.
        location / {
            try_files $uri /index.html;
        }
    }
}
EOF

COPY --from=build /app/dist /usr/share/nginx/html

# 101 é o utilizador nginx desta imagem. É um número para o Kubernetes
# conseguir confirmar o runAsNonRoot.
USER 101:101

EXPOSE 8080

CMD ["nginx", "-g", "daemon off;"]