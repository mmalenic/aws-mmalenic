# aws-mmalenic

An AWS account setup for the mmalenic organisation that configures Amazon Bedrock. There are two accounts as part of
this setup, the management account and a bedrock specific account. Budget alerts are configured to cut off the bedrock
account after a certain amount of spending.

## Project Layout

- `backend/`: the S3 bucket for `org/`'s state.
- `org/`: the management account, organization, `bedrock` account, IAM Identity Center user and permission sets,
  centralised root access, and budget alerts.
- `clients/`: client configuration for coding agents like Claude Code or Pi.

## Prerequisites

- Terraform 1.10 or later, and AWS CLI 2.43.1 or later.
- Your IAM Identity Center password and MFA device. If Identity Center isn't available, the fallback is the management
  account's root user.

### Local setup

The scripts set up local aliases and profiles:

```sh
clients/aws-profiles.sh                                                # writes the AWS profiles
echo 'source ~/projects/aws-mmalenic/clients/aliases.sh' >> ~/.zshrc   # or ~/.bashrc
```

The local aliases provide example configs for coding agents like Claude Code, Codex, opencode, pi, Hermes Agent and Kilo
Code. The profiles add the necessary AWS profiles that alises can use through the bedrock account, including:

| Profile                  | Description                                      |
| ------------------------ | ------------------------------------------------ |
| `mmalenic_admin`         | `AdministratorAccess` in the management account. |
| `mmalenic_bedrock`       | `BedrockInference` in the `bedrock` account.     |
| `mmalenic_bedrock_admin` | `AdministratorAccess` in the `bedrock` account.  |

They share the `mmalenic` sso-session.

Sign in with `mmalenic-login`. The pi and Kilo Code aliases need [Granted](https://granted.dev), as they use it to get
credentials each time they run, and it signs in when needed. The other aliases use the profile, so to sign in to those
with Granted, export its token to `~/.aws/sso/cache`:

```sh
granted settings set --setting ExportSSOToken --value true
assume mmalenic_bedrock
```

## Deploy steps

Use terraform to deploy the backend first, and then the org. The `org/terraform.tfvars`, `org/backend.hcl` and
`backend/terraform.tfvars` should be filled in before deploying.

The management account in `org/terraform.tfvars` is an existing account that becomes the organization's management
account. Identity Center can only be turned on once the organization exists, so a new account needs temporary admin
credentials in the shell for the first steps, such as an IAM user deleted afterwards.

1. Create the state bucket with `backend/`, then write `org/backend.hcl` from its output:

   ```sh
   terraform -chdir=backend init
   terraform -chdir=backend apply
   terraform -chdir=backend output -raw backend_config > org/backend.hcl
   ```

2. Apply `org/`:

   ```sh
   terraform -chdir=org init -backend-config=backend.hcl
   terraform -chdir=org apply
   ```

3. Turn on IAM Identity Center. AWS has no API for this, so it's a manual console step.
4. Fill in `identity_center_user` in `org/terraform.tfvars` and apply `org/` again, as in step 2.
5. Run `clients/aws-profiles.sh` followed by `mmalenic-login`.

Confirm the emails AWS sends to the alert addresses. If this is a new organisation you may have to re-apply `org/` until
the AI cost budget is created fully, as AWS doesn't immediately recognise the new account and requires it exist to
create the budget.

## Spending limit

The deployment enforces two automatic spending limits, one using AWS budgets directly and another using the AI cost
budget. Both are needed because the AWS budgets lags behind multiple hours, whereas the AI cost budget is only a few
minutes delayed. Together these block bedrock API calls on the bedrock account after the limit is reached. Before that,
emails are sent at 50% and 100% of the limit.

## Development

[pre-commit](https://pre-commit.com/) is used to run checks:

```sh
pre-commit install && pre-commit run --all-files
```

## Notes

- The `org/` state is in the S3 bucket from `backend/` which costs cents per month.
- `backend/` keeps its own state locally, since it creates the bucket the other state goes in. It's only needed again to
  change the bucket. On a machine without the state, import the bucket with
  `terraform -chdir=backend apply -var import_bucket=true`.
- The organization and the member account have `prevent_destroy` set meaning that closing an account is a manual console
  step.
- Member accounts have no root user credentials.
