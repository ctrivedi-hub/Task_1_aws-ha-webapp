#===============================================================================
# MAIN.TF - Main Infrastructure Configuration
#===============================================================================
# This file contains all the AWS resources for our Highly Available Web App.
# Resources are organized in logical sections with detailed comments.
#===============================================================================

#===============================================================================
# SECTION 1: TERRAFORM & PROVIDER CONFIGURATION
#===============================================================================
# This tells Terraform which cloud provider to use and how to authenticate.

terraform {
  # Minimum Terraform version required
  required_version = ">= 0.14"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 4.0"  # Use AWS provider version 4.x
    }
  }
}

# Configure the AWS Provider
# Terraform will use credentials from AWS CLI (~/.aws/credentials)
provider "aws" {
  region = var.aws_region  # Uses the variable we defined (ap-south-1)
}

#===============================================================================
# SECTION 2: DATA SOURCES
#===============================================================================
# Data sources fetch information from AWS that already exists.
# We use this to get the latest Amazon Linux 2 AMI ID automatically.

data "aws_ami" "amazon_linux_2" {
  most_recent = true
  owners      = ["amazon"]  # Only AMIs owned by Amazon

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]  # Amazon Linux 2, 64-bit
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]  # Hardware Virtual Machine (modern/fast)
  }
}

#===============================================================================
# SECTION 3: VPC (Virtual Private Cloud)
#===============================================================================
# VPC is your isolated network in AWS. All our resources will live here.

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr  # 10.0.0.0/16
  enable_dns_hostnames = true          # Allows EC2 to get DNS names
  enable_dns_support   = true          # Enables DNS resolution

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

#===============================================================================
# SECTION 4: INTERNET GATEWAY
#===============================================================================
# Internet Gateway allows resources in VPC to communicate with the internet.
# Think of it as the "door" between your VPC and the internet.

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id  # Attach to our VPC

  tags = {
    Name = "${var.project_name}-igw"
  }
}

#===============================================================================
# SECTION 5: PUBLIC SUBNETS
#===============================================================================
# Subnets are subdivisions of the VPC. We create 2 subnets in different
# Availability Zones for high availability.

resource "aws_subnet" "public" {
  count = 2  # Create 2 subnets

  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]  # 10.0.1.0/24 or 10.0.2.0/24
  availability_zone       = var.availability_zones[count.index]   # ap-south-1a or ap-south-1b
  map_public_ip_on_launch = true  # Instances get public IPs automatically

  tags = {
    Name = "${var.project_name}-public-subnet-${count.index + 1}"
  }
}

#===============================================================================
# SECTION 6: ROUTE TABLE
#===============================================================================
# Route table defines where network traffic should go.
# We create a route to send internet-bound traffic (0.0.0.0/0) to the IGW.

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"              # All internet traffic
    gateway_id = aws_internet_gateway.main.id  # Goes through IGW
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

# Associate route table with each public subnet
resource "aws_route_table_association" "public" {
  count = 2

  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

#===============================================================================
# SECTION 7: SECURITY GROUPS
#===============================================================================
# Security Groups are virtual firewalls that control inbound/outbound traffic.

#-------------------------------------------------------------------------------
# ALB Security Group - Controls traffic TO the Load Balancer
#-------------------------------------------------------------------------------
resource "aws_security_group" "alb" {
  name        = "${var.project_name}-alb-sg"
  description = "Security group for Application Load Balancer"
  vpc_id      = aws_vpc.main.id

  # Inbound Rule: Allow HTTP (port 80) from anywhere on the internet
  ingress {
    description = "HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # 0.0.0.0/0 means "anywhere"
  }

  # Outbound Rule: Allow all outbound traffic
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"           # -1 means "all protocols"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-alb-sg"
  }
}

#-------------------------------------------------------------------------------
# EC2 Security Group - Controls traffic TO the EC2 instances
#-------------------------------------------------------------------------------
resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-ec2-sg"
  description = "Security group for EC2 instances"
  vpc_id      = aws_vpc.main.id

  # Inbound Rule: Allow HTTP ONLY from the ALB (not from internet directly)
  # This is a security best practice - instances are not directly accessible
  ingress {
    description     = "HTTP from ALB only"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]  # Only from ALB's security group
  }

  # Outbound Rule: Allow all outbound (needed for updates, metadata, etc.)
  egress {
    description = "Allow all outbound"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}

#===============================================================================
# SECTION 8: APPLICATION LOAD BALANCER (ALB)
#===============================================================================
# ALB distributes incoming traffic across multiple EC2 instances.

resource "aws_lb" "main" {
  name               = "${var.project_name}-alb"
  internal           = false                    # Internet-facing (not internal)
  load_balancer_type = "application"            # Layer 7 (HTTP/HTTPS)
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id  # Deploy in both public subnets

  # Deletion protection - set to false for easy cleanup during testing
  enable_deletion_protection = false

  tags = {
    Name = "${var.project_name}-alb"
  }
}

#===============================================================================
# SECTION 9: TARGET GROUP
#===============================================================================
# Target Group is where ALB sends traffic. It also performs health checks.

