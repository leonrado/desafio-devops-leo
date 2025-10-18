# ==========================================
# EKS Cluster Module
# ==========================================
# This file uses the official AWS EKS Terraform module to create:
# - EKS control plane
# - Managed node groups
# - Required IAM roles and policies
# - Cluster add-ons

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "~> 19.0"

  cluster_name    = var.cluster_name
  cluster_version = var.cluster_version

  # Cluster endpoint access configuration
  cluster_endpoint_public_access  = var.cluster_endpoint_public_access
  cluster_endpoint_private_access = var.cluster_endpoint_private_access

  # Network configuration
  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnet_ids

  # Cluster encryption
  cluster_encryption_config = {
    provider_key_arn = aws_kms_key.eks.arn
    resources        = ["secrets"]
  }

  # Cluster add-ons
  cluster_addons = {
    # CoreDNS for service discovery
    coredns = {
      most_recent = true
    }
    # kube-proxy for networking
    kube-proxy = {
      most_recent = true
    }
    # VPC CNI for pod networking
    vpc-cni = {
      most_recent = true
    }
    # EBS CSI driver for persistent volumes
    aws-ebs-csi-driver = {
      most_recent = true
    }
  }

  # EKS Managed Node Groups
  eks_managed_node_groups = {
    # Primary node group for application workloads
    primary = {
      name            = var.node_group_name
      instance_types  = var.node_instance_types
      capacity_type   = "ON_DEMAND"

      min_size     = var.node_min_size
      max_size     = var.node_max_size
      desired_size = var.node_desired_size

      disk_size = var.node_disk_size

      # Use latest EKS-optimized AMI
      ami_type = "AL2_x86_64"

      # Labels for pod scheduling
      labels = {
        Environment = var.environment
        NodeGroup   = "primary"
      }

      # Taints (if needed for dedicated workloads)
      # taints = []

      # Tags
      tags = {
        Name = "${var.cluster_name}-${var.node_group_name}"
      }

      # Additional security group rules
      # Can be used to allow specific traffic to nodes
    }
  }

  # Cluster security group rules
  cluster_security_group_additional_rules = {
    # Allow nodes to communicate with cluster API
    ingress_nodes_ephemeral_ports_tcp = {
      description                = "Nodes to cluster API"
      protocol                   = "tcp"
      from_port                  = 1025
      to_port                    = 65535
      type                       = "ingress"
      source_node_security_group = true
    }
  }

  # Node security group rules
  node_security_group_additional_rules = {
    # Allow nodes to communicate with each other
    ingress_self_all = {
      description = "Node to node all traffic"
      protocol    = "-1"
      from_port   = 0
      to_port     = 0
      type        = "ingress"
      self        = true
    }
    # Allow all outbound traffic
    egress_all = {
      description      = "Node all egress"
      protocol         = "-1"
      from_port        = 0
      to_port          = 0
      type             = "egress"
      cidr_blocks      = ["0.0.0.0/0"]
      ipv6_cidr_blocks = ["::/0"]
    }
  }

  # Enable IAM Roles for Service Accounts (IRSA)
  enable_irsa = true

  # Manage aws-auth ConfigMap
  manage_aws_auth_configmap = true

  # Additional IAM users/roles that can access the cluster
  # Uncomment and modify as needed
  # aws_auth_users = [
  #   {
  #     userarn  = "arn:aws:iam::123456789012:user/your-user"
  #     username = "your-user"
  #     groups   = ["system:masters"]
  #   },
  # ]

  tags = {
    Name = var.cluster_name
  }
}

# ==========================================
# KMS Key for EKS Encryption
# ==========================================

resource "aws_kms_key" "eks" {
  description             = "EKS Secret Encryption Key for ${var.cluster_name}"
  deletion_window_in_days = 7
  enable_key_rotation     = true

  tags = {
    Name = "${var.cluster_name}-eks-encryption"
  }
}

resource "aws_kms_alias" "eks" {
  name          = "alias/${var.cluster_name}-eks"
  target_key_id = aws_kms_key.eks.key_id
}

# ==========================================
# IAM Role for EBS CSI Driver
# ==========================================

# The EBS CSI driver needs permissions to manage EBS volumes
resource "aws_iam_role" "ebs_csi_driver" {
  name = "${var.cluster_name}-ebs-csi-driver"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRoleWithWebIdentity"
        Effect = "Allow"
        Principal = {
          Federated = module.eks.oidc_provider_arn
        }
        Condition = {
          StringEquals = {
            "${module.eks.oidc_provider}:sub" = "system:serviceaccount:kube-system:ebs-csi-controller-sa"
            "${module.eks.oidc_provider}:aud" = "sts.amazonaws.com"
          }
        }
      }
    ]
  })

  tags = {
    Name = "${var.cluster_name}-ebs-csi-driver"
  }
}

resource "aws_iam_role_policy_attachment" "ebs_csi_driver" {
  role       = aws_iam_role.ebs_csi_driver.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

# ==========================================
# Kubernetes Namespace for Application
# ==========================================

resource "kubernetes_namespace" "app" {
  metadata {
    name = var.app_namespace

    labels = {
      name        = var.app_namespace
      environment = var.environment
    }
  }

  depends_on = [module.eks]
}

# ==========================================
# Outputs for EKS Module
# ==========================================

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data required to communicate with the cluster"
  value       = module.eks.cluster_certificate_authority_data
  sensitive   = true
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.eks.cluster_security_group_id
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC Provider for IRSA"
  value       = module.eks.oidc_provider_arn
}
