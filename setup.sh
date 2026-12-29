#!/bin/bash
# Sets up the Bag World server on a new Ubuntu 24.04 machine. Run as root:   bash setup.sh yourdomain.com
# Running it again is safe: the world, the players and the codes stay.
set -euo pipefail
DOMAIN=${1:-bagaworld.com}; SITE="https://$DOMAIN"; PLAY="play.$DOMAIN"
[[ $DOMAIN =~ ^[a-z0-9.-]+\.[a-z]+$ ]] || { echo "Give your domain, like: bash setup.sh yourdomain.com"; exit 1; }
[ "$(id -u)" = 0 ] || { echo "Please run this as root"; exit 1; }
echo "Setting up the Bag World server for $PLAY. This takes a few minutes."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq; apt-get install -y -qq caddy curl unzip ufw python3 >/dev/null
if ! swapon --show | grep -q . && [ ! -e /swapfile ]; then # a small machine gets some room to spare
  fallocate -l 1G /swapfile; chmod 600 /swapfile; mkswap /swapfile >/dev/null; swapon /swapfile; echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi
id bagworld >/dev/null 2>&1 || useradd --system --home-dir /var/lib/bagworld --shell /usr/sbin/nologin bagworld
T=$(mktemp -d); curl -fsSL "$SITE/download/bagworld-server.zip" -o "$T/s.zip"; curl -fsSL "$SITE/download/bagworld-server.sha256" -o "$T/sum"
echo "$(cut -d' ' -f1 "$T/sum")  $T/s.zip" | sha256sum -c --quiet || { echo "The download was damaged. Please run this again"; exit 1; }
unzip -oq "$T/s.zip" -d "$T"; systemctl stop bagworld 2>/dev/null || true
install -d /opt/bagworld; install -m 755 "$T/bagworld" /opt/bagworld/bagworld; install -d -o bagworld -g bagworld /opt/bagworld/updates; install -d -m 700 -o bagworld -g bagworld /var/lib/bagworld; rm -r "$T"
cat > /etc/systemd/system/bagworld.service <<U
[Unit]
Description=Bag World online world
After=network-online.target
Wants=network-online.target
StartLimitIntervalSec=0
[Service]
User=bagworld
Environment=XDG_DATA_HOME=/var/lib/bagworld/data
ExecStart=/opt/bagworld/bagworld --headless -- server /var/lib/bagworld 7777 $SITE/updates/
Restart=always
RestartSec=2
NoNewPrivileges=yes
ProtectSystem=strict
ProtectHome=yes
PrivateTmp=yes
PrivateDevices=yes
ReadWritePaths=/var/lib/bagworld /opt/bagworld/updates
[Install]
WantedBy=multi-user.target
U
cat > /etc/caddy/Caddyfile <<C
$PLAY {
	reverse_proxy 127.0.0.1:7777
}
C
cat > /usr/local/bin/bagworld <<'H'
#!/bin/bash
# Small helper: bagworld codes | new-invite | log | status
D=/var/lib/bagworld
case "${1:-}" in
codes) python3 -c "import json;d=json.load(open('$D/codes.json'));print('Invite code for friends:  '+d['invite']+'\nOwner code, only for you: '+d['owner'])" ;;
new-invite) python3 - <<'P'
import json, secrets, os
p='/var/lib/bagworld/codes.json'; d=json.load(open(p)); d['invite']=''.join(secrets.choice('abcdefghjkmnpqrstuvwxyz23456789') for _ in range(8)); open(p,'w').write(json.dumps(d))
P
  systemctl restart bagworld; "$0" codes ;;
log) journalctl -u bagworld -n 60 --no-pager ;;
status) systemctl status bagworld caddy --no-pager | grep -E "Active|●" ;;
*) echo "bagworld codes        shows the two codes"; echo "bagworld new-invite   makes a new invite code (friends need it to join again)"; echo "bagworld log          shows what happened lately"; echo "bagworld status       is it running?" ;;
esac
H
chmod 755 /usr/local/bin/bagworld
ufw allow OpenSSH >/dev/null; ufw allow 80/tcp >/dev/null; ufw allow 443/tcp >/dev/null; ufw --force enable >/dev/null
systemctl daemon-reload; systemctl enable -q bagworld caddy; systemctl restart bagworld; systemctl restart caddy
for i in $(seq 30); do [ -f /var/lib/bagworld/codes.json ] && break; sleep 1; done
echo; if systemctl is-active -q bagworld && [ -f /var/lib/bagworld/codes.json ]; then echo "The world is running."; bagworld codes; else echo "Something went wrong. This is the log:"; bagworld log; exit 1; fi
