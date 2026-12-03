variable "bucket_name" {
    type = string
    description = "Unique name for the test S3 bucket"
}

variable "tags" {
  type = map(string)
  default = {}
  description = "Resource tags to manage across lifecycle updates"
}