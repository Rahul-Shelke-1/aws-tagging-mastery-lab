# Experiment Runbook: `local` and `dev` Workflows

This runbook documents the standard end-to-end procedure for executing, testing, and cleaning up experiments in both the `local` (Floci via Docker Compose) and `dev` (real AWS via IAM Identity Center / SSO) environments.

## 1. `local` Environment Workflow (Docker Compose + Floci)

Use the `local` environment to validate OpenTofu syntax, resource creation, tagging behavior, and verification scripts locally before touching real AWS infrastructure.

### Step 1: Start Local Infrastructure (`docker-compose`)

Start the Floci simulator (and optional `floci-ui` if configured) from your project root:

```bash
docker compose up -d
docker compose ps
```

**Expected result:** The `floci` container is running and port `4566` is mapped to `localhost:4566`.

### Step 2: Verify Floci Is Reachable Locally

Before running OpenTofu, confirm that Floci is accepting requests on `http://localhost:4566` and clear any conflicting AWS shell variables that might route requests to real AWS:

```bash
# Clear active real-AWS session variables if present in your current shell
unset AWS_PROFILE AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN

# Verify local Floci endpoint responds
curl -i http://localhost:4566 || aws --endpoint-url=http://localhost:4566 s3 ls
```

- **Expected result:** Floci responds without connection-refused errors.

- **Note (if using an S3 remote backend locally):** Ensure your local state bucket exists in Floci before initializing the backend.

### Step 3: Run the Experiment (`tofu init` → `plan` → `apply`)

Navigate to the experiment's `environments/local` directory and run the standard OpenTofu lifecycle:

```bash
cd "<phase-folder>/<experiment-folder>/environments/local"

tofu init
tofu fmt -check
tofu validate
tofu plan -var-file="tofu.tfvars"
tofu apply -var-file="tofu.tfvars"
```

- **Expected result:** `tofu validate` succeeds, the plan matches intended resources/tags, and `tofu apply` completes without errors.

### Step 4: Test and Verify Created Resources

Inspect OpenTofu outputs, state, and local Floci resource tags/attributes:

```bash
# Check outputs and tracked resources
tofu output
tofu state list

# Verify resource directly against local Floci endpoint (example for S3)
aws --endpoint-url=http://localhost:4566 s3api list-buckets
aws --endpoint-url=http://localhost:4566 s3api get-bucket-tagging --bucket "<bucket-name>"
```

If the experiment includes automated verification scripts (e.g., `tests/*.bash` or `pytest`):

```bash
# Example bash test or pytest against Floci
export FLOCI_ENDPOINT_URL="http://localhost:4566"
# Run your experiment test script here
```

- **Expected result:** Positive checks confirm expected resources and tags exist; negative checks (where applicable) fail as expected.

### Step 5: Clean Up `local` Resources

Destroy all experiment resources once verification is complete:

```bash
tofu destroy -var-file="tofu.tfvars"
```

Verify that state is empty and no leftover resources remain in Floci:

```bash
tofu state list
aws --endpoint-url=http://localhost:4566 s3api list-buckets
```

When finished with local testing for the session, optionally stop the Docker Compose stack:

```bash
docker compose down
```

## 2. `dev` Environment Workflow (Real AWS + SSO / STS)

Use the `dev` environment to verify real AWS service behavior, IAM authorization, and tagging rules in your sandbox AWS account.

## Step 1: Authenticate and Refresh Temporary STS Credentials

Log in via AWS IAM Identity Center (SSO) using your configured named profile:

```bash
aws sso login --profile "<profile-name>"
```

- **Expected result:** Browser authentication succeeds and your local SSO cache is updated with fresh temporary credentials.

### Step 2: Verify Active Caller Identity (`sts get-caller-identity`)

Confirm that your STS token is active and points to the expected sandbox AWS account and assumed role before running OpenTofu:

```bash
aws sts get-caller-identity --profile "<profile-name>"
export AWS_PROFILE="<profile-name>"
```

- **Expected result:** Returns JSON containing your expected `Account`, `UserId`, and `Arn` (for example, `arn:aws:sts::<account-id>:assumed-role/AWSReservedSSO_.../<user>`). Do not proceed if this command fails or returns the wrong account.

### Step 3: Run the Experiment (`tofu init` → `plan` → `apply`)

Navigate to the experiment's `environments/dev` directory, initialize, review the plan carefully, and apply:

```bash
cd "<phase-folder>/<experiment-folder>/environments/dev"

tofu init
tofu fmt -check
tofu validate
tofu plan -var-file="tofu.tfvars"
tofu apply -var-file="tofu.tfvars"
```

- **Expected result:** `tofu plan` shows only the intended resources and tags, and `tofu apply` completes cleanly.

### Step 4: Test and Verify in Real AWS

Verify outputs and inspect the actual AWS resources and tags via AWS CLI or automated test scripts:

```bash
# Inspect OpenTofu outputs and state
tofu output
tofu state list

# Verify resource and tags directly in AWS (example for S3)
aws s3api get-bucket-tagging --bucket "<bucket-name>" --profile "<profile-name>"
```

If running `pytest` or shell verification scripts against `dev`:

```bash
export AWS_PROFILE="<profile-name>"
export AWS_DEFAULT_REGION="ap-south-1"
# Run your experiment verification script or pytest suite
```

- **Expected result:** Real AWS API responses confirm that resources, permissions, and tags match the experiment requirements (including both positive and negative authorization checks).

### Step 5: Clean Up `dev` Resources

Always tear down dev resources immediately after testing to avoid unintended AWS charges or leftover state:

```bash
tofu destroy -var-file="tofu.tfvars"
```

Confirm complete deletion in OpenTofu state and AWS:

```bash
tofu state list
```

- **Expected result:** `tofu destroy` finishes with zero errors, `tofu state list` returns empty, and AWS CLI checks confirm the test resources no longer exist.

## 3. Operational Guardrails

- **Keep secrets and real `.tfvars` out of Git:** Commit `tofu.tfvars.example` with placeholder values, and keep real `tofu.tfvars`, `.terraform/`, and `*.tfstate*` files gitignored.

- **Verify identity before every dev run:** Always confirm aws sts get-caller-identity --profile "<profile-name>" succeeds before running tofu plan or tofu apply.

- **Never leave `dev` resources running:** Run `tofu destroy -var-file="tofu.tfvars"` at the end of every `dev` experiment session.

- **Document behavioral differences:** If local Floci behaves differently from real AWS (such as tag enforcement, IAM evaluation, or service quirks), record it in the experiment's `README.md`.