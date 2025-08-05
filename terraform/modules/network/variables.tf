variable "project" {
  description = "Nom du projet"
  type        = string
}

variable "vpc_cidr" {
  description = "CIDR du VPC"
  type        = string
}

variable "public_subnets" {
  description = "Liste des CIDR des subnets publics"
  type        = list(string)
}

variable "azs" {
  description = "Liste des zones de disponibilité"
  type        = list(string)
}


