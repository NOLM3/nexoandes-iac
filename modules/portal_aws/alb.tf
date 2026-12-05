resource "aws_lb" "this" {
  #checkov:skip=CKV_AWS_91:Access logs corresponden a monitoreo avanzado; la observación se hace con métricas CloudWatch y el monitor HTTP independiente.
  #checkov:skip=CKV_AWS_150:Sin protección de borrado: el ALB debe poder eliminarse con destroy al cerrar la evaluación.
  #checkov:skip=CKV2_AWS_28:WAF fuera del alcance; el Portal es una carga didáctica sin datos de usuarios.
  #checkov:skip=CKV2_AWS_20:Sin HTTPS: no hay dominio ni certificado en el laboratorio.
  name                       = "${var.name_prefix}-alb"
  load_balancer_type         = "application"
  internal                   = false
  security_groups            = [aws_security_group.alb.id]
  subnets                    = var.subnet_ids
  drop_invalid_header_fields = true

  tags = {
    Name = "${var.name_prefix}-alb"
  }
}

# El paquete U3 exige /health como ruta de salud: devuelve 503 cuando se inyecta la falla controlada.
# /api/check queda como comprobación funcional desde el observador independiente.
# Detección: 2 respuestas fallidas cada 10 s marcan el destino como no saludable en unos 20 s.
resource "aws_lb_target_group" "this" {
  #checkov:skip=CKV_AWS_378:Tráfico HTTP dentro de la VPC entre el ALB y las instancias.
  name                 = "${var.name_prefix}-tg"
  port                 = 80
  protocol             = "HTTP"
  vpc_id               = var.vpc_id
  target_type          = "instance"
  deregistration_delay = 30

  health_check {
    path                = "/health"
    matcher             = "200"
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }

  tags = {
    Name = "${var.name_prefix}-tg"
  }
}

resource "aws_lb_listener" "http" {
  #checkov:skip=CKV_AWS_2:Listener HTTP: no hay dominio ni certificado en el laboratorio.
  #checkov:skip=CKV_AWS_103:Sin TLS en el listener por la misma razón.
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }
}
