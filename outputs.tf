output "name_prefix" {
  description = "Prefijo de los recursos heredados de U2."
  value       = local.name_prefix
}

output "name_prefix_u3" {
  description = "Prefijo de los recursos nuevos de U3."
  value       = local.name_prefix_u3
}

output "vpc_id" {
  description = "ID de la VPC."
  value       = module.network.vpc_id
}

output "vpc_cidr" {
  description = "Rango de la VPC."
  value       = local.vpc_cidr
}

output "subnet_cidrs" {
  description = "Rangos de las subredes A y B."
  value       = module.network.subnet_cidrs
}

output "alb_dns_name" {
  description = "DNS del ALB: endpoint único del Portal en AWS."
  value       = module.portal.alb_dns_name
}

output "portal_url" {
  description = "URL HTTP del Portal a través del ALB."
  value       = "http://${module.portal.alb_dns_name}"
}

output "target_group_arn" {
  description = "ARN del target group, para consultar la salud de los destinos."
  value       = module.portal.target_group_arn
}

output "asg_name" {
  description = "Nombre estable del Auto Scaling Group."
  value       = module.portal.asg_name
}

output "asg_habilitado" {
  description = "Etapa del despliegue: true si el ASG y su política existen."
  value       = var.habilitar_asg
}

output "capacidad" {
  description = "Capacidad declarada: mínima/inicial, máxima, reserva de reemplazo y límite del curso."
  value = {
    minima  = var.min_capacity
    maxima  = var.max_capacity
    reserva = var.replacement_reserve
    limite  = 6
  }
}

output "cpu_target" {
  description = "Objetivo de CPU promedio de la política de seguimiento."
  value       = var.cpu_target
}

output "launch_template_id" {
  description = "ID del Launch Template."
  value       = module.portal.launch_template_id
}

output "launch_template_version" {
  description = "Última versión del Launch Template."
  value       = module.portal.launch_template_version
}

output "control_bucket" {
  description = "Bucket S3 privado de coordinación del Portal, distinto del backend de Terraform."
  value       = module.portal.control_bucket
}

output "control_prefix" {
  description = "Prefijo de control común a todas las instancias. Aquí se carga operator.json fuera del pipeline."
  value       = module.portal.control_prefix
}

output "dashboard_name" {
  description = "Nombre del panel de CloudWatch."
  value       = module.portal.dashboard_name
}

output "app_version" {
  description = "Versión del Portal configurada en el código."
  value       = var.app_version
}

output "build_ref" {
  description = "Referencia del artefacto desplegado."
  value       = var.build_ref
}

output "ami_id" {
  description = "AMI usada por el Launch Template."
  value       = var.ami_id
}

output "bootstrap_gzip_bytes" {
  description = "Tamaño del user data comprimido con gzip, antes de Base64. Debe ser menor a 16384 bytes, el límite de EC2."
  value       = module.portal.user_data_gzip_bytes
}

output "escalamiento" {
  description = "Resumen del controlador de capacidad y remediación: ASG creado, salud, máximo y política."
  value       = module.portal.escalamiento
}
