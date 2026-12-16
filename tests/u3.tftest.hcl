# Pruebas de plan con proveedor simulado: no requieren credenciales ni crean recursos.
# Cuenta y target group tienen valores fijos ya en el plan (override_during = plan),
# porque el user data depende de ellos y la prueba de tamaño necesita renderizarlo.
mock_provider "aws" {
  mock_data "aws_caller_identity" {
    override_during = plan
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_resource "aws_lb_target_group" {
    override_during = plan
    defaults = {
      arn        = "arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/na-u2-c50-a006-tg/0123456789abcdef"
      arn_suffix = "targetgroup/na-u2-c50-a006-tg/0123456789abcdef"
    }
  }
}

variables {
  build_ref = "abc1234def56"
  ami_id    = "ami-0123456789abcdef0"
}

run "red_y_nombres_segun_convencion" {
  command = plan

  assert {
    condition     = output.vpc_cidr == "10.6.0.0/16"
    error_message = "La VPC debe ser 10.6.0.0/16 para X = 6."
  }

  assert {
    condition     = output.subnet_cidrs == ["10.6.10.0/24", "10.6.20.0/24"]
    error_message = "Las subredes deben ser 10.6.10.0/24 y 10.6.20.0/24."
  }

  assert {
    condition     = output.name_prefix == "na-u2-c50-a006"
    error_message = "Los recursos heredados deben conservar el prefijo na-u2-c50-a006."
  }

  assert {
    condition     = output.name_prefix_u3 == "na-u3-c50-a006"
    error_message = "Los recursos nuevos deben usar el prefijo na-u3-c50-a006."
  }

  assert {
    condition     = output.asg_name == "na-u3-c50-a006-asg-et-abc1234def56" && output.control_prefix == "na-u3-c50-a006/control"
    error_message = "El ASG debe llevar versión y build en el nombre (blue-green) y el prefijo de control debe ser estable."
  }
}

run "user_data_comprimido_cabe_en_ec2" {
  command = plan

  assert {
    condition     = output.bootstrap_gzip_bytes < 16384
    error_message = "El user data comprimido supera el límite de 16 KiB de EC2."
  }
}

run "primera_etapa_sin_asg" {
  command = plan

  variables {
    habilitar_asg = false
  }

  assert {
    condition     = output.escalamiento.asg_creado == false && output.escalamiento.policy_type == null
    error_message = "Con habilitar_asg = false no debe crearse el ASG ni su política."
  }
}

run "segunda_etapa_con_asg_y_politica" {
  command = plan

  variables {
    habilitar_asg = true
  }

  assert {
    condition     = output.escalamiento.asg_creado && output.escalamiento.health_check_type == "ELB" && output.escalamiento.max_size == 3
    error_message = "El ASG debe existir, usar salud ELB y tener un máximo de 3 instancias."
  }

  assert {
    condition     = output.escalamiento.policy_type == "TargetTrackingScaling"
    error_message = "La política debe ser de seguimiento de objetivo."
  }
}

run "version_et_cambia_el_nombre_del_asg" {
  command = plan

  variables {
    app_version = "v1"
  }

  assert {
    condition     = output.asg_name == "na-u3-c50-a006-asg-v1-abc1234def56"
    error_message = "Otra versión debe producir otro nombre de ASG, para que el reemplazo cree un grupo nuevo."
  }
}

run "red_se_recalcula_con_otro_x" {
  command = plan

  variables {
    x = 12
  }

  assert {
    condition     = output.subnet_cidrs == ["10.12.10.0/24", "10.12.20.0/24"]
    error_message = "Las subredes deben recalcularse según x."
  }
}

run "rechaza_capacidad_sobre_seis" {
  command = plan

  variables {
    max_capacity = 5
  }

  expect_failures = [var.max_capacity]
}

run "rechaza_version_no_soportada" {
  command = plan

  variables {
    app_version = "v3"
  }

  expect_failures = [var.app_version]
}

run "rechaza_x_fuera_de_rango" {
  command = plan

  variables {
    x = 300
  }

  expect_failures = [var.x]
}

