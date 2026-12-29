# syntax=docker/dockerfile:1
# The Baga World server. The checksum is the one of the download, so a damaged or swapped file is refused.
FROM ubuntu:24.04 AS get
RUN apt-get update -qq && apt-get install -y -qq unzip >/dev/null
ADD --checksum=sha256:aa276a81ef761839e487a852ca5f9edae24359a44b2a64aba25e0dc0b0d4afc2 https://raw.githubusercontent.com/baga091/bag-world/main/download/bagworld-server.zip /s.zip
RUN unzip -oq /s.zip -d /game && chmod 755 /game/bagworld
FROM ubuntu:24.04
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends ca-certificates fontconfig >/dev/null && rm -rf /var/lib/apt/lists/* && useradd --system --uid 900 bagworld
COPY --from=get /game /game
COPY run.sh /game/run.sh
CMD ["bash", "/game/run.sh"]
