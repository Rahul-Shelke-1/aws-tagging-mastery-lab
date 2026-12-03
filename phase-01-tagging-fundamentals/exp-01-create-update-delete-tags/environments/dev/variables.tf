variable "aws_region" {
  type    = string
  default = "ap-south-1"
}

variable "aws_profile" {
  type = string
}

variable "environment" {
  type    = string
  default = "dev"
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