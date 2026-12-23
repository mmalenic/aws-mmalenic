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

# pi, any Bedrock model. Default model: Sonnet 5.5; pass --model to change it.
alias pi-bedrock='AWS_PROFILE=mmalenic_bedrock AWS_REGION=ap-southeast-2 pi --provider amazon-bedrock --model global.anthropic.claude-sonnet-5-5'
