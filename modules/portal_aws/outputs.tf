output "alb_dns_name" {
  description = "DNS del ALB."
  value       = aws_lb.this.dns_name
}

output "target_group_arn" {
  description = "ARN del target group."
  value       = aws_lb_target_group.this.arn
}

output "asg_name" {
  description = "Nombre estable del ASG. Es una entrada de la plantilla, por eso no depende del recurso."
  value       = local.asg_name
}

output "launch_template_id" {
  description = "ID del Launch Template."
  value       = aws_launch_template.this.id
}

output "launch_template_version" {
  description = "Última versión del Launch Template."
  value       = aws_launch_template.this.latest_version
}

output "control_bucket" {
  description = "Bucket S3 privado de coordinación."
  value       = aws_s3_bucket.control.bucket
}

output "control_prefix" {
  description = "Prefijo de control común a todas las instancias."
  value       = local.control_prefix
}

output "dashboard_name" {
  description = "Nombre del panel de CloudWatch."
  value       = aws_cloudwatch_dashboard.this.dashboard_name
}

output "user_data_gzip_bytes" {
  description = "Tamaño del user data comprimido, antes de Base64."
  value       = floor(length(local.user_data_b64) * 3 / 4)
}

output "escalamiento" {
  description = "Resumen del controlador: si el ASG existe, su tipo de salud, su máximo y el tipo de política."
  value = {
    asg_creado        = length(aws_autoscaling_group.this) == 1
    health_check_type = one(aws_autoscaling_group.this[*].health_check_type)
    max_size          = one(aws_autoscaling_group.this[*].max_size)
    policy_type       = one(aws_autoscaling_policy.cpu[*].policy_type)
  }
}
