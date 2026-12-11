FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates libglu1-mesa nodejs && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch 3.35.4 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}"
WORKDIR /app
ENV TAR_OPTIONS="--no-same-owner"
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY lib ./lib
COPY web ./web
COPY assets ./assets
COPY tool/optimize_web.cjs ./tool/optimize_web.cjs
ARG API_BASE_URL=same-origin
ARG BASE_HREF=/game_catalog/
RUN flutter build web --release --no-web-resources-cdn --pwa-strategy=none --base-href=${BASE_HREF} --dart-define=API_BASE_URL=${API_BASE_URL} && node tool/optimize_web.cjs build/web

FROM node:22-bookworm-slim
WORKDIR /app
COPY server/package.json ./package.json
COPY server/src ./src
COPY server/seed.json ./seed.json
COPY --from=build /app/build/web ./public
RUN mkdir /app/data && chown -R node:node /app/data
USER node
ENV NODE_ENV=production PORT=10000 WEB_ROOT=/app/public WEB_BASE_PATH=/game_catalog/ DATABASE_PATH=/app/data/catalog.sqlite
EXPOSE 10000
CMD ["node", "src/server.js"]
