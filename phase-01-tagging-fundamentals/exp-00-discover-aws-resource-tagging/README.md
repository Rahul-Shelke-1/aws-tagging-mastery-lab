# Experiment 00: Discover AWS Resource Tagging

## Scenario
You have an AWS resource (starting with an S3 bucket), and you want to understand what metadata it carries, how tag keys and values work, how to inspect and mutate tags, and how tagging support varies across AWS services and resources.

## Learning Outcomes
- **What is a tag?** A key-value metadata label attached to an AWS resource for organization, cost allocation, automation, and access control.
- **What is a tag key & tag value?** The `key` is the label name (case-sensitive in AWS; avoid special characters that break policies or emulators), and the `value` is the metadata string associated with that key.
- **What makes tags useful?** Cost tracking/allocation, environment/ownership identification, lifecycle/cleanup scripts, and Attribute-Based Access Control (ABAC).
- **Which resources support tags?** Tagging support, APIs, and enforcement vary by AWS service and resource type (some resources support tags at creation, some require separate tag APIs, and some do not support tags at all).
- **How tags are represented in AWS?** In OpenTofu/Terraform as `map(string)` (`tags` and computed `tags_all` including provider `default_tags`); in AWS APIs/CLI often as lists of `{"Key": "...", "Value": "..."}` pairs or service-specific structures (such as S3 `TagSet`).

## Terraform / OpenTofu Reference
```hcl
resource "aws_s3_bucket" "lab" {
  bucket = var.bucket_name

  tags = {
    Name        = "iam-tagging-lab"
    Environment = "dev"
  }
}

```

## Tasks & Verification

1. **Create a taggable resource & apply tags**
* Run OpenTofu in `environments/local` (Floci) or `environments/dev` (AWS) with your `*.tfvars` file to create the bucket and apply tags.

2. **Add, update, and remove tags**
* Modify `tags` (add a new key, change an existing value, remove a key) and run `tofu plan` / `tofu apply` to observe in-place updates vs. replacements.

3. **Inspect tags via AWS CLI**
* Against real AWS (`dev`):
```bash
aws s3api get-bucket-tagging \
  --bucket <your-unique-lab-bucket-name> \
  --profile <profile-name>

```
* Against local Floci (`local`):
```bash
aws s3api get-bucket-tagging \
  --bucket <your-unique-lab-bucket-name> \
  --endpoint-url http://localhost:4566

```
4. **Inspect tags in the AWS Console (`dev`)**
* Open the S3 console in your `dev` account/region, select the bucket, and check the **Properties → Tags** section.

5. **Compare service/resource tagging behavior & `local` vs. `dev**`
* Note any differences between how Floci emulates S3 tagging and how AWS behaves (for example, `tags_all`, default tags, or error handling when no tags exist).

## Cleanup

Always destroy test resources when finished (`tofu destroy -var-file="terraform.tfvars"` or `tofu.tfvars`), and verify the bucket is removed in AWS / Floci.

### Quick Tips for Using This in Your Repo
* **Match your variable file name:** Earlier turns showed `tofu.tfvars` in `exp-00` and `terraform.tfvars` in your latest directory tree—standardize on one name per environment and keep `*.tfvars.example` tracked while ignoring real `*.tfvars` and state files[cite: 1, 4].
* **Record observations as you run it:** Fill in a short **Observations** section in this `README.md` right after running `local` and `dev` so you have concrete notes on `get-bucket-tagging` output and any Floci vs. AWS differences.