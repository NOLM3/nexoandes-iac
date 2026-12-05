locals {
  student = format("a%03d", var.x)

  # Los recursos heredados de U2 conservan su prefijo; los recursos nuevos de U3 usan el suyo.
  name_prefix    = "na-u2-${var.course}-${local.student}"
  name_prefix_u3 = "na-u3-${var.course}-${local.student}"

  # Convención: VPC 10.X.0.0/16, subred A 10.X.10.0/24 y subred B 10.X.20.0/24.
  vpc_cidr = "10.${var.x}.0.0/16"
  subnets = {
    a = { cidr = "10.${var.x}.10.0/24", az = var.availability_zones[0] }
    b = { cidr = "10.${var.x}.20.0/24", az = var.availability_zones[1] }
  }

  # Etiquetas por defecto: identifican los recursos heredados de U2 sin atribuirles una identidad nueva.
  common_tags = {
    proyecto  = "NexoAndes"
    fase      = "U2"
    alumno    = local.student
    curso     = var.course
    proveedor = "aws"
  }

  # Etiquetas de los recursos nuevos de U3.
  tags_u3 = merge(local.common_tags, { fase = "U3" })

  # Parámetros del Portal U3 que no dependen de recursos. El módulo agrega cuenta, región, ASG,
  # target group, bucket y prefijo, y entrega todo a la plantilla docente como JSON en Base64, sin secretos.
  portal_config = {
    student             = local.student
    course              = var.course
    x                   = var.x
    build               = var.build_ref
    app_version         = var.app_version
    instance_limit      = 6
    replacement_reserve = var.replacement_reserve
    max_load_seconds    = var.max_load_seconds
    max_cpu_percent     = var.max_cpu_percent
    max_workers         = var.max_workers
  }
}
