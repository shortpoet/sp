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

[[ "$provider" != "aws" ]] && {
  echo "Only AWS is supported at this time" >&2
  exit 1
}

case "$env" in
  dev) build_mode='development' ;;
  uat) build_mode='uat' ;;
  prod) build_mode='production' ;;
  *)
    echo "Unknown environment: $env (use dev, uat or prod)" >&2
    exit 1
    ;;
esac

repo_root=$(git rev-parse --show-toplevel)
aws_profile='terraform-admin'

login_aws() {
  echo "AWS session not usable -> signing in"
  aws sso login --sso-session shortpoet
}

provider_credentials_check() {
  CLOUDFLARE_API_TOKEN=$(pass Cloud/cloudflare/Terraform_Token)
  export CLOUDFLARE_API_TOKEN
  aws sts get-caller-identity --profile "$aws_profile" >/dev/null || login_aws
}

apply_root() (
  cd "$1" &&
    terraform init &&
    terraform apply
)

build_app() (
  cd "$repo_root/app" &&
    pnpm install --frozen-lockfile &&
    pnpm run build-ci --mode "$build_mode"
)

provider_credentials_check

echo "Deploying to $provider/$env"

apply_root "$repo_root/.iac/infra_base/$provider/envs/$env"
# The App root uploads app/build, so the build must finish before its plan.
build_app
apply_root "$repo_root/.iac/infra_app/$provider/envs/$env"
