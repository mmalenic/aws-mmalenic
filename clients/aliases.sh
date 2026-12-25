# Aliases for this project that configures signing in and coding agents on Amazon Bedrock in the bedrock account.
# Source using:
#
#   source clients/aliases.sh
#
# The profiles come from clients/aws-profiles.sh.

# The folder of this script.
AWS_MMALENIC_CLIENTS="$(cd "$(dirname "${BASH_SOURCE[0]:-${(%):-%x}}")" && pwd)"

# Sign in through IAM Identity Center.
alias mmalenic-login='aws sso login --sso-session mmalenic'

# Launch Claude Code on bedrock.
alias claude-bedrock='claude --settings "$AWS_MMALENIC_CLIENTS/claude-code-bedrock.json"'

# Launch Codex on bedrock, which required reading profiles through it's own folder, so this links it.
unalias codex-bedrock 2>/dev/null
function codex-bedrock {
  local target="$AWS_MMALENIC_CLIENTS/codex-bedrock.config.toml"
  local link="${CODEX_HOME:-$HOME/.codex}/bedrock.config.toml"

  if [ -L "$link" ] || [ ! -e "$link" ]; then
    # Missing, or a link, point it at this repo's profile.
    if [ "$(readlink "$link" 2>/dev/null)" != "$target" ]; then
      mkdir -p "$(dirname "$link")" && ln -sfn "$target" "$link" || return
    fi
  else
    echo "codex-bedrock: $link is a file, not a link to $target." >&2
  fi

  AWS_PROFILE=mmalenic_bedrock AWS_REGION=ap-southeast-2 codex --profile bedrock "$@"
}

# opencode, any Bedrock model. Default model: Sonnet 5.5. Runs its own server (--standalone), so the
# settings below apply even when a shared opencode server is already running.
alias opencode-bedrock='AWS_PROFILE=mmalenic_bedrock AWS_REGION=ap-southeast-2 OPENCODE_CONFIG="$AWS_MMALENIC_CLIENTS/opencode-bedrock.json" opencode --standalone'

# Run a command using credentials from Granted for the bedrock account.
function mmalenic-bedrock-exec {
  (
    unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_BEARER_TOKEN_BEDROCK AWS_PROFILE
    export GRANTED_ALIAS_CONFIGURED=true
    . assume mmalenic_bedrock
    if [ "$AWS_PROFILE" != mmalenic_bedrock ] || [ -z "$AWS_ACCESS_KEY_ID" ]; then
      echo "mmalenic-bedrock-exec: couldn't get credentials for mmalenic_bedrock using Granted." >&2
      exit 1
    fi
    unset AWS_PROFILE
    exec "$@"
  )
}

# pi, any Bedrock model.
unalias pi-bedrock 2>/dev/null
function pi-bedrock {
  mmalenic-bedrock-exec pi --provider amazon-bedrock --model global.anthropic.claude-sonnet-5-5 "$@"
}

# Kilo Code CLI, any Bedrock model.
unalias kilo-bedrock 2>/dev/null
function kilo-bedrock {
  mmalenic-bedrock-exec env KILO_CONFIG="$AWS_MMALENIC_CLIENTS/kilo-bedrock.json" kilo "$@"
}

# Hermes Agent, any Bedrock model.
alias hermes-bedrock='env -u AWS_ACCESS_KEY_ID -u AWS_SECRET_ACCESS_KEY -u AWS_SESSION_TOKEN -u AWS_BEARER_TOKEN_BEDROCK AWS_PROFILE=mmalenic_bedrock AWS_REGION=ap-southeast-2 HERMES_HOME="$HOME/.hermes-bedrock" HERMES_MANAGED_DIR="$AWS_MMALENIC_CLIENTS/hermes-bedrock" hermes'
