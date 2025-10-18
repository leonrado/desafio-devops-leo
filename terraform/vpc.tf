# ==========================================
# VPC Configuration - Using Modular Approach
# ==========================================
# This file creates a production-ready VPC using reusable modules:
# - VPC module: handles networking, subnets, NAT gateways
# - VPC Endpoints module: manages AWS service endpoints

# VPC Module
module "vpc" {
  source = "./modules/vpc"

  name               = var.project_name
  vpc_cidr           = var.vpc_cidr
  availability_zones = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  enable_dns_hostnames    = true
  enable_dns_support      = true
  enable_nat_gateway      = true
  map_public_ip_on_launch = true

  # EKS-specific tags for public subnets
  public_subnet_tags = {
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }

  # EKS-specific tags for private subnets
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb"           = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }

  tags = {
    Environment                                 = var.environment
    Project                                     = var.project_name
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

# VPC Endpoints Module
module "vpc_endpoints" {
  source = "./modules/vpc-endpoints"

  name       = var.project_name
  vpc_id     = module.vpc.vpc_id
  vpc_cidr   = var.vpc_cidr
  aws_region = var.aws_region

  # Interface endpoints require private subnets
  subnet_ids = module.vpc.private_subnet_ids

  # Gateway endpoints need route table associations
  route_table_ids = module.vpc.private_route_table_ids

  # Enable specific endpoints
  enable_s3_endpoint   = true
  enable_ecr_endpoints = true
  enable_ec2_endpoints = false
  enable_logs_endpoint = false

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}
