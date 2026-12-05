# Alarma informativa: avisa que hay destinos no saludables, pero no ejecuta ninguna acción.
# La corrección la hace el ASG por su chequeo de salud ELB, no esta alarma.
resource "aws_cloudwatch_metric_alarm" "destinos_no_saludables" {
  #checkov:skip=CKV_AWS_319:Alarma informativa por diseño: la acción automática es el reemplazo del ASG por salud ELB, no esta alarma.
  alarm_name          = "${var.name_prefix_u3}-alarm-destinos-no-saludables"
  alarm_description   = "Informativa: al menos un destino del target group no responde 200 en /health. Sin acciones."
  namespace           = "AWS/ApplicationELB"
  metric_name         = "UnHealthyHostCount"
  statistic           = "Maximum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  actions_enabled     = false

  dimensions = {
    TargetGroup  = aws_lb_target_group.this.arn_suffix
    LoadBalancer = aws_lb.this.arn_suffix
  }

  tags = var.tags_u3
}

# Panel mínimo: demanda, capacidad, salud de destinos, tráfico y estado de la alarma.
resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${var.name_prefix_u3}-panel"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          title   = "Demanda: CPU promedio del ASG (%), periodo 60 s"
          region  = var.aws_region
          view    = "timeSeries"
          stat    = "Average"
          period  = 60
          metrics = [["AWS/EC2", "CPUUtilization", "AutoScalingGroupName", local.asg_name]]
          annotations = {
            horizontal = [{ label = "Objetivo de la política", value = var.cpu_target }]
          }
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6
        properties = {
          title  = "Capacidad del ASG (instancias), periodo 60 s"
          region = var.aws_region
          view   = "timeSeries"
          stat   = "Maximum"
          period = 60
          metrics = [
            ["AWS/AutoScaling", "GroupDesiredCapacity", "AutoScalingGroupName", local.asg_name],
            ["AWS/AutoScaling", "GroupInServiceInstances", "AutoScalingGroupName", local.asg_name],
            ["AWS/AutoScaling", "GroupMinSize", "AutoScalingGroupName", local.asg_name],
            ["AWS/AutoScaling", "GroupMaxSize", "AutoScalingGroupName", local.asg_name],
          ]
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "Salud de destinos (cantidad), periodo 60 s"
          region = var.aws_region
          view   = "timeSeries"
          stat   = "Maximum"
          period = 60
          metrics = [
            ["AWS/ApplicationELB", "HealthyHostCount", "TargetGroup", aws_lb_target_group.this.arn_suffix, "LoadBalancer", aws_lb.this.arn_suffix],
            ["AWS/ApplicationELB", "UnHealthyHostCount", "TargetGroup", aws_lb_target_group.this.arn_suffix, "LoadBalancer", aws_lb.this.arn_suffix],
          ]
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 6
        width  = 12
        height = 6
        properties = {
          title  = "Solicitudes y errores 5XX de destinos (suma), periodo 60 s"
          region = var.aws_region
          view   = "timeSeries"
          stat   = "Sum"
          period = 60
          metrics = [
            ["AWS/ApplicationELB", "RequestCount", "LoadBalancer", aws_lb.this.arn_suffix],
            ["AWS/ApplicationELB", "HTTPCode_Target_5XX_Count", "LoadBalancer", aws_lb.this.arn_suffix],
          ]
        }
      },
      {
        type   = "alarm"
        x      = 0
        y      = 12
        width  = 24
        height = 3
        properties = {
          title  = "Alarma informativa de salud"
          alarms = [aws_cloudwatch_metric_alarm.destinos_no_saludables.arn]
        }
      },
    ]
  })
}
