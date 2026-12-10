#!/usr/bin/env bash
set -euo pipefail

repo=https://github.com/ZoLuSs/tacticalrmm-agent-linux

[[ $EUID -eq 0 ]] || { echo "Must be run as root" >&2; exit 1; }

case $(uname -m) in
    x86_64) arch=amd64 mesh_id=6 ;;
    i?86) arch=386 mesh_id=5 ;;
    aarch64) arch=arm64 mesh_id=26 ;;
    armv*) arch=arm mesh_id=25 ;;
    *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

latest=$(curl -fsSLI -o /dev/null -w '%{url_effective}' "$repo/releases/latest")
latest=${latest##*/}
url=$repo/releases/download/$latest/tacticalagent-linux-$arch

if [[ -f /etc/tacticalagent ]] && systemctl cat tacticalagent >/dev/null 2>&1; then
    bin=$(systemctl show -p ExecStart --value tacticalagent | sed -E 's/.*path=([^ ;]+).*/\1/')
    current=v$("$bin" -version | awk 'NR == 1 { print $NF }')
    if [[ $current == "$latest" ]]; then
        echo "Agent already up to date ($current)"
        exit 0
    fi
    curl -fsSL -o "$bin.new" "$url"
    chmod +x "$bin.new"
    mv -f "$bin.new" "$bin"
    systemctl restart tacticalagent
    echo "Agent updated: $current -> $latest"
    exit 0
fi

read -rp "API URL: " api </dev/tty
read -rp "Mesh Agent URL: " mesh </dev/tty
read -rp "Client ID: " client </dev/tty
read -rp "Site ID: " site </dev/tty
read -rp "Agent type (server/workstation): " type </dev/tty
read -rsp "Auth key: " auth </dev/tty
echo

mesh=$(sed -E "s/([?&]id=)[0-9]+/\1$mesh_id/" <<< "$mesh")

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/meshagent" "$mesh"
chmod +x "$tmp/meshagent"
mkdir -p /opt/tacticalmesh
(cd "$tmp" && env LC_ALL=en_US.UTF-8 LANGUAGE=en_US XAUTHORITY=foo DISPLAY=bar ./meshagent -install --installPath=/opt/tacticalmesh)

curl -fsSL -o /usr/local/bin/tacticalagent "$url"
chmod +x /usr/local/bin/tacticalagent
/usr/local/bin/tacticalagent -m install -api "$api" -client-id "$client" -site-id "$site" -agent-type "$type" -auth "$auth"

cat > /etc/systemd/system/tacticalagent.service <<EOF
[Unit]
Description=Tactical RMM Linux Agent

[Service]
Type=simple
ExecStart=/usr/local/bin/tacticalagent -m svc
User=root
Group=root
Restart=always
RestartSec=5s
LimitNOFILE=1000000
KillMode=process

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now tacticalagent
echo "Agent $latest installed"
