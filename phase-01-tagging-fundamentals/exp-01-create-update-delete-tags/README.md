# Experiment 01: Create, Update, and Delete Resource Tags

## Objective

Understand the end-to-end lifecycle of AWS resource tags managed through OpenTofu/Terraform—specifically how provider-level `default_tags` merge with resource-level `tags`, and how adding, updating (such as changing `Owner`), and removing tags affects resource state without replacing the underlying resource.

## Scenario

An S3 bucket (`exp-01-tag-lifecycle-demo`) is provisioned with provider `default_tags` (`Environment`, `Project`, `ManagedBy`) and resource-specific tags (`Experiment`, `Owner = "data-team"`). The platform team needs to:

1. Create the resource with initial metadata.
2. Add a new resource tag (e.g., `CostCenter` or `Team`).
3. Update an existing tag value (`Owner` changed from `"data-team"` to `"ml-platform"`).
4. Remove an obsolete tag from the resource map.
5. Inspect `tofu plan` at each stage to confirm whether OpenTofu performs an **in-place update** (`~`) or **replaces** (`-/+`) the resource.

## Learning Outcomes

* **Tag Lifecycle Management:** How OpenTofu/Terraform tracks tag additions, value mutations, and key removals in state.
* **In-Place Update vs. Replacement:** How to read `tofu plan` diffs (`~ update in-place` vs. `-/+ destroy and then create replacement`) during tag updates.
* **Provider `default_tags` vs. Resource `tags`:** How provider-level `default_tags` (`Environment`, `Project`, `ManagedBy`) combine with resource-level `tags` into `tags_all`.
* **AWS-Side Verification:** How to verify applied tags directly via the AWS / Floci S3 tagging API (`get-bucket-tagging`).

## Directory Structure

```text
exp-01-create-update-delete-tags/
├── README.md
├── environments/
│   ├── dev/
│   │   ├── main.tf
│   │   ├── provider.tf
│   │   ├── terraform.tfvars
│   │   ├── terraform.tfvars.example
│   │   └── variables.tf
│   └── local/
│       ├── main.tf
│       ├── provider.tf
│       ├── terraform.tfvars
│       ├── terraform.tfvars.example
│       └── variables.tf
└── modules/
    ├── main.tf
    ├── outputs.tf
    └── variables.tf
```

## Configuration Overview

### Module Call (`environments/{dev,local}/main.tf`)

```hcl
module "simple_bucket" {
  source = "../../modules"

  bucket_name = var.bucket_name
  tags        = var.tags
}
```

### Provider Default Tags (`environments/dev/provider.tf`)

```hcl
provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile

  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = var.managed_by
    }
  }
}
```

*(Note: `environments/local/provider.tf` points to the local Floci endpoint `http://localhost:4566` with local test credentials and `skip_*` flags while applying the same `default_tags` pattern.)*

## Prerequisites

* OpenTofu (or Terraform) installed.
* AWS CLI installed.
* For **`local`**: Docker Compose running Floci on `http://localhost:4566`.
* For **`dev`**: Active AWS SSO session (`aws sso login --profile "terraform-sandbox-tofu-dev"`) verified with `aws sts get-caller-identity`.

## Step-by-Step Execution & Lifecycle Walkthrough

Navigate to your target environment (`environments/local` or `environments/dev`) and initialize OpenTofu:

```bash
tofu init
```

### Step 1: Create Resource with Initial Tags

Configure `terraform.tfvars` with the initial `Owner = "data-team"` tag:

```hcl
aws_profile = "terraform-sandbox-tofu-dev"
bucket_name = "exp-01-tag-lifecycle-demo"

tags = {
  Experiment = "exp-01-create-update-delete-tags"
  Owner      = "data-team"
}
```

Run `plan` and `apply`:

```bash
tofu plan -var-file="terraform.tfvars"
tofu apply -var-file="terraform.tfvars"
```

* **Expected Plan Behavior:** `+ create` (`module.simple_bucket.aws_s3_bucket.this` will be created).
* **Resulting Tags (`tags_all`):**
  * Provider `default_tags`: `Environment = "dev"`, `Project = "aws-tagging-mastery-lab"`, `ManagedBy = "opentofu"`
  * Resource `tags`: `Experiment = "exp-01-create-update-delete-tags"`, `Owner = "data-team"`

