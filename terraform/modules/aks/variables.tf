variable "name_prefix" {
  type = string
}

variable "name_suffix" {
  description = "Random suffix that keeps the ACR name globally unique"
  type        = string
}

variable "location" {
  type = string
}

variable "resource_group_name" {
  type = string
}

variable "subnet_id" {
  description = "Subnet for the AKS node pool"
  type        = string
}

variable "node_vm_size" {
  type    = string
  default = "Standard_B2s"
}

variable "tags" {
  type    = map(string)
  default = {}
}
