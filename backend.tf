# State remoto en S3, compartido entre la terminal local y el pipeline.
# Cada fase usa su propia clave: la U3 no comparte state con la U2, que quedó vacía tras su destroy.
terraform {
  backend "s3" {
    bucket       = "nexoandes-tfstate-s6-943830680153"
    key          = "u3/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
