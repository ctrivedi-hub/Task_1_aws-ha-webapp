#===============================================================================
# VARIABLES.TF - Input Variables for the Infrastructure
#===============================================================================
# This file defines all the configurable parameters for our infrastructure.
# Variables make the code reusable - you can change values without modifying
# the main code.
#===============================================================================

#-------------------------------------------------------------------------------
# AWS REGION
#-------------------------------------------------------------------------------
# The AWS region where all resources will be created.
# Mumbai (ap-south-1) is closest to India for lowest latency.
variable "aws_region" {
  description = "AWS region where resources will be created"
  type        = string
  default     = "ap-south-1"
}

#-------------------------------------------------------------------------------
# PROJECT NAMING
#-------------------------------------------------------------------------------
# A prefix added to all resource names for easy identification.
# Example: "ha-webapp-vpc", "ha-webapp-alb", etc.
variable "project_name" {
  description = "Project name prefix for all resources"
  type        = string
  default     = "ha-webapp"
}

#-------------------------------------------------------------------------------
# VPC CONFIGURATION
#-------------------------------------------------------------------------------
# CIDR block defines the IP address range for our Virtual Private Cloud.
# 10.0.0.0/16 gives us 65,536 IP addresses (10.0.0.0 - 10.0.255.255)
variable "vpc_cidr" {
  description = "CIDR block for the VPC"
  type        = string
  default     = "10.0.0.0/16"
}

# Subnets are smaller networks within the VPC.
# We need 2 subnets in different Availability Zones for high availability.
variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets (one per AZ)"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
  # 10.0.1.0/24 = 256 IPs (10.0.1.0 - 10.0.1.255) for AZ-A
  # 10.0.2.0/24 = 256 IPs (10.0.2.0 - 10.0.2.255) for AZ-B
}

# Which Availability Zones to use in Mumbai region
variable "availability_zones" {
  description = "Availability Zones for high availability"
  type        = list(string)
  default     = ["ap-south-1a", "ap-south-1b"]
}

#-------------------------------------------------------------------------------
# EC2 INSTANCE CONFIGURATION
#-------------------------------------------------------------------------------
# Instance type determines CPU, memory, and cost.
# t3.micro is FREE TIER eligible in ap-south-1 (750 hours/month for 12 months)
variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

#-------------------------------------------------------------------------------
# AUTO SCALING CONFIGURATION
#-------------------------------------------------------------------------------
# Minimum instances - ASG will never go below this (even during scale-in)
variable "asg_min_size" {
  description = "Minimum number of instances in Auto Scaling Group"
  type        = number
  default     = 1
}

# Maximum instances - ASG will never exceed this (even during scale-out)
variable "asg_max_size" {
  description = "Maximum number of instances in Auto Scaling Group"
  type        = number
  default     = 3
}

# Desired count - How many instances ASG tries to maintain
variable "asg_desired_capacity" {
  description = "Desired number of instances in Auto Scaling Group"
  type        = number
  default     = 2
}

#-------------------------------------------------------------------------------
# SCALING THRESHOLDS
#-------------------------------------------------------------------------------
# When average CPU exceeds this %, add more instances
variable "scale_out_cpu_threshold" {
  description = "CPU percentage threshold to trigger scale out"
  type        = number
  default     = 60
}

# When average CPU drops below this %, remove instances
variable "scale_in_cpu_threshold" {
  description = "CPU percentage threshold to trigger scale in"
  type        = number
  default     = 20
}

