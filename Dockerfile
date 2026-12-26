FROM debian:bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl tar \
  && rm -rf /var/lib/apt/lists/*

ARG CUBERITE_URL=https://download.cuberite.org/linux-x86_64/Cuberite.tar.gz
WORKDIR /app
RUN mkdir -p /app/bin /tmp/cuberite-src \
  && curl -fsSL -o /tmp/cuberite.tar.gz "$CUBERITE_URL" \
  && tar -xzf /tmp/cuberite.tar.gz -C /tmp/cuberite-src \
  && cp /tmp/cuberite-src/Cuberite /app/bin/Cuberite \
  && chmod +x /app/bin/Cuberite \
  && cp -a /tmp/cuberite-src/Protocol /tmp/cuberite-src/Plugins /tmp/cuberite-src/Prefabs /app/ \
  && for f in items.ini monsters.ini crafting.txt furnace.txt brewing.txt favicon.png; do \
       if [ -f "/tmp/cuberite-src/$f" ]; then cp -f "/tmp/cuberite-src/$f" "/app/$f"; fi; \
     done \
  && rm -rf /tmp/cuberite.tar.gz /tmp/cuberite-src \
  && test -d /app/Protocol && test -x /app/bin/Cuberite

COPY vendor/ecraftxproxy /app/bin/ecraftxproxy
COPY config /app/config
COPY Plugins/BagelRedirect /app/Plugins/BagelRedirect
COPY start.sh /app/start.sh
RUN chmod +x /app/bin/ecraftxproxy /app/start.sh

ENV DATA_DIR=/tmp/cuberite \
    MC_PORT=25565

EXPOSE 10000
CMD ["/app/start.sh"]
