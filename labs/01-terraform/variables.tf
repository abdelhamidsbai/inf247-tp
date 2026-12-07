variable "k3s_version" {
  description = "Tag de l’image K3s utilisée sur les deux nœuds."
  type        = string
}

variable "api_port" {
  description = "Port local du Codespace pour joindre l’API Kubernetes."
  type        = number
}
