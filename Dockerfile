# --- Fase 1: Build ---
FROM oven/bun:1-alpine AS builder

WORKDIR /app

# Recebe o URL público da API em tempo de build (obrigatório para os painéis)
ARG MERCUR_BACKEND_URL
ENV MERCUR_BACKEND_URL=$MERCUR_BACKEND_URL

# Limita a memória do Node/Bun durante a compilação para evitar OOM na VPS
ENV NODE_OPTIONS="--max-old-space-size=2048"
ENV NODE_ENV=production

# Copia os ficheiros de dependências
COPY package.json bun.lock* ./
COPY packages/api/package.json ./packages/api/

# Instala dependências sem cache pesado
RUN bun install --frozen-lockfile

# Copia o restante código-fonte
COPY . .

# Compila a API e empacota o Admin Panel + Vendor Panel
RUN bun run build

# --- Fase 2: Produção ---
FROM node:22-alpine AS runner

WORKDIR /app

ENV NODE_ENV=production
ENV PORT=9000
ENV MEDUSA_WORKER_MODE=shared
ENV DISABLE_MEDUSA_ADMIN=false
ENV NODE_OPTIONS="--max-old-space-size=1536"

# Instala apenas dependências essenciais de sistema
RUN apk add --no-cache curl

# Copia o artefacto compilado e node_modules necessários
COPY --from=builder /app/package.json ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/packages/api/.medusa/server ./.medusa/server
COPY --from=builder /app/packages/api/medusa-config.* ./

EXPOSE 9000

# Executa migrações da BD automaticamente antes de arrancar o servidor
CMD ["sh", "-c", "npx medusa db:migrate && npm run start"]

