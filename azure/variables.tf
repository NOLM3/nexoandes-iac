variable "location" {
  description = "Región de Azure autorizada por la suscripción Azure for Students."
  type        = string
  default     = "eastus2"
}

variable "vm_size" {
  description = "Tamaño de la VM del Portal (familia B, dentro de la cuota de la suscripción)."
  type        = string
  default     = "Standard_B1s"
}

variable "portal_version" {
  description = "Versión del Portal en Azure. Se conserva v1, la definida en U2."
  type        = string
  default     = "v1"

  validation {
    condition     = var.portal_version == "v1"
    error_message = "La definición Azure heredada de U2 se conserva en v1."
  }
}

variable "build_ref" {
  description = "Build de la v1 de U2 (commit 0aef2c0), referencia de procedencia."
  type        = string
  default     = "0aef2c091431"
}
