variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-central-1"
}

variable "student_id" {
  description = "Surname in Latin letters, added to resource names"
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9-]{2,20}$", var.student_id))
    error_message = "Use 2-20 characters: a-z, 0-9 or a hyphen."
  }
}

variable "my_ip_cidr" {
  description = "Your public IP address as x.x.x.x/32 (for SSH)"
  type        = string

  validation {
    condition     = can(cidrhost(var.my_ip_cidr, 0)) && endswith(var.my_ip_cidr, "/32")
    error_message = "Provide a single address as x.x.x.x/32."
  }
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  type    = string
  default = "10.0.1.0/24"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"

  validation {
    condition     = var.instance_type == "t3.micro"
    error_message = "Only t3.micro is allowed in this lab."
  }
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/tf-lab.pub"
}
