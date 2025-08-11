output "configure_kubectl" {
  description = "Configure kubectl: make sure you're logged in with the correct AWS profile and run the following command to update your kubeconfig"
  value       = "aws eks --region ${local.region} update-kubeconfig --name ${module.eks.cluster_name}"
}

output "cluster_name" {
  description = "EKS cluster name"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.eks.cluster_endpoint
}

output "cluster_security_group_id" {
  description = "Security group ids attached to the cluster control plane"
  value       = module.eks.cluster_security_group_id
}

output "region" {
  description = "AWS region"
  value       = local.region
}

output "vpc_id" {
  description = "ID of the VPC where the cluster and its nodes will be provisioned"
  value       = module.vpc.vpc_id
}

output "starrocks_namespace" {
  description = "StarRocks namespace"
  value       = var.starrocks_namespace
}

output "clickhouse_namespace" {
  description = "ClickHouse namespace"
  value       = var.clickhouse_namespace
}

output "clickhouse_operator_enabled" {
  description = "Whether ClickHouse operator is enabled"
  value       = var.enable_clickhouse_operator
}

output "zookeeper_namespace" {
  description = "ZooKeeper namespace"
  value       = var.zookeeper_namespace
}

output "zookeeper_enabled" {
  description = "Whether ZooKeeper is enabled"
  value       = var.enable_zookeeper
}

output "zookeeper_connection_string" {
  description = "ZooKeeper connection string for ClickHouse configuration"
  value       = var.enable_zookeeper ? "zookeeper-0.zookeepers.${var.zookeeper_namespace}.svc.cluster.local:2181,zookeeper-1.zookeepers.${var.zookeeper_namespace}.svc.cluster.local:2181,zookeeper-2.zookeepers.${var.zookeeper_namespace}.svc.cluster.local:2181" : ""
}

# Monitoring outputs removed - kube-prometheus-stack disabled
