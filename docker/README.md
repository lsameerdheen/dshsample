# Docker deployment

This runs the `dsh-superagent` DSH profile (web panel) in a container.

## Build and start

```sh
docker compose up --build -d
```

Open: `http://127.0.0.1:3082/` (or the mapped port). On first start, DSH prints a URL with a token in container logs:

```sh
docker compose logs -f dsh-superagent
```

## Persistent data

The named volume `dsh-superagent-data` stores:
- DSH profile config: `/data/dsh/profiles/superagent/`
- Superagent state DB/config: `/data/dsh/state/superagent/` (includes `orchestrator.sqlite`)

Back up this volume before upgrades.

## GitHub / Feishu credentials

This image includes `gh` and `git`, but **does not** contain credentials.

Recommended:
- Create an agent-only `gh` config on the host and mount it read-only, then set the GitHub Source CLI in the panel to `gh` with `GH_CONFIG_DIR` pointing to that mount.
- For Feishu, mount a bot-only `lark-cli` config directory and point the Feishu Source CLI at its wrapper.

Example mounts (adjust paths):

```yaml
services:
  dsh-superagent:
    environment:
      GH_CONFIG_DIR: /data/gh
    volumes:
      - dsh-superagent-data:/data
      - ./docker/gh-agent:/data/gh:ro
```

## Notes

- The service listens on `0.0.0.0` inside the container so Docker port mapping works. Keep the published port bound to localhost (`127.0.0.1:3082:3082`) unless you intentionally expose it.
- `scripts/dsh-superagent` is host-oriented (tmux/ps). In Docker, use `docker compose`/container logs instead.
- The DSH profile config is created on first run. After first start, manage normal settings via the panel / Management API.
- For executor worktrees, mount the target repository checkout and configure the prepare command to use the mounted path.
