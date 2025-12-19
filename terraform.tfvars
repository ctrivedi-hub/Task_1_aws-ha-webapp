#===============================================================================
# TERRAFORM.TFVARS - Variable Values
#===============================================================================
# This file contains the actual values for the variables defined in variables.tf
# You can modify these values to customize your deployment.
#
# NOTE: This file should NOT be committed to version control if it contains
# sensitive data (API keys, passwords, etc.). Our file is safe as it only
# contains infrastructure configuration.
#===============================================================================

# AWS Region - Mumbai (closest to India)
aws_region = "ap-south-1"

# Project name prefix for all resources
project_name = "ha-webapp"

# VPC CIDR block
vpc_cidr = "10.0.0.0/16"

# Public subnet CIDRs (one per Availability Zone)
public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]

# Availability Zones in Mumbai region
availability_zones = ["ap-south-1a", "ap-south-1b"]

# EC2 instance type (t3.micro is free tier eligible in ap-south-1)
instance_type = "t3.micro"

# Auto Scaling Group configuration
asg_min_size         = 1  # Never go below 1 instance
asg_max_size         = 3  # Never exceed 3 instances
asg_desired_capacity = 2  # Start with 2 instances

# Scaling thresholds
scale_out_cpu_threshold = 60  # Add instance when CPU > 60%
scale_in_cpu_threshold  = 20  # Remove instance when CPU < 20%

