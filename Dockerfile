FROM debian:bookworm-slim

WORKDIR /app
COPY vendor/ecraftxproxy /app/bin/ecraftxproxy
COPY vendor/pico_limbo /app/bin/pico_limbo
COPY picolimbo /app/picolimbo
COPY start.sh /app/start.sh
RUN chmod +x /app/bin/ecraftxproxy /app/bin/pico_limbo /app/start.sh

ENV MC_PORT=25565
EXPOSE 10000
CMD ["/app/start.sh"]
