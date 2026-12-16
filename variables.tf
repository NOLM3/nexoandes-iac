variable "x" {
  description = "Número asignado por el docente. Define la red 10.X.0.0/16, el alumno aNNN y los nombres."
  type        = number
  default     = 6

  validation {
    condition     = var.x >= 1 && var.x <= 254 && floor(var.x) == var.x
    error_message = "x debe ser un entero entre 1 y 254."
  }
}

variable "course" {
  description = "Código de curso con formato cNN."
  type        = string
  default     = "c50"

  validation {
    condition     = can(regex("^c[0-9]{2}$", var.course))
    error_message = "course debe tener el formato cNN, por ejemplo c50."
  }
}

variable "build_ref" {
  description = "Referencia real del artefacto desplegado: SHA del último commit que cambió la plantilla o las variables. La entrega el pipeline."
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9._-]{4,80}$", var.build_ref))
    error_message = "build_ref debe tener entre 4 y 80 caracteres: letras, números, punto, guion o guion bajo."
  }
}

variable "app_version" {
  description = "Versión funcional del Portal. Examen Transversal: la versión objetivo es et, distinta de la base v1."
  type        = string
  default     = "et"

  validation {
    condition     = contains(["v1", "v2", "et"], var.app_version)
    error_message = "app_version debe ser v1, v2 o et."
  }
}

variable "aws_region" {
  description = "Región de AWS. El Portal U3 solo admite us-east-1 o us-west-2."
  type        = string
  default     = "us-east-1"

  validation {
    condition     = contains(["us-east-1", "us-west-2"], var.aws_region)
    error_message = "aws_region debe ser us-east-1 o us-west-2."
  }
}

variable "availability_zones" {
  description = "Dos zonas distintas para las subredes A y B."
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b"]

  validation {
    condition     = length(var.availability_zones) == 2 && var.availability_zones[0] != var.availability_zones[1]
    error_message = "Se requieren exactamente dos zonas distintas."
  }
}

variable "ami_id" {
  description = "AMI fija de Ubuntu Server 24.04 LTS x86_64 de Canonical (parámetro SSM ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3, us-east-1, consultada el 2026-12-02). Se fija para que una AMI nueva no reemplace instancias sin un cambio en el código."
  type        = string
  default     = "ami-014035e58e83d7505"

  validation {
    condition     = can(regex("^ami-[0-9a-f]{8,17}$", var.ami_id))
    error_message = "ami_id debe ser un ID de AMI válido (ami-...)."
  }
}

variable "instance_type" {
  description = "Tipo de instancia del Portal. t3.micro tiene 2 vCPU: un proceso de carga al 70 % equivale a cerca del 35 % de la instancia."
  type        = string
  default     = "t3.micro"
}

variable "instance_profile_name" {
  description = "Perfil de instancia autorizado por el Learner Lab. Da a las instancias los permisos de LabRole sobre S3, EC2, ASG, ELB y CloudWatch."
  type        = string
  default     = "LabInstanceProfile"
}

variable "habilitar_asg" {
  description = "Etapa del despliegue. false: crea red, ALB, bucket, plantilla, panel y alarma sin instancias. true: crea el ASG y su política, una vez cargado el token en S3."
  type        = bool
  default     = true
}

variable "min_capacity" {
  description = "Capacidad inicial y mínima del ASG: una instancia por zona."
  type        = number
  default     = 2

  validation {
    condition     = var.min_capacity >= 1 && floor(var.min_capacity) == var.min_capacity
    error_message = "min_capacity debe ser un entero mayor o igual a 1."
  }
}

variable "max_capacity" {
  description = "Capacidad máxima del ASG (Examen Transversal: 3). Sumada a la reserva de reemplazo no puede superar las seis EC2 del curso."
  type        = number
  default     = 3

  validation {
    condition     = var.max_capacity > var.min_capacity && var.max_capacity + var.replacement_reserve <= 6
    error_message = "max_capacity debe ser mayor que min_capacity y max_capacity + replacement_reserve no puede superar 6 EC2."
  }
}

variable "replacement_reserve" {
  description = "Posiciones reservadas, dentro de seis EC2, para reemplazos y rebalanceos transitorios del ASG."
  type        = number
  default     = 2

  validation {
    condition     = var.replacement_reserve >= 1 && var.replacement_reserve <= 3 && floor(var.replacement_reserve) == var.replacement_reserve
    error_message = "replacement_reserve debe ser un entero entre 1 y 3."
  }
}

variable "cpu_target" {
  description = "Objetivo de la política de seguimiento: CPU promedio del ASG, en porcentaje (Examen Transversal: 40)."
  type        = number
  default     = 40

  validation {
    condition     = var.cpu_target >= 10 && var.cpu_target <= 90
    error_message = "cpu_target debe estar entre 10 y 90."
  }
}

variable "max_load_seconds" {
  description = "Duración máxima de una activación de carga del Portal, en segundos (techo del paquete: 5 a 300)."
  type        = number
  default     = 300

  validation {
    condition     = var.max_load_seconds >= 5 && var.max_load_seconds <= 300 && floor(var.max_load_seconds) == var.max_load_seconds
    error_message = "max_load_seconds debe ser un entero entre 5 y 300."
  }
}

variable "max_cpu_percent" {
  description = "Intensidad máxima por proceso de carga, en porcentaje de una CPU (techo del paquete: 10 a 70)."
  type        = number
  default     = 70

  validation {
    condition     = var.max_cpu_percent >= 10 && var.max_cpu_percent <= 70 && floor(var.max_cpu_percent) == var.max_cpu_percent
    error_message = "max_cpu_percent debe ser un entero entre 10 y 70."
  }
}

variable "max_workers" {
  description = "Procesos de carga simultáneos permitidos por el Portal (techo del paquete: 1 o 2)."
  type        = number
  default     = 2

  validation {
    condition     = contains([1, 2], var.max_workers)
    error_message = "max_workers debe ser 1 o 2."
  }
}
