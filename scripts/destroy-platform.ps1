[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("dev", "prod", "all")]
    [string]$Environment
)

$ErrorActionPreference = "Stop"
$platformDirectory = Split-Path -Parent $PSScriptRoot
$planDirectory = Join-Path ([System.IO.Path]::GetTempPath()) "veridox-destroy-$([guid]::NewGuid().ToString('N'))"
$locationPushed = $false

function Invoke-Terraform {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Arguments)

    & terraform @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "Terraform command failed: terraform $($Arguments -join ' ')"
    }
}

try {
    if ([string]::IsNullOrWhiteSpace($env:EXPECTED_AWS_ACCOUNT_ID)) {
        throw "Set EXPECTED_AWS_ACCOUNT_ID to the AWS account you intend to destroy."
    }

    Push-Location $platformDirectory
    $locationPushed = $true
    New-Item -ItemType Directory -Path $planDirectory -Force | Out-Null

    $accountId = & aws sts get-caller-identity --query Account --output text
    if ($LASTEXITCODE -ne 0) {
        throw "Unable to identify the AWS account. Configure AWS CLI credentials first."
    }
    if ($accountId -ne $env:EXPECTED_AWS_ACCOUNT_ID) {
        throw "AWS account mismatch: expected $env:EXPECTED_AWS_ACCOUNT_ID but credentials target $accountId."
    }

    Invoke-Terraform init -input=false

    if ($Environment -eq "all") {
        $environments = @("dev", "prod")
    }
    else {
        $environments = @($Environment)
    }

    foreach ($targetEnvironment in $environments) {
        $workspaceOutput = Invoke-Terraform workspace list -no-color
        $workspaceNames = @($workspaceOutput | ForEach-Object { ($_ -replace '^\*\s*', '').Trim() })
        if ($workspaceNames -notcontains $targetEnvironment) {
            throw "Terraform workspace '$targetEnvironment' does not exist. No resources were destroyed."
        }

        Invoke-Terraform workspace select $targetEnvironment
        $stateResources = Invoke-Terraform state list
        if ([string]::IsNullOrWhiteSpace(($stateResources -join ""))) {
            throw "Workspace '$targetEnvironment' has no tracked resources. No resources were destroyed."
        }

        $planPath = Join-Path $planDirectory "destroy-$targetEnvironment.tfplan"
        Invoke-Terraform plan -destroy -input=false -no-color `
            "-var-file=environments/$targetEnvironment.tfvars" `
            "-out=$planPath"

        Invoke-Terraform show -no-color $planPath
        Write-Warning "Destroying this environment permanently deletes its EFS PDF files and ECR images."
        $confirmation = "DESTROY veridox $targetEnvironment account $accountId"
        $answer = Read-Host "Review the plan above. Type '$confirmation' to continue"
        if ($answer -cne $confirmation) {
            throw "Confirmation did not match. No Terraform destroy was applied."
        }

        Invoke-Terraform apply -input=false $planPath
        Write-Output "Terraform-managed $targetEnvironment resources have been destroyed."
    }

    Write-Output "The Terraform state bucket, MongoDB Atlas, and manually managed SSM parameters were not deleted."
}
finally {
    if (Test-Path -LiteralPath $planDirectory) {
        Remove-Item -LiteralPath $planDirectory -Recurse -Force
    }
    if ($locationPushed) {
        Pop-Location
    }
}
