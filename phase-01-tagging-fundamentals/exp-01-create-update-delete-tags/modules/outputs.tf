output "bucket_id" {
  value = aws_s3_bucket.this.id
}

output "bucket_arn" {
  value = aws_s3_bucket.this.arn
}

output "tags_all" {
  value = aws_s3_bucket.this.tags_all
}