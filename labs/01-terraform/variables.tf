variable "port" {
  description = "Port d'accès au catalogue sur le Codespace."
  type        = number

  validation {
    condition     = var.port >= 1024 && var.port <= 65535 && floor(var.port) == var.port
    error_message = "Le port doit être un entier de 1024 à 65535."
  }
}
