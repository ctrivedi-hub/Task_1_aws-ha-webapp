# 🚀 Highly Available Web App with ALB + EC2 Auto Scaling

A production-ready, highly available web application infrastructure on AWS using Terraform.

![AWS](https://img.shields.io/badge/AWS-FF9900?style=for-the-badge&logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Apache](https://img.shields.io/badge/Apache-D22128?style=for-the-badge&logo=apache&logoColor=white)

---

## 📐 Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                          AWS REGION (ap-south-1)                            │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │                          VPC (10.0.0.0/16)                            │  │
│  │                                                                       │  │
│  │                      ┌─────────────────────┐                          │  │
│  │                      │   INTERNET GATEWAY  │                          │  │
│  │                      └──────────┬──────────┘                          │  │
│  │                                 │                                     │  │
│  │                                 ▼                                     │  │
│  │              ┌──────────────────────────────────────┐                 │  │
│  │              │   APPLICATION LOAD BALANCER (ALB)    │                 │  │
│  │              │          (Internet-facing)           │                 │  │
│  │              └──────────────────┬───────────────────┘                 │  │
│  │                                 │                                     │  │
│  │                    ┌────────────┴────────────┐                        │  │
│  │                    ▼                         ▼                        │  │
│  │  ┌──────────────────────────┐  ┌──────────────────────────┐           │  │
│  │  │   Availability Zone A    │  │   Availability Zone B    │           │  │
│  │  │      (ap-south-1a)       │  │      (ap-south-1b)       │           │  │
│  │  │  ┌────────────────────┐  │  │  ┌────────────────────┐  │           │  │
│  │  │  │   Public Subnet    │  │  │  │   Public Subnet    │  │           │  │
│  │  │  │   10.0.1.0/24      │  │  │  │   10.0.2.0/24      │  │           │  │
│  │  │  │  ┌──────────────┐  │  │  │  │  ┌──────────────┐  │  │           │  │
│  │  │  │  │ EC2 (Apache) │  │  │  │  │  │ EC2 (Apache) │  │  │           │  │
│  │  │  │  │  t3.micro    │  │  │  │  │  │  t3.micro    │  │  │           │  │
│  │  │  │  └──────────────┘  │  │  │  │  └──────────────┘  │  │           │  │
│  │  │  └────────────────────┘  │  │  └────────────────────┘  │           │  │
│  │  └──────────────────────────┘  └──────────────────────────┘           │  │
│  │                                                                       │  │
│  │  ┌─────────────────────────────────────────────────────────────────┐  │  │
│  │  │                     AUTO SCALING GROUP                          │  │  │
│  │  │         Min: 1  │  Desired: 2  │  Max: 3                        │  │  │
│  │  │   Scale OUT: CPU > 60%  │  Scale IN: CPU < 20%                  │  │  │
│  │  └─────────────────────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 🎯 Features

- **High Availability**: Multi-AZ deployment across 2 Availability Zones
- **Auto Scaling**: Automatically scales between 1-3 instances based on CPU utilization
- **Load Balancing**: Application Load Balancer distributes traffic evenly
- **Health Checks**: Automatic detection and replacement of unhealthy instances
- **Infrastructure as Code**: Fully automated deployment using Terraform

---

## 📁 Project Structure

```
aws-ha-webapp/
├── main.tf           # Main infrastructure resources
├── variables.tf      # Input variable definitions
├── outputs.tf        # Output values
├── terraform.tfvars  # Variable values (customize here)
├── userdata.sh       # EC2 bootstrap script (installs Apache)
├── .gitignore        # Git ignore rules
└── README.md         # This file
```

---

## 🛠️ Prerequisites

- [Terraform](https://www.terraform.io/downloads.html) >= 0.14
- [AWS CLI](https://aws.amazon.com/cli/) configured with credentials
- AWS Account with appropriate permissions

---

## 🚀 Quick Start

### 1. Clone the repository

```bash
git clone https://github.com/ctrivedi-hub/Task_1_aws-ha-webapp.git
cd Task_1_aws-ha-webapp
```

### 2. Configure AWS CLI

```bash
aws configure
# Enter your AWS Access Key ID
# Enter your AWS Secret Access Key
# Default region: ap-south-1
# Default output format: json
```

### 3. Initialize Terraform

```bash
terraform init
```

### 4. Preview the changes

```bash
terraform plan
```

### 5. Deploy the infrastructure

```bash
terraform apply
```

Type `yes` when prompted. Deployment takes ~3-5 minutes.

### 6. Access your web app

After deployment, Terraform will output the ALB URL:

```
alb_dns_name = "http://ha-webapp-alb-xxxxx.ap-south-1.elb.amazonaws.com"
```

Open this URL in your browser!

---

## ⚙️ Configuration

Edit `terraform.tfvars` to customize:

| Variable | Default | Description |
|----------|---------|-------------|
| `aws_region` | ap-south-1 | AWS region |
| `instance_type` | t3.micro | EC2 instance type (Free Tier) |
| `asg_min_size` | 1 | Minimum instances |
| `asg_max_size` | 3 | Maximum instances |
| `asg_desired_capacity` | 2 | Desired instance count |
| `scale_out_cpu_threshold` | 60 | CPU % to scale out |
| `scale_in_cpu_threshold` | 20 | CPU % to scale in |

---

## 🧪 Testing

### Test Load Balancing

1. Open the ALB URL in your browser
2. Refresh the page multiple times
3. Observe the **Instance ID** changing (traffic distributed across instances)

### Test Failover

1. Get instance IDs:
   ```bash
   aws ec2 describe-instances --filters "Name=tag:Name,Values=ha-webapp-web-instance" \
     --query "Reservations[*].Instances[*].[InstanceId,Placement.AvailabilityZone]" --output table
   ```

2. Terminate one instance:
   ```bash
   aws ec2 terminate-instances --instance-ids <INSTANCE_ID>
   ```

3. Refresh the web app - it should still work! ✅

4. After ~2-3 minutes, ASG will launch a replacement instance

---

## 🧹 Cleanup

**Important**: Destroy resources when done to avoid AWS charges!

```bash
terraform destroy
```

Type `yes` when prompted.

---

## 💰 Cost Estimation

| Resource | Cost (ap-south-1) |
|----------|-------------------|
| t3.micro EC2 (x2) | Free Tier (750 hrs/month) |
| Application Load Balancer | ~$16.50/month |
| Data Transfer | Variable |

> 💡 **Tip**: Always run `terraform destroy` when not using the infrastructure.

---

## 📚 Key Concepts

### What is High Availability?
Deploying resources across multiple Availability Zones ensures your application remains available even if one data center fails.

### What is Auto Scaling?
Auto Scaling automatically adjusts the number of EC2 instances based on demand:
- **Scale Out**: Add instances when CPU > 60%
- **Scale In**: Remove instances when CPU < 20%

### What is a Load Balancer?
The Application Load Balancer (ALB) distributes incoming traffic across multiple healthy instances, ensuring no single instance is overwhelmed.

---

## 🤝 Contributing

Feel free to fork this repository and submit pull requests!

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).

---

## 👤 Author

Created as part of AWS learning task - Highly Available Web App deployment.

---

**⭐ Star this repo if you found it helpful!**

