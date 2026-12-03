output "bucket_id" {
  description = "Name/ID of the created S3 bucket"
  value       = aws_s3_bucket.this.id
}

output "bucket_arn" {
  description = "ARN of the created S3 bucket"
  value       = aws_s3_bucket.this.arn
}

output "bucket_tags_all" {
  description = "All tags (including provider default_tags) applied to the S3 bucket"
  value       = aws_s3_bucket.this.tags_all
}