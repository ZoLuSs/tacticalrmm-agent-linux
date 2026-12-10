#!/usr/bin/env bash
set -euo pipefail

version=${1:-$(curl -fsSLI -o /dev/null -w '%{url_effective}' https://github.com/amidaware/rmmagent/releases/latest)}
version=${version##*/}
dist=$PWD/dist

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

git -c advice.detachedHead=false clone -q --depth 1 --branch "$version" https://github.com/amidaware/rmmagent.git "$work/src"
cd "$work/src"

gos=$(curl -fsSL 'https://go.dev/dl/?mode=json&include=all' | grep -o '"go1\.[0-9]*\.[0-9]*"' | tr -d '"' | sort -Vr | awk -F. '!seen[$2]++ && $2 >= 21')

for go in $gos; do
    rm -rf "$dist"
    mkdir -p "$dist"
    ok=1
    for arch in amd64 386 arm64 arm; do
        GOTOOLCHAIN=$go CGO_ENABLED=0 GOOS=linux GOARCH=$arch GOARM=6 \
            go build -trimpath -ldflags '-s -w' -o "$dist/tacticalagent-linux-$arch" . 2>/dev/null || { ok=0; break; }
    done
    if (( ok )); then
        echo "Built $version with $go"
        exit 0
    fi
done

echo "Unable to build $version" >&2
exit 1
