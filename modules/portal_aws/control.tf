locals {
  # Nombre global único: prefijo U3 más el ID de la cuenta.
  control_bucket = "${var.name_prefix_u3}-control-${data.aws_caller_identity.current.account_id}"

  # Prefijo exclusivo, común a todas las instancias: operator.json, active.json, stop/, done/ y events/.
  control_prefix = "${var.name_prefix_u3}/control"
}

# Bucket privado de coordinación del Portal U3, independiente del backend de Terraform.
# Restricción del Learner Lab: una SCP niega s3:GetBucketObjectLockConfiguration, que el recurso
# aws_s3_bucket consulta en cada lectura. Por eso el bucket se crea y se elimina con la CLI de AWS
# desde el pipeline (terraform_data), y su configuración se administra con recursos Terraform normales.
# El token operator.json se carga fuera del pipeline y nunca pasa por Git, Terraform ni el ZIP.
resource "terraform_data" "control_bucket" {
  input = {
    bucket = local.control_bucket
    region = var.aws_region
    tags   = join(" ", [for k, v in merge(var.tags_u3, { Name = local.control_bucket }) : "Key=${k},Value=${v}"])
  }

  # Idempotente: si el bucket ya existe en la cuenta, no lo vuelve a crear.
  provisioner "local-exec" {
    command = <<-EOT
      set -e
      B="${self.input.bucket}"
      R="${self.input.region}"
      if aws s3api head-bucket --bucket "$B" 2>/dev/null; then
        echo "Bucket $B ya existe"
      elif [ "$R" = "us-east-1" ]; then
        aws s3api create-bucket --bucket "$B" --region "$R"
      else
        aws s3api create-bucket --bucket "$B" --region "$R" --create-bucket-configuration LocationConstraint="$R"
      fi
      aws s3api wait bucket-exists --bucket "$B"
      aws s3api put-bucket-tagging --bucket "$B" --tagging "TagSet=[$(echo ${self.input.tags} | sed 's/ /},{/g; s/^/{/; s/$/}/')]" || echo "Aviso: no se pudieron aplicar las etiquetas"
    EOT
  }

  # Limpieza: borra token, bloqueos y eventos junto con el bucket. Los registros se descargan antes.
  provisioner "local-exec" {
    when    = destroy
    command = "aws s3 rb s3://${self.input.bucket} --force"
  }
}

resource "aws_s3_bucket_public_access_block" "control" {
  bucket = terraform_data.control_bucket.output.bucket

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "control" {
  bucket = terraform_data.control_bucket.output.bucket

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_ownership_controls" "control" {
  bucket = terraform_data.control_bucket.output.bucket

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}
