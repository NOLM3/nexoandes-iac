variable "name_prefix" {
  description = "Prefijo de los recursos heredados de U2 (ALB, target group, security groups y Launch Template)."
  type        = string
}

variable "name_prefix_u3" {
  description = "Prefijo de los recursos nuevos de U3 (bucket, ASG, política, alarma y panel)."
  type        = string
}

variable "aws_region" {
  description = "Región del despliegue. La plantilla la compara con la metadata de la instancia."
  type        = string
}

variable "vpc_id" {
  description = "ID de la VPC. Lo entrega el módulo de red."
  type        = string
}

variable "subnet_ids" {
  description = "Subredes del ALB y del ASG, en dos zonas. Las entrega el módulo de red."
  type        = list(string)
}

variable "ami_id" {
  description = "AMI fija de Ubuntu 24.04 del Launch Template."
  type        = string
}

variable "instance_type" {
  description = "Tipo de instancia."
  type        = string
}

variable "instance_profile_name" {
  description = "Perfil de instancia autorizado del Learner Lab."
  type        = string
}

variable "template_path" {
  description = "Ruta de la plantilla docente user_data_u3.sh.tpl."
  type        = string
}

variable "portal_config" {
  description = "Parámetros del Portal que no dependen de recursos. El módulo agrega los que sí dependen."
  type        = any
}

variable "app_version" {
  description = "Versión del Portal, para etiquetar las instancias."
  type        = string
}

variable "build_ref" {
  description = "Referencia del artefacto, para etiquetar las instancias."
  type        = string
}

variable "habilitar_asg" {
  description = "Si es true, crea el ASG y su política de escalamiento."
  type        = bool
}

variable "min_capacity" {
  description = "Capacidad inicial y mínima del ASG."
  type        = number
}

variable "max_capacity" {
  description = "Capacidad máxima del ASG."
  type        = number
}

variable "cpu_target" {
  description = "Objetivo de CPU promedio del ASG para la política de seguimiento."
  type        = number
}

variable "tags_u3" {
  description = "Etiquetas de los recursos nuevos de U3 y de las instancias y volúmenes que crea el ASG."
  type        = map(string)
}
