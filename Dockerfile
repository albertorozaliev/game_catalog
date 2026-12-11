FROM debian:bookworm-slim AS build
RUN apt-get update && apt-get install -y --no-install-recommends git curl unzip xz-utils ca-certificates libglu1-mesa nodejs && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch 3.35.4 https://github.com/flutter/flutter.git /opt/flutter
ENV PATH="/opt/flutter/bin:${PATH}" TAR_OPTIONS="--no-same-owner"
WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get
COPY lib ./lib
COPY web ./web
COPY assets ./assets
COPY tool/optimize_web.cjs ./tool/optimize_web.cjs
ARG API_BASE_URL=same-origin
ARG BASE_HREF=/game_catalog/
RUN flutter build web --release --no-web-resources-cdn --pwa-strategy=none --base-href=${BASE_HREF} --dart-define=API_BASE_URL=${API_BASE_URL} && node tool/optimize_web.cjs build/web
ARG POCKETBASE_VERSION=0.40.6
RUN curl -fsSL https://github.com/pocketbase/pocketbase/releases/download/v${POCKETBASE_VERSION}/pocketbase_${POCKETBASE_VERSION}_linux_amd64.zip -o /tmp/pocketbase.zip && unzip /tmp/pocketbase.zip -d /opt/pocketbase

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/* && useradd --uid 1000 --create-home catalog
WORKDIR /app
COPY --from=build /opt/pocketbase/pocketbase /usr/local/bin/pocketbase
COPY --from=build /app/build/web ./public/game_catalog
COPY web/root.html ./public/index.html
COPY pocketbase/pb_migrations ./pb_migrations
RUN mkdir /app/pb_data && chown -R catalog:catalog /app
USER catalog
ENV PORT=8090 PB_SEED_DEMO=false
EXPOSE 8090
CMD ["sh", "-c", "exec pocketbase serve --http=0.0.0.0:${PORT} --dir=/app/pb_data --publicDir=/app/public --migrationsDir=/app/pb_migrations --automigrate=false"]
