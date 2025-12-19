#===============================================================================
# OUTPUTS.TF - Output Values
#===============================================================================
# Outputs display useful information after Terraform applies the configuration.
# These values are shown in the terminal after 'terraform apply' completes.
#===============================================================================

#-------------------------------------------------------------------------------
# ALB URL - The main URL to access your web application
#-------------------------------------------------------------------------------
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer - use this to access your web app"
  value       = "http://${aws_lb.main.dns_name}"
}

#-------------------------------------------------------------------------------
# VPC Information
#-------------------------------------------------------------------------------
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.main.id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = aws_subnet.public[*].id
}

#-------------------------------------------------------------------------------
# Auto Scaling Group Information
#-------------------------------------------------------------------------------
output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = aws_autoscaling_group.web.name
}

output "asg_min_size" {
  description = "Minimum size of the Auto Scaling Group"
  value       = aws_autoscaling_group.web.min_size
}

output "asg_max_size" {
  description = "Maximum size of the Auto Scaling Group"
  value       = aws_autoscaling_group.web.max_size
}

#-------------------------------------------------------------------------------
# Target Group Information
#-------------------------------------------------------------------------------
output "target_group_arn" {
  description = "ARN of the Target Group"
  value       = aws_lb_target_group.main.arn
}

#-------------------------------------------------------------------------------
# AMI Information
#-------------------------------------------------------------------------------
output "ami_id" {
  description = "AMI ID used for EC2 instances"
  value       = data.aws_ami.amazon_linux_2.id
}

#-------------------------------------------------------------------------------
# Helpful Commands
#-------------------------------------------------------------------------------
output "helpful_commands" {
  description = "Useful AWS CLI commands for testing"
  value       = <<-EOT
    
    ============================================================
    🎉 DEPLOYMENT SUCCESSFUL! Here are some useful commands:
    ============================================================
    
    📌 View running instances:
       aws ec2 describe-instances --filters "Name=tag:Name,Values=ha-webapp-web-instance" --query "Reservations[*].Instances[*].[InstanceId,State.Name,PrivateIpAddress,Placement.AvailabilityZone]" --output table
    
    📌 View Target Group health:
       aws elbv2 describe-target-health --target-group-arn ${aws_lb_target_group.main.arn}
    
    📌 View Auto Scaling activities:
       aws autoscaling describe-scaling-activities --auto-scaling-group-name ${aws_autoscaling_group.web.name} --max-items 5
    
    📌 Terminate an instance to test failover (replace INSTANCE_ID):
       aws ec2 terminate-instances --instance-ids INSTANCE_ID
    
    📌 To destroy all resources when done:
       terraform destroy
    
    ============================================================
  EOT
}


