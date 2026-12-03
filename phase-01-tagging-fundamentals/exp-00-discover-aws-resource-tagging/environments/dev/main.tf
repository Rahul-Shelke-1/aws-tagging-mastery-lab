module "simple_bucket" {
  source = "../../modules"

  bucket_name = var.bucket_name
  tags        = var.tags
}