data "aws_caller_identity" "current" {}

locals {
  # El nombre del ASG depende de la versión y del build (variables, no recursos): la plantilla lo recibe
  # como entrada sin formar un ciclo. Una versión o un build nuevos crean un ASG nuevo (blue-green heredado de U2).
  asg_name = "${var.name_prefix_u3}-asg-${var.app_version}-${var.build_ref}"

  # Parámetros completos del Portal U3: los fijos del código más los que dependen de recursos.
  portal_config = merge(var.portal_config, {
    account_id       = data.aws_caller_identity.current.account_id
    aws_region       = var.aws_region
    asg_name         = local.asg_name
    target_group_arn = aws_lb_target_group.this.arn
    coord_bucket     = local.control_bucket
    coord_prefix     = local.control_prefix
  })

  # Artefacto docente integrado sin modificar: su única entrada es portal_config_b64.
  bootstrap_portal = templatefile(var.template_path, {
    portal_config_b64 = base64encode(jsonencode(local.portal_config))
  })

  # Corrección de permisos, agregada al final del script del artefacto (el archivo .tpl no se modifica).
  # La plantilla crea el venv como root con umask 027 (root:root, 0750) y el servicio corre como
  # el usuario nexoandes, que no puede ejecutar el intérprete: systemd falla con status=203/EXEC.
  # Se da al grupo nexoandes lectura y ejecución sobre el venv y se reinicia el servicio.
  # No se usa MIME multiparte: cloud-init no logra escribir una parte 7bit con caracteres UTF-8
  # (el HTML del Portal contiene "·") y descarta el artefacto completo.
  correccion_venv = <<-EOT
    # --- Corrección de permisos del venv (NexoAndes U3, agregada por Terraform) ---
    chgrp -R nexoandes /opt/nexoandes/venv
    chmod -R g+rX /opt/nexoandes/venv
    systemctl reset-failed nexoandes-u3.service || true
    systemctl restart nexoandes-u3.service
  EOT

  user_data_script = join("\n", [local.bootstrap_portal, local.correccion_venv])

  # El conjunto supera 16 KiB sin comprimir: el README exige base64gzip, sin otro base64encode.
  user_data_b64 = base64gzip(local.user_data_script)
}

# Plantilla de cómputo versionada: cada cambio de bootstrap, AMI o tipo crea una versión nueva.
resource "aws_launch_template" "this" {
  name                   = "${var.name_prefix}-lt"
  description            = "Portal U3 ${var.app_version} build ${var.build_ref}"
  image_id               = var.ami_id
  instance_type          = var.instance_type
  vpc_security_group_ids = [aws_security_group.web.id]
  update_default_version = true
  user_data              = local.user_data_b64

  # Perfil autorizado del Learner Lab: el Portal consulta S3, EC2, ASG, ELB y CloudWatch con LabRole.
  iam_instance_profile {
    name = var.instance_profile_name
  }

  # Monitoreo detallado: CPUUtilization cada 60 s, para que la política reaccione dentro de la carga de 300 s.
  monitoring {
    enabled = true
  }

  # IMDSv2 obligatorio: el Portal consulta la metadata con token de sesión.
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  # En Ubuntu el disco raíz es /dev/sda1 (en Amazon Linux era /dev/xvda).
  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      encrypted             = true
      volume_type           = "gp3"
      delete_on_termination = true
    }
  }

  tag_specifications {
    resource_type = "instance"
    tags = merge(var.tags_u3, {
      Name    = "${var.name_prefix_u3}-portal"
      version = var.app_version
      build   = var.build_ref
    })
  }

  tag_specifications {
    resource_type = "volume"
    tags = merge(var.tags_u3, {
      Name = "${var.name_prefix_u3}-portal-disk"
    })
  }

  tags = {
    Name = "${var.name_prefix}-lt"
  }
}

# Controlador de capacidad y de remediación. Se crea en la segunda etapa, cuando bucket y token existen.
# Controlador único del cambio de versión: Terraform reemplaza el grupo completo (blue-green sobre el mismo ALB,
# estrategia heredada de U2). El Learner Lab bloquea autoscaling:StartInstanceRefresh con una SCP.
resource "aws_autoscaling_group" "this" {
  count = var.habilitar_asg ? 1 : 0

  name                = local.asg_name
  vpc_zone_identifier = var.subnet_ids
  target_group_arns   = [aws_lb_target_group.this.arn]

  # Remediación: el ASG reemplaza una instancia que el ALB marca no saludable en /health.
  # La gracia cubre el bootstrap de Ubuntu (apt, venv y boto3) antes de evaluar la salud.
  health_check_type         = "ELB"
  health_check_grace_period = 300
  default_instance_warmup   = 300

  min_size         = var.min_capacity
  max_size         = var.max_capacity
  desired_capacity = var.min_capacity

  # Terraform espera la capacidad inicial sana en el ALB antes de terminar el apply.
  # En un reemplazo, el grupo anterior se destruye solo después de esta espera; si falla, sigue atendiendo.
  min_elb_capacity          = var.min_capacity
  wait_for_capacity_timeout = "15m"

  # Métricas del grupo cada minuto, para el panel.
  metrics_granularity = "1Minute"
  enabled_metrics = [
    "GroupMinSize",
    "GroupMaxSize",
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupPendingInstances",
    "GroupTerminatingInstances",
    "GroupTotalInstances",
  ]

  launch_template {
    id      = aws_launch_template.this.id
    version = aws_launch_template.this.latest_version
  }

  tag {
    key                 = "Name"
    value               = local.asg_name
    propagate_at_launch = false
  }

  dynamic "tag" {
    for_each = var.tags_u3

    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = false
    }
  }

  # create_before_destroy: el grupo nuevo se crea y queda sano antes de destruir el anterior.
  # La política ajusta desired_capacity: un apply posterior no debe deshacer ese ajuste legítimo.
  lifecycle {
    create_before_destroy = true
    ignore_changes        = [desired_capacity]
  }

  depends_on = [
    aws_lb_listener.http,
    aws_s3_bucket_public_access_block.control,
    aws_s3_bucket_server_side_encryption_configuration.control,
  ]
}

# Escalamiento por demanda: mantiene la CPU promedio del grupo cerca del objetivo.
# AWS crea y administra las dos alarmas de la política (aumento y reducción).
resource "aws_autoscaling_policy" "cpu" {
  count = var.habilitar_asg ? 1 : 0

  name                   = "${var.name_prefix_u3}-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.this[0].name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = var.cpu_target
  }

  # La política del grupo nuevo se crea junto con él; la del anterior se retira con ese grupo.
  lifecycle {
    create_before_destroy = true
  }
}
