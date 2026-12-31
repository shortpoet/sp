#!/usr/bin/env bash

set -e

provider="${1:-aws}"
env="${2:-dev}"

[[ "$*" == *--help* ]] && {
  echo "Usage: $0 [provider] [env]"
  echo "  provider: aws"
  echo "  env: dev, uat, prod"
  exit 0
}

fail() {
  echo "$*" >&2
  exit 1
}

[[ "$provider" == "aws" ]] || fail "Only AWS is supported at this time"

case "$env" in
  dev) build_mode='development' ;;
  uat) build_mode='uat' ;;
  prod) build_mode='production' ;;
  *) fail "Unknown environment: $env (use dev, uat or prod)" ;;
esac

aws_profile='terraform-admin'
aws_role='terraform-admin'
aws_region='us-east-1'
sso_session='shortpoet'

require_commands() {
  local name missing=''
  for name in "$@"; do
    command -v "$name" >/dev/null || missing+=" $name"
  done
  [[ -z "$missing" ]] || fail "Missing commands:$missing"
}

# The website buckets refuse the single sign-on role behind the terraform-admin
# profile in ~/.aws/config. This config's profile assumes the terraform-admin role.
use_role_config() {
  local user_config="$HOME/.aws/config" session_block account_id
  session_block=$(awk -v header="[sso-session $sso_session]" '
    $0 == header { found = 1; print; next }
    /^\[/ { found = 0 }
    found
  ' "$user_config") || fail "Can't read $user_config"
  [[ -n "$session_block" ]] || fail "No [sso-session $sso_session] in $user_config"
  account_id=$(AWS_CONFIG_FILE="$user_config" aws configure get sso_account_id --profile "$aws_profile") ||
    fail "No sso_account_id in the $aws_profile profile of $user_config"

  role_config=$(mktemp "${TMPDIR:-/tmp}/sp-deploy-aws-config.XXXXXX")
  trap 'rm -f "$role_config"' EXIT
  cat >"$role_config" <<CONFIG
$session_block

[profile sso-admin]
sso_session = $sso_session
sso_account_id = $account_id
sso_role_name = AdministratorAccess
region = $aws_region

[profile $aws_profile]
role_arn = arn:aws:iam::$account_id:role/$aws_role
source_profile = sso-admin
region = $aws_region
CONFIG
  export AWS_CONFIG_FILE="$role_config"
}

caller_arn() {
  aws sts get-caller-identity --profile "$aws_profile" --query Arn --output text
}

sign_in() {
  local caller
  caller=$(caller_arn) || {
    echo "AWS session not usable -> signing in"
    aws sso login --sso-session "$sso_session" || fail "AWS sign-in failed"
    caller=$(caller_arn) || fail "Can't assume the $aws_role role after signing in"
  }
  [[ "$caller" == *:assumed-role/"$aws_role"/* ]] ||
    fail "Signed in as $caller, not as the $aws_role role"
}

apply_root() (
  cd "$1" &&
    terraform init &&
    terraform apply
)

build_app() (
  cd "$repo_root/app" &&
    npx --yes "$pnpm_spec" install --frozen-lockfile &&
    npx --yes "$pnpm_spec" run build-ci --mode "$build_mode"
)

require_commands awk aws cat git jq mktemp npx pass rm terraform

repo_root=$(git rev-parse --show-toplevel)
pnpm_spec=$(jq -er .packageManager "$repo_root/app/package.json") ||
  fail "No packageManager in $repo_root/app/package.json"

CLOUDFLARE_API_TOKEN=$(pass Cloud/cloudflare/Terraform_Token)
export CLOUDFLARE_API_TOKEN
use_role_config
sign_in

echo "Deploying to $provider/$env"

apply_root "$repo_root/.iac/infra_base/$provider/envs/$env"
# The App root uploads app/build, so the build must finish before its plan.
build_app
apply_root "$repo_root/.iac/infra_app/$provider/envs/$env"
