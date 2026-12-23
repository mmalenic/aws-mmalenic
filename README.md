# aws-mmalenic

An AWS account setup for the mmalenic organisation that configures Amazon Bedrock.
There are two accounts as part of this setup, the management account and a bedrock specific account.
Budget alerts are configured to cut off the bedrock account after a certain amount of spending.

## Project Layout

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
clients/aws-profiles.sh                                # writes the AWS profiles
echo 'source ~/projects/aws-mmalenic/clients/aliases.sh' >> ~/.zshrc   # or ~/.bashrc
```

The local aliases provide example configs for coding agents like Claude Code, Codex, opencode and pi.
The profiles add the necessary AWS profiles that alises can use through the bedrock account, including:

| Profile                  | Description                                      |
| ------------------------ | ------------------------------------------------ |
| `mmalenic_admin`         | `AdministratorAccess` in the management account. |
| `mmalenic_bedrock`       | `BedrockInference` in the `bedrock` account.     |
| `mmalenic_bedrock_admin` | `AdministratorAccess` in the `bedrock` account.  |

They share the `mmalenic` sso-session.

## Deploy steps

Fill in `org/terraform.tfvars` from `org/terraform.tfvars.example`. The management account in it is an existing
account that becomes the organization's management account. Identity Center can only be turned on once the
organization exists, so a new account needs temporary admin credentials for the first steps, such as an IAM user
deleted afterwards.

1. Apply `org/`: `(cd org && terraform init && terraform apply)`.
2. Turn on IAM Identity Center. AWS has no API for this, so it's a console step: open
   **IAM Identity Center**, choose **Enable** and pick **Single-Region instance**.
   Then under **Settings**, **Authentication**, **Standard authentication**, choose **Configure** and turn on
   **Send email OTP**, so that the user Terraform creates can set a password. MFA is on by default.
3. Fill in `identity_center_user` in `org/terraform.tfvars` and apply `org/` again, as in step 1.
4. Run `clients/aws-profiles.sh`, then `mmalenic-login`. The first sign-in emails a code to set a password, then
   asks for MFA.

Confirm the emails AWS sends to the alert addresses. If this
is a new organisation you may have to re-apply `org/` until the AI cost budget is created fully, as AWS doesn't
immediately recognise the new account and requires it to create the budget.

## Spending limit

The deployment enforces two automatic spending limits, one using AWS budgets directly and another using the AI cost budget.
Both are needed because the AWS budgets lags behind multiple hours, whereas the AI cost budget is only a few minutes delayed.
Together these block bedrock API calls on the bedrock account after the limit is reached. Before that, emails are sent at 50% and
100% of the limit.

## Development

[pre-commit](https://pre-commit.com/) is used to run checks:

```sh
pre-commit install && pre-commit run --all-files
```

## Notes

- State is kept locally in `org/terraform.tfstate` to avoid costs on S3.
- The organization and the member account have `prevent_destroy` set meaning that closing an account is a manual console step.
- Member accounts have no root user credentials.
