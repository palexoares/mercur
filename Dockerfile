FROM oven/bun:1.3-alpine

WORKDIR /app

COPY package.json bun.lock* ./
COPY packages ./packages

RUN bun install

ARG MERCUR_BACKEND_URL
ENV MERCUR_BACKEND_URL=$MERCUR_BACKEND_URL
ENV NODE_ENV=production

RUN bun run build

EXPOSE 9000

CMD ["sh", "-c", "bunx medusa db:migrate && bun run start"]
