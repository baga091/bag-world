# syntax=docker/dockerfile:1
# The Baga World server. The checksum is the one of the download, so a damaged or swapped file is refused.
FROM ubuntu:24.04 AS get
RUN apt-get update -qq && apt-get install -y -qq unzip >/dev/null
ADD --checksum=sha256:f65ce1748f704c112946fbee8f371ea121e26f2d43c70714e6142a627d7d7539 https://raw.githubusercontent.com/baga091/bag-world/main/download/bagworld-server.zip /s.zip
RUN unzip -oq /s.zip -d /game && chmod 755 /game/bagworld
FROM ubuntu:24.04
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends ca-certificates fontconfig >/dev/null && rm -rf /var/lib/apt/lists/* && useradd --system --uid 900 bagworld
COPY --from=get /game /game
COPY run.sh /game/run.sh
CMD ["bash", "/game/run.sh"]
