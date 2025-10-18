# ==========================================
# VPC Endpoints Module
# ==========================================
# Creates VPC endpoints for AWS services to reduce NAT Gateway costs
# and improve security by keeping traffic within AWS network

locals {
  # Gateway endpoints (no charge)
  gateway_endpoints = var.enable_s3_endpoint ? {
    s3 = {
      service_name = "com.amazonaws.${var.aws_region}.s3"
    }
  } : {}

  # Interface endpoints (charged per hour + data processing)
  interface_endpoints = merge(
    var.enable_ecr_endpoints ? {
      ecr_api = {
        service_name        = "com.amazonaws.${var.aws_region}.ecr.api"
        private_dns_enabled = true
      }
      ecr_dkr = {
        service_name        = "com.amazonaws.${var.aws_region}.ecr.dkr"
        private_dns_enabled = true
      }
    } : {},
    var.enable_ec2_endpoints ? {
      ec2 = {
        service_name        = "com.amazonaws.${var.aws_region}.ec2"
        private_dns_enabled = true
      }
    } : {},
    var.enable_logs_endpoint ? {
      logs = {
        service_name        = "com.amazonaws.${var.aws_region}.logs"
        private_dns_enabled = true
      }
    } : {}
  )
}

# ==========================================
# Gateway Endpoints (S3)
# ==========================================

resource "aws_vpc_endpoint" "gateway" {
  for_each = local.gateway_endpoints

  vpc_id       = var.vpc_id
  service_name = each.value.service_name

  tags = merge(
    var.tags,
    {
      Name = "${var.name}-${each.key}-endpoint"
    }
  )
}

# Associate with route tables
resource "aws_vpc_endpoint_route_table_association" "gateway" {
  for_each = { for pair in flatten([
    for endpoint_key, endpoint in local.gateway_endpoints : [
      for rt_id in var.route_table_ids : {
        endpoint_key = endpoint_key
        rt_id        = rt_id
      }
    ]
  ]) : "${pair.endpoint_key}-${pair.rt_id}" => pair }

  route_table_id  = each.value.rt_id
  vpc_endpoint_id = aws_vpc_endpoint.gateway[each.value.endpoint_key].id
}

# ==========================================
# Interface Endpoints
# ==========================================

resource "aws_vpc_endpoint" "interface" {
  for_each = local.interface_endpoints

  vpc_id              = var.vpc_id
  service_name        = each.value.service_name
  vpc_endpoint_type   = "Interface"
  subnet_ids          = var.subnet_ids
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = each.value.private_dns_enabled

  tags = merge(
    var.tags,
    {
      Name = "${var.name}-${each.key}-endpoint"
    }
  )
}

# ==========================================
# Security Group for Interface Endpoints
# ==========================================

resource "aws_security_group" "vpc_endpoints" {
  name_prefix = "${var.name}-vpc-endpoints-"
  description = "Security group for VPC endpoints"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTPS from VPC"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(
    var.tags,
    {
      Name = "${var.name}-vpc-endpoints-sg"
    }
  )

  lifecycle {
    create_before_destroy = true
  }
}
