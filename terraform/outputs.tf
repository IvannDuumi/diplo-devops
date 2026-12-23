output "robot_usuario" {
  description = "Valor para el secret HARBOR_USER"
  value       = harbor_robot_account.ci.full_name
}

output "robot_password" {
  description = "Valor para el secret HARBOR_PASSWORD"
  value       = harbor_robot_account.ci.secret
  sensitive   = true
}
