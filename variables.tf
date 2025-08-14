variable "name" {
  description = "Name of the VPC and EKS Cluster"
  type        = string
  default     = "starrocks-on-eks-karpenter"
}

variable "region" {
  description = "Region"
  default     = "cn-northwest-1"
  type        = string
}

#variable "aws_profile" {
#  description = "AWS profile to use for authentication"
#  type        = string
#  default     = "beijing"
#}

variable "eks_cluster_version" {
  description = "EKS Cluster version"
  type        = string
  default     = "1.33"
}

variable "tags" {
  description = "Default tags"
  type        = map(string)
  default     = {}
}

# VPC
variable "vpc_cidr" {
  description = "VPC CIDR. This should be a valid private (RFC 1918) CIDR range"
  default     = "10.1.0.0/16"
  type        = string
}

# Routable Public subnets with NAT Gateway and Internet Gateway. Not required for fully private clusters
variable "public_subnets" {
  description = "Public Subnets CIDRs. 62 IPs per Subnet/AZ"
  default     = ["10.1.0.0/26", "10.1.0.64/26"]
  type        = list(string)
}

# Routable Private subnets only for Private NAT Gateway -> Transit Gateway -> Second VPC for overlapping overlapping CIDRs
variable "private_subnets" {
  description = "Private Subnets CIDRs. 254 IPs per Subnet/AZ for Private NAT + NLB + Airflow + EC2 Jumphost etc."
  default     = ["10.1.1.0/24", "10.1.2.0/24"]
  type        = list(string)
}

# RFC6598 range 100.64.0.0/10
# Note you can only /16 range to VPC. You can add multiples of /16 if required
variable "secondary_cidr_blocks" {
  description = "Secondary CIDR blocks to be attached to VPC"
  default     = ["100.64.0.0/16"]
  type        = list(string)
}

# EKS Worker nodes and pods will be placed on these subnets. Each Private subnet can get 32766 IPs.
# RFC6598 range 100.64.0.0/10
variable "eks_data_plane_subnet_secondary_cidr" {
  description = "Secondary CIDR blocks. 32766 IPs per Subnet per Subnet/AZ for EKS Node and Pods"
  default     = ["100.64.0.0/17", "100.64.128.0/17"]
  type        = list(string)
}

variable "enable_vpc_endpoints" {
  description = "Enable VPC Endpoints"
  type        = bool
  default     = false
}

variable "kms_key_admin_roles" {
  description = "list of role ARNs to add to the KMS policy"
  type        = list(string)
  default     = []
}

# StarRocks specific variables
variable "enable_starrocks_operator" {
  description = "Enable StarRocks operator deployment"
  type        = bool
  default     = true
}

variable "starrocks_namespace" {
  description = "Namespace for StarRocks deployment"
  type        = string
  default     = "starrocks"
}

variable "starrocks_operator_image" {
  description = "StarRocks operator image"
  type        = string
  default     = "public.ecr.aws/dong-registry/starrocks-operator:v1.10.2"
}

variable "metrics_server_image" {
  description = "Metrics server image"
  type        = string
  default     = "public.ecr.aws/bitnami/metrics-server:0.8.0"
}

# ClickHouse specific variables
variable "enable_clickhouse_operator" {
  description = "Enable ClickHouse operator deployment"
  type        = bool
  default     = true
}

variable "clickhouse_namespace" {
  description = "Namespace for ClickHouse deployment"
  type        = string
  default     = "clickhouse"
}

variable "clickhouse_operator_image" {
  description = "ClickHouse operator image"
  type        = string
  default     = "public.ecr.aws/altinity/altinity/clickhouse-operator:0.25.2"
}

variable "clickhouse_metrics_exporter_image" {
  description = "ClickHouse metrics exporter image"
  type        = string
  default     = "public.ecr.aws/altinity/altinity/metrics-exporter:0.25.2"
}

#---------------------------------------------------------------
# ZooKeeper Configuration Variables
#---------------------------------------------------------------

variable "enable_zookeeper" {
  description = "Enable ZooKeeper deployment for ClickHouse"
  type        = bool
  default     = true
}

variable "zookeeper_namespace" {
  description = "Namespace for ZooKeeper deployment"
  type        = string
  default     = "zookeeper"
}

variable "zookeeper_replicas" {
  description = "Number of ZooKeeper replicas (1 or 3 recommended)"
  type        = number
  default     = 3
}

variable "zookeeper_image" {
  description = "ZooKeeper Docker image"
  type        = string
  default     = "public.ecr.aws/docker/library/zookeeper:3.8.4"
}

variable "zookeeper_storage_size" {
  description = "Storage size for ZooKeeper persistent volumes"
  type        = string
  default     = "50Gi"
}

variable "zookeeper_storage_class_name" {
  description = "Storage class name for ZooKeeper persistent volumes"
  type        = string
  default     = "gp3"
}

variable "zookeeper_memory_request" {
  description = "Memory request for ZooKeeper containers"
  type        = string
  default     = "2Gi"
}

variable "zookeeper_memory_limit" {
  description = "Memory limit for ZooKeeper containers"
  type        = string
  default     = "4Gi"
}

variable "zookeeper_cpu_request" {
  description = "CPU request for ZooKeeper containers"
  type        = string
  default     = "1"
}

variable "zookeeper_cpu_limit" {
  description = "CPU limit for ZooKeeper containers"
  type        = string
  default     = "2"
}

variable "zookeeper_heap_size" {
  description = "Initial heap size for ZooKeeper JVM"
  type        = string
  default     = "256M"
}

variable "zookeeper_max_heap_size" {
  description = "Maximum heap size for ZooKeeper JVM"
  type        = string
  default     = "2G"
}

variable "enable_zookeeper_monitoring" {
  description = "Enable Prometheus monitoring for ZooKeeper"
  type        = bool
  default     = false
}
