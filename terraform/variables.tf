variable "student_identifier" {
  description = "NIM atau kode kelompok"
  type        = string
  default     = "lab6"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/mk40_iac_key.pub"
}

variable "ssh_port" {
  type    = number
  default = 2222
}

variable "app_port" {
  type    = number
  default = 8080
}
