module "network" {
  source = "./modules/network"

  name_prefix = local.name_prefix
  vpc_cidr    = local.vpc_cidr
  subnets     = local.subnets
}

# Composición: las subredes y la VPC salen del módulo de red.
module "portal" {
  source = "./modules/portal_aws"

  name_prefix           = local.name_prefix
  name_prefix_u3        = local.name_prefix_u3
  aws_region            = var.aws_region
  vpc_id                = module.network.vpc_id
  subnet_ids            = module.network.subnet_ids
  ami_id                = var.ami_id
  instance_type         = var.instance_type
  instance_profile_name = var.instance_profile_name
  template_path         = "${path.module}/templates/user_data_u3.sh.tpl"
  portal_config         = local.portal_config
  app_version           = var.app_version
  build_ref             = var.build_ref
  habilitar_asg         = var.habilitar_asg
  min_capacity          = var.min_capacity
  max_capacity          = var.max_capacity
  cpu_target            = var.cpu_target
  tags_u3               = local.tags_u3
}