### Step 2: Add a New Tag

Add a new key (e.g., `CostCenter = "ml-platform-01"`) to `tags` in `terraform.tfvars`:

```hcl
aws_profile = "terraform-sandbox-tofu-dev"
bucket_name = "exp-01-tag-lifecycle-demo"

tags = {
  Experiment = "exp-01-create-update-delete-tags"
  Owner      = "data-team"
  CostCenter = "ml-platform-01"
}
```

```bash
tofu plan -var-file="terraform.tfvars"
tofu apply -var-file="terraform.tfvars"
```

* **Expected Plan Behavior:** `~ update in-place` showing `+ "CostCenter" = "ml-platform-01"` added to `tags` and `tags_all`.

### Step 3: Change an Existing Tag Value (`Owner`: `data-team` $\rightarrow$ `ml-platform`)

Update `Owner` in `terraform.tfvars` from `"data-team"` to `"ml-platform"`:

```hcl
aws_profile = "terraform-sandbox-tofu-dev"
bucket_name = "exp-01-tag-lifecycle-demo"

tags = {
  Experiment = "exp-01-create-update-delete-tags"
  Owner      = "ml-platform"
  CostCenter = "ml-platform-01"
}
```

```bash
tofu plan -var-file="terraform.tfvars"
tofu apply -var-file="terraform.tfvars"
```

* **Expected Plan Behavior:** `~ update in-place` showing `"Owner" = "data-team" -> "ml-platform"` in both `tags` and `tags_all`. The S3 bucket is modified in place without replacement (`-/+`).

### Step 4: Remove a Tag (`CostCenter`)

Remove `CostCenter` from `tags` in `terraform.tfvars`:

```hcl
aws_profile = "terraform-sandbox-tofu-dev"
bucket_name = "exp-01-tag-lifecycle-demo"

tags = {
  Experiment = "exp-01-create-update-delete-tags"
  Owner      = "ml-platform"
}
```

```bash
tofu plan -var-file="terraform.tfvars"
tofu apply -var-file="terraform.tfvars"
```

* **Expected Plan Behavior:** `~ update in-place` showing `- "CostCenter" = "ml-platform-01" -> null`.

## Verification

Inspect the bucket tags directly via AWS CLI after each `apply` step:

**Against `local` (Floci):**

```bash
aws s3api get-bucket-tagging \
  --bucket exp-01-tag-lifecycle-demo \
  --endpoint-url http://localhost:4566
```

**Against `dev` (AWS):**

```bash
aws s3api get-bucket-tagging \
  --bucket exp-01-tag-lifecycle-demo \
  --profile "terraform-sandbox-tofu-dev"
```

### Validation Checklist

* [x] Step 1: Bucket created with `default_tags` (`Environment`, `Project`, `ManagedBy`) + resource `tags` (`Experiment`, `Owner = "data-team"`).
* [x] Step 2: New tag (`CostCenter`) added via in-place update (`~`).
* [x] Step 3: `Owner` updated from `"data-team"` to `"ml-platform"` via in-place update (`~`) without bucket replacement.
* [x] Step 4: `CostCenter` removed (`-> null`) via in-place update (`~`).
* [x] AWS CLI `get-bucket-tagging` output matches OpenTofu `tags_all` at every step.

## Key Learnings

1. **Tag updates on `aws_s3_bucket` are in-place (`~`):** Adding, editing (`Owner`), or removing tags invokes the S3 tagging API without destroying and recreating the bucket.
2. **Provider `default_tags` merge automatically:** `Environment`, `Project`, and `ManagedBy` defined on the AWS provider appear in `tags_all` alongside resource-level `tags` without needing to repeat them in `terraform.tfvars`.
3. **Key collisions override defaults:** If a key defined in `default_tags` (such as `Project`) is also passed in resource `tags`, the resource-level value takes precedence for that resource.
4. **Plan inspection is mandatory:** Always verify whether `tofu plan` reports `~ update in-place` or `-/+ replace` before applying tag changes across AWS services.

## Cleanup

Destroy the test bucket after completing all lifecycle steps and confirm removal:

```bash
tofu destroy -var-file="terraform.tfvars"
```