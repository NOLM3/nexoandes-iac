variable "name_prefix" {
  description = "Prefijo de nombres de los recursos Azure (convención U2: na-u2-cNN-aNNN-az)."
  type        = string
}

variable "location" {
  description = "Región de Azure."
  type        = string
}

variable "vnet_cidr" {
  description = "Rango de la VNet."
  type        = string
}

variable "subnet_cidr" {
  description = "Rango de la subred del Portal, dentro de la VNet."
  type        = string
}

variable "vm_size" {
  description = "Tamaño de la VM."
  type        = string
}

variable "portal_version" {
  description = "Versión del Portal, usada en nombres y etiquetas."
  type        = string
}

variable "custom_data" {
  description = "Script de arranque del Portal (plantilla docente U2 ya renderizada)."
  type        = string
}
