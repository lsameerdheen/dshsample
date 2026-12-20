# Runs the dsh-superagent DSH profile (web panel) in a container.
# This image builds the bundle and starts `dsh --profile superagent`.
# State (DB, worker shims, worktrees) must live on a persistent volume.

FROM node:24-bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive \
    PNPM_HOME=/pnpm \
    DSH_HOME=/data/dsh \
    PATH=/pnpm:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

# Runtime deps: git>=2.32, gh, tmux (used by scripts), python3 (service script), openssh for git.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    ca-certificates curl git git-lfs openssh-client python3 tmux bash \
 && rm -rf /var/lib/apt/lists/*

# GitHub CLI (needed by the configured agent gh wrapper / source checks).
RUN curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg -o /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && chmod go+r /usr/share/keyrings/githubcli-archive-keyring.gpg \
 && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" > /etc/apt/sources.list.d/github-cli.list \
 && apt-get update \
 && apt-get install -y --no-install-recommends gh \
 && rm -rf /var/lib/apt/lists/*

# DSH CLI + pnpm.
RUN npm install -g @deepseek-ai/dsh@0.2.1-rc.3 pnpm@11.7.0 \
 && dsh --version

WORKDIR /app
COPY package.json pnpm-lock.yaml ./
RUN pnpm install --frozen-lockfile

COPY . .
RUN pnpm run build

# Default profile location inside DSH_HOME.
RUN mkdir -p /data/dsh/profiles/superagent

COPY docker/cordis.patch.yml /app/docker/cordis.patch.yml
COPY docker/entrypoint.sh /usr/local/bin/dsh-superagent-entrypoint
RUN sed -i 's/\r$//' /usr/local/bin/dsh-superagent-entrypoint && chmod +x /usr/local/bin/dsh-superagent-entrypoint

EXPOSE 3082
VOLUME ["/data"]

ENTRYPOINT ["dsh-superagent-entrypoint"]
CMD ["--no-open"]
