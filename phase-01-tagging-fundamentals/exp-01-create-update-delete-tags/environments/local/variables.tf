variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "environment" {
  type    = string
  default = "local"
}

variable "project_name" {
  type    = string
  default = "aws-tagging-mastery-lab"
}

variable "managed_by" {
  type    = string
  default = "opentofu"
}

variable "bucket_name" {
  type = string
}

variable "tags" {
  type = map(string)
}