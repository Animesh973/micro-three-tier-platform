# Veridox AWS platform

The Terraform workflow deploys infrastructure to separate `dev` and `prod` workspaces. It applies the platform first, then dispatches the application workflow with the environment's ECR repository URL, image tag, and frontend/backend Auto Scaling Group names. The application workflow builds and publishes both images, then refreshes the matching groups.

## Production approval

In the platform GitHub repository, create a `prod` environment and configure required reviewers under **Settings → Environments**. Configure the same protection in the application repository's `prod` environment. Platform apply/destroy and application deployment jobs reference these environments; the approval rules must be configured in GitHub settings.

The platform workflow also needs:

- `AWS_ACCESS_KEY_ID` and `AWS_SECRET_ACCESS_KEY` repository secrets.
- `APPLICATION_REPOSITORY` as a repository variable, in `owner/repository` format.
- `APPLICATION_DISPATCH_TOKENS` as a secret with permission to dispatch `platform-ready` to the application repository.

The application repository needs the AWS credential secrets used to publish ECR images and start Auto Scaling instance refreshes.

## SNS OTP email delivery

Each Terraform environment creates one persistent OTP topic, separate from the CloudWatch alerts topic. Terraform passes that stable topic ARN to backend instances, and the backend instance role is scoped to the OTP topic and its subscriptions. The application creates one filtered email subscription per user; a user must confirm SNS's subscription email before login OTPs are sent. OTP publishes include the MongoDB user ID as a message attribute, and SNS filter policies route each code only to the matching subscription.

Native SNS email uses AWS's sender identity and does not support a custom verified From address. The OTP topic is created once per environment, not per login. The `sns_otp_topic_arn` Terraform output exposes its ARN.

## Destroying an environment

The PowerShell script plans the destruction, displays the plan, verifies the AWS account, and requires an exact confirmation before applying it. It refuses to create a missing workspace or destroy an empty state.
Destroying an environment permanently deletes its EFS PDF files and ECR images.

```powershell
$env:EXPECTED_AWS_ACCOUNT_ID = "<the AWS account ID to target>"
.\scripts\destroy-platform.ps1 -Environment dev
.\scripts\destroy-platform.ps1 -Environment prod
.\scripts\destroy-platform.ps1 -Environment all
```

`all` asks for confirmation separately for each environment. The script destroys resources tracked by the selected Terraform workspace, including the VPC and its resources, ALBs, ECR repository and images, EFS, EC2 Auto Scaling Groups and instances, IAM resources, and monitoring resources.

It intentionally leaves the S3 Terraform state bucket in place so state remains available, and does not delete MongoDB Atlas or manually managed SSM parameters because they are not provisioned by this Terraform stack. If an older deployment is still tracked in Terraform's `default` workspace, this script will not touch it; review and migrate or destroy that state separately rather than creating duplicate workspaces blindly.