resource "aws_lb_target_group" "main" {
  name     = "${var.project_name}-tg"
  port     = 80                # Instances listen on port 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  # Health Check Configuration
  # ALB periodically checks if instances are healthy
  health_check {
    enabled             = true
    healthy_threshold   = 2      # 2 consecutive successes = healthy
    unhealthy_threshold = 2      # 2 consecutive failures = unhealthy
    timeout             = 5      # Wait 5 seconds for response
    interval            = 30     # Check every 30 seconds
    path                = "/"    # Check the root path
    protocol            = "HTTP"
    matcher             = "200"  # Expect HTTP 200 OK
  }

  tags = {
    Name = "${var.project_name}-tg"
  }
}

#===============================================================================
# SECTION 10: ALB LISTENER
#===============================================================================
# Listener defines what port ALB listens on and where to send traffic.

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port              = 80      # Listen on port 80
  protocol          = "HTTP"

  # Default action: forward traffic to target group
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }
}

#===============================================================================
# SECTION 11: LAUNCH TEMPLATE
#===============================================================================
# Launch Template is a blueprint for EC2 instances.
# Auto Scaling Group uses this to know how to create new instances.

resource "aws_launch_template" "web" {
  name_prefix   = "${var.project_name}-lt-"
  image_id      = data.aws_ami.amazon_linux_2.id  # Latest Amazon Linux 2
  instance_type = var.instance_type                # t2.micro (free tier)

  # Network configuration
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.ec2.id]
  }

  # User data script - runs when instance launches
  # base64encode is required by AWS for user data
  user_data = base64encode(file("${path.module}/userdata.sh"))

  # Enable detailed monitoring for better scaling responsiveness
  monitoring {
    enabled = true
  }

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "${var.project_name}-web-instance"
    }
  }

  # Create new launch template version before destroying old one
  lifecycle {
    create_before_destroy = true
  }
}

#===============================================================================
# SECTION 12: AUTO SCALING GROUP (ASG)
#===============================================================================
# ASG automatically manages EC2 instances based on demand.
# It ensures we always have the right number of healthy instances.

resource "aws_autoscaling_group" "web" {
  name                = "${var.project_name}-asg"
  vpc_zone_identifier = aws_subnet.public[*].id  # Launch in both AZs
  target_group_arns   = [aws_lb_target_group.main.arn]

  # Capacity configuration
  min_size         = var.asg_min_size          # Minimum 1 instance
  max_size         = var.asg_max_size          # Maximum 3 instances
  desired_capacity = var.asg_desired_capacity  # Start with 2 instances

  # Health check configuration
  health_check_type         = "ELB"  # Use ALB health checks (not just EC2)
  health_check_grace_period = 300    # Wait 5 minutes before checking new instances

  # Use the launch template we created
  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }

  # Instance refresh - for rolling updates
  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-web-instance"
    propagate_at_launch = true
  }

  # Wait for instances to be healthy before considering ASG created
  wait_for_capacity_timeout = "10m"
}

#===============================================================================
# SECTION 13: AUTO SCALING POLICIES
#===============================================================================
# Scaling policies define WHEN to scale and by HOW MUCH.

#-------------------------------------------------------------------------------
# Scale OUT Policy (Add instances when CPU > 60%)
#-------------------------------------------------------------------------------
resource "aws_autoscaling_policy" "scale_out" {
  name                   = "${var.project_name}-scale-out"
  autoscaling_group_name = aws_autoscaling_group.web.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = 1         # Add 1 instance
  cooldown               = 300       # Wait 5 minutes before scaling again

  policy_type = "SimpleScaling"
}

# CloudWatch Alarm that triggers Scale OUT
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project_name}-high-cpu"
  alarm_description   = "Scale out when CPU exceeds ${var.scale_out_cpu_threshold}%"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2                    # Check 2 consecutive periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60                   # 1 minute periods
  statistic           = "Average"
  threshold           = var.scale_out_cpu_threshold  # 60%

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_out.arn]
}

#-------------------------------------------------------------------------------
# Scale IN Policy (Remove instances when CPU < 20%)
#-------------------------------------------------------------------------------
resource "aws_autoscaling_policy" "scale_in" {
  name                   = "${var.project_name}-scale-in"
  autoscaling_group_name = aws_autoscaling_group.web.name
  adjustment_type        = "ChangeInCapacity"
  scaling_adjustment     = -1        # Remove 1 instance
  cooldown               = 300       # Wait 5 minutes before scaling again

  policy_type = "SimpleScaling"
}

# CloudWatch Alarm that triggers Scale IN
resource "aws_cloudwatch_metric_alarm" "low_cpu" {
  alarm_name          = "${var.project_name}-low-cpu"
  alarm_description   = "Scale in when CPU drops below ${var.scale_in_cpu_threshold}%"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2                   # Check 2 consecutive periods
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60                  # 1 minute periods
  statistic           = "Average"
  threshold           = var.scale_in_cpu_threshold  # 20%

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_in.arn]
}


