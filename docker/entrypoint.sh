#!/usr/bin/env bash
set -euo pipefail

PROFILE_NAME="${DSH_PROFILE:-superagent}"
PROFILE_DIR="$DSH_HOME/profiles/$PROFILE_NAME"
STATE_DIR="${DSH_SUPERAGENT_STATE_DIR:-/data/dsh/state/$PROFILE_NAME}"
PORT="${DSH_SUPERAGENT_PORT:-3082}"

mkdir -p "$PROFILE_DIR" "$STATE_DIR" "$DSH_HOME/logs"

# Initialize profile once (creates base cordis config from web template).
if [ ! -f "$PROFILE_DIR/package.json" ] && [ ! -f "$PROFILE_DIR/cordis.patch.yml" ]; then
  echo "Initializing DSH profile '$PROFILE_NAME'..."
  dsh "$PROFILE_NAME" --from-default-profile web --dump-config > /dev/null
fi

# Install/link this bundle into the profile when missing.
if ! dsh plugin --profile "$PROFILE_NAME" list 2>/dev/null | grep -q "dsh-superagent"; then
  echo "Linking dsh-superagent bundle into profile '$PROFILE_NAME'..."
  dsh plugin --profile "$PROFILE_NAME" add "link:/app"
fi

# Ensure profile config exists / includes dsh-superagent settings.
if [ ! -f "$PROFILE_DIR/cordis.patch.yml" ] || ! grep -q "dsh-superagent" "$PROFILE_DIR/cordis.patch.yml"; then
  cp /app/docker/cordis.patch.yml "$PROFILE_DIR/cordis.patch.yml"
fi

# Keep state/port configurable via env without editing the file manually.
python3 - "$PROFILE_DIR/cordis.patch.yml" "$STATE_DIR" "$PORT" <<'PY'
import sys, pathlib
path = pathlib.Path(sys.argv[1])
state = sys.argv[2]
port = int(sys.argv[3])
text = path.read_text()
# Minimal, explicit replacements for the known template keys.
import re
text = re.sub(r'(?m)^(\s*port:\s*)\d+\s*$', r"\g<1>%d" % port, text, count=1)
text = re.sub(r'(?m)^(\s*stateDir:\s*).+$', r"\g<1>%s" % state, text, count=1)
if 'host: 0.0.0.0' not in text:
    text = re.sub(r'(?m)^(\s*host:\s*).+$', r"\g<1>0.0.0.0", text, count=1)
path.write_text(text)
PY

echo "Starting dsh-superagent (profile=$PROFILE_NAME port=$PORT stateDir=$STATE_DIR)"
exec dsh --profile "$PROFILE_NAME" --no-open "$@"
