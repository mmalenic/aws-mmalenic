#!/usr/bin/env bash
# Creates, updates or deletes the AI cost budget that blocks Bedrock APIs with a BLOCK_SERVICE budget
# action.
#
#   ai-cost-budget.sh apply    create the budget and its action
#   ai-cost-budget.sh delete   delete the action and the budget
#
# Environment set by Terraform:
#   ACCOUNT_ID, BUDGET_NAME                always
#   BUDGET                                 apply: the Budget object
#   NOTIFICATION, SUBSCRIBERS              apply: the budget alert
#   RESOURCE_TAGS, TAG_KEYS                apply: the budget's tags, and their keys one per line
#   ACTION_CREATE, ACTION_UPDATE           apply: CreateBudgetAction and UpdateBudgetAction

set -euo pipefail

min_cli_version=2.43.1 # first AWS CLI release with BLOCK_SERVICE budget actions

log() { echo "ai-cost-budget: $*" >&2; }
fail() {
  log "error: $*"
  exit 1
}

check_cli() {
  local version
  version="$(aws --version 2>&1 | sed -n 's|^aws-cli/\([0-9.]*\).*|\1|p')"
  if [[ -z $version || $(printf '%s\n' "$min_cli_version" "$version" | sort -V | head -n 1) != "$min_cli_version" ]]; then
    fail "AWS CLI $min_cli_version or later is needed (found ${version:-none})."
  fi
}

check_account() {
  local caller
  caller="$(aws sts get-caller-identity --query Account --output text)"
  [[ $caller == "$ACCOUNT_ID" ]] || fail "signed in to account $caller, not management account $ACCOUNT_ID."
}

ignore_not_found() {
  local out
  if ! out="$("$@" 2>&1)"; then
    [[ $out == *NotFoundException* ]] || {
      echo "$out" >&2
      return 1
    }
  fi
}

budget_exists() {
  local out
  if out="$(aws budgets describe-budget --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" 2>&1)"; then
    return 0
  elif [[ $out == *NotFoundException* ]]; then
    return 1
  fi

  echo "$out" >&2
  fail "couldn't read budget $BUDGET_NAME."
}

# Sets the budget's tags.
sync_tags() {
  local arn="arn:aws:budgets::$ACCOUNT_ID:budget/$BUDGET_NAME" key
  aws budgets tag-resource --resource-arn "$arn" --resource-tags "$RESOURCE_TAGS"
  for key in $(aws budgets list-tags-for-resource --resource-arn "$arn" --query 'ResourceTags[].Key' --output text); do
    [[ $key == None || $key == aws:* ]] && continue
    if ! grep -qxF -- "$key" <<<"$TAG_KEYS"; then
      log "removing tag $key"
      aws budgets untag-resource --resource-arn "$arn" --resource-tag-keys "$key"
    fi
  done
}

action_ids() {
  aws budgets describe-budget-actions-for-budget --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
    --query "Actions[?ActionType=='$1'].ActionId" --output text
}

apply() {
  if budget_exists; then
    log "updating budget $BUDGET_NAME"
    aws budgets update-budget --account-id "$ACCOUNT_ID" --new-budget "$BUDGET"
    # We should replace the alert so the recipients match.
    ignore_not_found aws budgets delete-notification --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
      --notification "$NOTIFICATION"
    aws budgets create-notification --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
      --notification "$NOTIFICATION" --subscribers "$SUBSCRIBERS"
    sync_tags
  else
    log "creating budget $BUDGET_NAME"
    aws budgets create-budget --account-id "$ACCOUNT_ID" --budget "$BUDGET" \
      --notifications-with-subscribers "[{\"Notification\": $NOTIFICATION, \"Subscribers\": $SUBSCRIBERS}]" \
      --resource-tags "$RESOURCE_TAGS"
  fi

  local ids
  ids="$(action_ids BLOCK_SERVICE)"
  if [[ -z $ids || $ids == None ]]; then
    log "creating the BLOCK_SERVICE action"
    aws budgets create-budget-action --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
      --cli-input-json "$ACTION_CREATE" --output text --query ActionId >/dev/null
  else
    for id in $ids; do
      log "updating the BLOCK_SERVICE action $id"
      aws budgets update-budget-action --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
        --action-id "$id" --cli-input-json "$ACTION_UPDATE" >/dev/null
    done
  fi

  aws budgets describe-budget-actions-for-budget --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
    --query 'Actions[].[ActionType, Status]' --output text | while read -r type status; do
    log "action $type is $status"
  done
}

delete() {
  if ! budget_exists; then
    log "budget $BUDGET_NAME doesn't exist, nothing to delete"
    return
  fi

  local id
  for id in $(action_ids BLOCK_SERVICE); do
    [[ $id == None ]] && continue
    log "deleting action $id"
    ignore_not_found aws budgets delete-budget-action --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME" \
      --action-id "$id"
  done

  log "deleting budget $BUDGET_NAME"
  ignore_not_found aws budgets delete-budget --account-id "$ACCOUNT_ID" --budget-name "$BUDGET_NAME"
}

case "${1:-}" in
apply | delete)
  check_cli
  check_account
  "$1"
  ;;
*)
  echo "usage: $0 apply|delete" >&2
  exit 2
  ;;
esac
