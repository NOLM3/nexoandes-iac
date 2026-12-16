# Contexto Azure: definición v1 heredada de U2 (diseño conceptual), codificada en un root separado del de AWS.
# No se despliega: el directorio IPSS no permite crear service principals. Se revisa con init -backend=false y validate.
terraform {
  required_version = ">= 1.10.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.0"
    }
  }

  # State propio, separado del de AWS (u3/terraform.tfstate). No se inicializa en el examen.
  backend "s3" {
    key          = "azure-u2/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "azurerm" {
  features {}
}

module "portal_azure" {
  source = "../modules/portal_azure"

  name_prefix    = "na-u2-c50-a006-az"
  location       = var.location
  vnet_cidr      = "172.20.6.0/24"
  subnet_cidr    = "172.20.6.0/26"
  vm_size        = var.vm_size
  portal_version = var.portal_version

  # Misma plantilla docente de U2, con provider = azure.
  custom_data = templatefile("${path.module}/../templates/user_data_u2.sh.tpl", {
    provider       = "azure"
    x              = 6
    student        = "a006"
    course         = "c50"
    build_ref      = var.build_ref
    portal_version = var.portal_version
  })
}
