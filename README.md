# aws-mmalenic

An AWS account setup for the mmalenic organisation that configures Amazon Bedrock.
There are two accounts as part of this setup, the management account and a bedrock specific account.
Budget alerts are configured to cut off the bedrock account after a certain amount of spending.

## Project Layout

- `org/`: the management account, organization,`bedrock` account, `admin` user and role, and budget alerts.
- `bedrock-account/`: the `bedrock` account with a dedicated bedrock role.
- `clients/`: client configuration for coding agents like Claude Code or Pi.

## Prerequisites

- Terraform 1.10 or later, and AWS CLI 2.43.1 or later.
- The `admin` user's console password and MFA device.

### Local setup

The scripts set up local aliases and profiles:

```sh
clients/aws-profiles.sh                                # writes the AWS profiles
echo 'source ~/projects/aws-mmalenic/clients/aliases.sh' >> ~/.zshrc   # or ~/.bashrc
```

The local aliases provide example configs for coding agents like Claude Code, Codex, opencode and pi.
The profiles add the necessary AWS profiles that alises can use through the bedrock account, including:

| Profile                  | File                  | Description                                                    |
| ------------------------ | --------------------- | -------------------------------------------------------------- |
| `mmalenic-login`         | `~/.aws/login.config` | The `aws login` session as the IAM user `admin`.               |
| `mmalenic`               | `~/.aws/config`       | Passes the login session's credentials for tools like Granted. |
| `mmalenic_admin`         | `~/.aws/config`       | The `admin` role in the management account.                    |
| `mmalenic_bedrock`       | `~/.aws/config`       | The Bedrock role in the `bedrock` account.                     |
| `mmalenic_bedrock_admin` | `~/.aws/config`       | The `admin` role insider the `bedrock` account for management. |

## Deploy steps

After filling in the real values for the `terraform.tfvars.example` inside the `org` and `bedrock` directories, run
the terraform deployment separately in each directory using credentials for the target account:

```sh
(cd org && terraform init && terraform apply)
(cd bedrock-account && terraform init && terraform apply)
```

The account filled in the `terraform.tfvars` is an existing account that will be converted into an AWS organization.
Any emails sent to the configured email addresses should be confirmed. If this is a new organisation you may have to
re-apply the org terraform until the ai cost budget is created fully as AWS doesn't immediately recognise the new
account and requires it to create the budget.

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

- State is kept locally in each stack under `terraform.tfstate` to avoid costs on S3.
- The organization and the member account have `prevent_destroy` set meaning that closing an account is a manual console step.
