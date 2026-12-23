variable "harbor_url" {
  description = "Dirección de Harbor"
  type        = string
  default     = "http://harbor.local"
}

variable "harbor_admin_password" {
  description = "Contraseña del usuario admin (usar TF_VAR_harbor_admin_password)"
  type        = string
  sensitive   = true
}
