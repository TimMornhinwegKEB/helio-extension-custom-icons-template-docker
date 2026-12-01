FROM node:24-bookworm-slim

WORKDIR /app

ENV HUSKY=0
ENV HOST=0.0.0.0
ENV URL_PORT=5178
ENV FRONTEND_BASE=/helio-icons
ENV API_BASE=/service/helio-icons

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

ENV NODE_ENV=production

USER node

EXPOSE ${URL_PORT}

CMD ["node", "ui/server.mjs"]