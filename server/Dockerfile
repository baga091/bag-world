# syntax=docker/dockerfile:1
# The Baga World server. The checksum is the one of the download, so a damaged or swapped file is refused.
FROM ubuntu:24.04 AS get
RUN apt-get update -qq && apt-get install -y -qq unzip >/dev/null
ADD --checksum=sha256:f4096c08c76e38412504a841698451a0710be370b7317191127019ecde5136b1 https://raw.githubusercontent.com/baga091/bag-world/main/download/bagworld-server.zip /s.zip
RUN unzip -oq /s.zip -d /game && chmod 755 /game/bagworld
FROM ubuntu:24.04
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends ca-certificates fontconfig >/dev/null && rm -rf /var/lib/apt/lists/* && useradd --system --uid 900 bagworld
COPY --from=get /game /game
COPY run.sh /game/run.sh
CMD ["bash", "/game/run.sh"]
