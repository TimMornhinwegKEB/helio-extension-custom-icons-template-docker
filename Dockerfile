FROM node:24-bookworm-slim

WORKDIR /app

ENV HUSKY=0

RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*

COPY package*.json ./

RUN npm ci --include=dev \
 && npm cache clean --force

COPY --chown=node:node tsconfig*.json ./
COPY --chown=node:node rollup.config.mjs ./
COPY --chown=node:node scripts ./scripts
COPY --chown=node:node src ./src
COPY --chown=node:node ui ./ui

RUN mkdir -p /app/lib \
 && chown -R node:node /app

USER node

EXPOSE 5178

CMD ["node", "ui/server.mjs"]