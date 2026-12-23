#!/usr/bin/env bash
# Writes ths AWS profiles to ~/.aws/config. It replaces these sections if they're already there and leaves
# the rest of the file alone.
#
#   clients/aws-profiles.sh                  # uses management account ID from org/terraform.tfvars
#   clients/aws-profiles.sh 123456789012

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
config="${AWS_CONFIG_FILE:-$HOME/.aws/config}"
region="ap-southeast-2"

org_output() {
  terraform -chdir="$repo/org" output -raw "$1" 2>/dev/null || true;
}

account_id="${1:-$(sed -n 's/^management_account_id *= *"\([0-9]*\)".*/\1/p' "$repo/org/terraform.tfvars" 2>/dev/null || true)}"
portal_url="$(org_output access_portal_url)"
sso_region="$(org_output identity_center_region)"
bedrock_account_id="$(org_output bedrock_account_id)"
if [[ ! $account_id =~ ^[0-9]{12}$ || $portal_url != https://* || ! $sso_region =~ ^[a-z0-9-]+$ || ! $bedrock_account_id =~ ^[0-9]{12}$ ]]; then
  echo "$0: needs the management account ID and org/ applied with IAM Identity Center" >&2
  exit 1
fi

profile() {
  printf '\n[profile %s]\nregion = %s\nsso_session = mmalenic\nsso_account_id = %s\nsso_role_name = %s\n' \
    "$1" "$region" "$2" "$3"
}

mkdir -p "$(dirname "$config")"
touch "$config"

rest="$(awk '/^[ \t]*\[/ { skip = /^\[(sso-session mmalenic|profile mmalenic_(admin|bedrock|bedrock_admin))\][ \t]*$/ } !skip || /^[ \t]*[#;]/' "$config")"
tmp="$(mktemp "$config.XXXXXX")"
{
  [ -z "$rest" ] || printf '%s\n\n' "$rest"
  printf '[sso-session mmalenic]\nsso_start_url = %s\nsso_region = %s\nsso_registration_scopes = sso:account:access\n' "$portal_url" "$sso_region"
  profile mmalenic_admin "$account_id" AdministratorAccess
  profile mmalenic_bedrock "$bedrock_account_id" BedrockInference
  profile mmalenic_bedrock_admin "$bedrock_account_id" AdministratorAccess
} > "$tmp"
cat "$tmp" > "$config"
rm -f "$tmp"

echo "Wrote the mmalenic sso-session, mmalenic_admin, mmalenic_bedrock and mmalenic_bedrock_admin to $config."
