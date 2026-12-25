FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends bash fortune-mod fortunes-min cowsay netcat-openbsd \
 && rm -rf /var/lib/apt/lists/*

# fortune and cowsay are installed in /usr/games
ENV PATH="/usr/games:${PATH}"

RUN useradd --uid 10001 --no-create-home wisecow
WORKDIR /app
COPY --chown=10001:10001 wisecow.sh .
# the script creates a named pipe in this folder
RUN chown 10001:10001 /app && chmod +x wisecow.sh

USER 10001
EXPOSE 4499
CMD ["./wisecow.sh"]
