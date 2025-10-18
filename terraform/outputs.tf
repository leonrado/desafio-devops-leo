# ==========================================
# Terraform Outputs
# ==========================================
# These outputs provide important information after deployment
# Use: terraform output <output_name> to retrieve values

# ==========================================
# VPC Outputs
# ==========================================

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "vpc_cidr" {
  description = "CIDR block of the VPC"
  value       = aws_vpc.main.cidr_block
}

output "private_subnet_ids" {
  description = "List of private subnet IDs"
  value       = aws_subnet.private[*].id
}

output "public_subnet_ids" {
  description = "List of public subnet IDs"
  value       = aws_subnet.public[*].id
}

output "nat_gateway_ids" {
  description = "List of NAT Gateway IDs"
  value       = aws_nat_gateway.main[*].id
}

# ==========================================
# EKS Cluster Outputs
# ==========================================

output "cluster_id" {
  description = "ID of the EKS cluster"
  value       = module.eks.cluster_id
}

output "cluster_arn" {
  description = "ARN of the EKS cluster"
  value       = module.eks.cluster_arn
}

output "cluster_version" {
  description = "Kubernetes version of the cluster"
  value       = module.eks.cluster_version
}

output "cluster_platform_version" {
  description = "Platform version of the EKS cluster"
  value       = module.eks.cluster_platform_version
}

# ==========================================
# Access Configuration Outputs
# ==========================================

output "configure_kubectl" {
  description = "Command to configure kubectl"
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "cluster_region" {
  description = "AWS region where the cluster is deployed"
  value       = var.aws_region
}

# ==========================================
# Monitoring Outputs
# ==========================================

output "monitoring_enabled" {
  description = "Whether monitoring stack is enabled"
  value       = var.enable_monitoring
}

output "grafana_access_command" {
  description = "Command to access Grafana dashboard"
  value = var.enable_monitoring ? "kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80" : "Monitoring not enabled"
}

output "grafana_default_username" {
  description = "Default Grafana admin username"
  value       = var.enable_monitoring ? "admin" : "N/A"
}

output "grafana_default_password" {
  description = "Default Grafana admin password (CHANGE THIS!)"
  value       = var.enable_monitoring ? "admin123" : "N/A"
  sensitive   = true
}

output "prometheus_access_command" {
  description = "Command to access Prometheus UI"
  value       = var.enable_monitoring ? "kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090" : "Monitoring not enabled"
}

# ==========================================
# Application Namespace Output
# ==========================================

output "app_namespace" {
  description = "Kubernetes namespace for the application"
  value       = var.app_namespace
}

# ==========================================
# Deployment Instructions
# ==========================================

output "next_steps" {
  description = "Next steps after infrastructure deployment"
  value = <<-EOT

    ========================================
    Infrastructure deployed successfully! 🚀
    ========================================

    1. Configure kubectl:
       ${format("aws eks update-kubeconfig --region %s --name %s", var.aws_region, module.eks.cluster_name)}

    2. Verify cluster access:
       kubectl get nodes

    3. Deploy your application:
       kubectl apply -f k8s/

    4. Access Grafana (if monitoring enabled):
       ${var.enable_monitoring ? format("kubectl port-forward -n monitoring svc/kube-prometheus-stack-grafana 3000:80") : "Monitoring not enabled"}
       URL: http://localhost:3000
       Username: admin
       Password: admin123 (CHANGE THIS!)

    5. Access Prometheus (if monitoring enabled):
       ${var.enable_monitoring ? format("kubectl port-forward -n monitoring svc/kube-prometheus-stack-prometheus 9090:9090") : "Monitoring not enabled"}
       URL: http://localhost:9090

    6. View application logs:
       kubectl logs -f -n ${var.app_namespace} -l app=php-app

    7. Get application service URL:
       kubectl get svc -n ${var.app_namespace} php-app-service

    ========================================
  EOT
}
