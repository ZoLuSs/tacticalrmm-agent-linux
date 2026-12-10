# tacticalrmm-agent-linux

Tactical RMM Linux agents (amd64, 386, arm64, arm) built from [amidaware/rmmagent](https://github.com/amidaware/rmmagent).

## Install or update

```bash
curl -fsSL https://raw.githubusercontent.com/ZoLuSs/tacticalrmm-agent-linux/main/install.sh | sudo bash
```

## Build

Requires `go`, `git` and `curl`. Builds the latest version, or the one given as argument, into `dist/` with the newest compatible Go:

```bash
./build.sh
./build.sh v2.11.0
```
