locals {
  # Nombre global único: prefijo U3 más el ID de la cuenta.
  control_bucket = "${var.name_prefix_u3}-control-${data.aws_caller_identity.current.account_id}"

  # Prefijo exclusivo, común a todas las instancias: operator.json, active.json, stop/, done/ y events/.
  control_prefix = "${var.name_prefix_u3}/control"
}

# Bucket privado de coordinación del Portal U3, independiente del backend de Terraform.
# El token operator.json se carga fuera del pipeline y nunca pasa por Git, Terraform ni el ZIP.
resource "aws_s3_bucket" "control" {
  #checkov:skip=CKV_AWS_18:Sin access logging: el bucket guarda bloqueos y eventos del Portal, no datos de negocio.
  #checkov:skip=CKV_AWS_21:Sin versionado: los bloqueos se crean y borran con escritura condicional; versiones antiguas no aportan.
  #checkov:skip=CKV_AWS_144:Sin replicación entre regiones: almacenamiento temporal del laboratorio.
  #checkov:skip=CKV_AWS_145:Cifrado SSE-S3 (AES256), el que usa el Portal; KMS fuera del alcance.
  #checkov:skip=CKV2_AWS_61:Sin reglas de ciclo de vida: los objetos se eliminan con el destroy al cierre.
  #checkov:skip=CKV2_AWS_62:Sin notificaciones de eventos: la coordinación la leen las instancias directamente.
  bucket = local.control_bucket

  # Permite el destroy con token y eventos dentro; los registros se descargan antes de la limpieza.
  force_destroy = true

  tags = merge(var.tags_u3, {
    Name = local.control_bucket
  })
}

resource "aws_s3_bucket_public_access_block" "control" {
  bucket = aws_s3_bucket.control.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "control" {
  bucket = aws_s3_bucket.control.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "control" {
  bucket = aws_s3_bucket.control.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}
