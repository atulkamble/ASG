# AWS EC2 Auto Scaling - Beginner Hands-On

## Objective
Create a Launch Template and an Auto Scaling Group (ASG) with **Min = 1, Desired = 2, Max = 4**.

## Architecture

```mermaid
flowchart LR
  LT[Launch Template] --> ASG[Auto Scaling Group]
  ASG --> A[EC2 - AZ A]
  ASG --> B[EC2 - AZ B]
  CW[CloudWatch CPU Metric] --> P[Scaling Policy]
  P --> ASG
```

## Prerequisites
- AWS account
- AWS CLI configured (for CLI practice)
- Existing VPC and at least two subnet IDs
- Security Group allowing HTTP 80; SSH 22 is optional

## Option A - AWS Console Practice
1. Open **EC2 > Launch Templates > Create launch template**.
2. Select Amazon Linux, a small instance type, your Security Group, and paste `user-data.sh` under Advanced details > User data.
3. Open **EC2 > Auto Scaling Groups > Create Auto Scaling group**.
4. Select the Launch Template.
5. Select your VPC and at least two subnets.
6. Set **Min = 1, Desired = 2, Max = 4**.
7. Create the ASG and wait for two instances to launch.
8. Add a **Target Tracking** policy with Average CPU utilization around 50%.
9. Observe **Activity** and **Instance management** while testing load.

## Option B - AWS CLI Practice

Set your own values first:

```bash
export AWS_REGION=ap-south-1
export SG_ID=sg-xxxxxxxx
export SUBNET_1=subnet-xxxxxxxx
export SUBNET_2=subnet-yyyyyyyy
```

Find a recent Amazon Linux 2023 AMI using the AWS-managed SSM parameter:

```bash
AMI_ID=$(aws ssm get-parameter \
  --name /aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64 \
  --query 'Parameter.Value' \
  --output text \
  --region "$AWS_REGION")

echo "$AMI_ID"
```

Create Launch Template:

```bash
USER_DATA=$(base64 < user-data.sh | tr -d '\n')

aws ec2 create-launch-template \
  --launch-template-name asg-web-lt \
  --launch-template-data "{\"ImageId\":\"$AMI_ID\",\"InstanceType\":\"t3.micro\",\"SecurityGroupIds\":[\"$SG_ID\"],\"UserData\":\"$USER_DATA\"}" \
  --region "$AWS_REGION"
```

Create Auto Scaling Group:

```bash
aws autoscaling create-auto-scaling-group \
  --auto-scaling-group-name asg-web-demo \
  --launch-template 'LaunchTemplateName=asg-web-lt,Version=$Latest' \
  --min-size 1 \
  --desired-capacity 2 \
  --max-size 4 \
  --vpc-zone-identifier "$SUBNET_1,$SUBNET_2" \
  --region "$AWS_REGION"
```

Add Target Tracking policy:

```bash
aws autoscaling put-scaling-policy \
  --auto-scaling-group-name asg-web-demo \
  --policy-name cpu-50-target \
  --policy-type TargetTrackingScaling \
  --target-tracking-configuration '{"PredefinedMetricSpecification":{"PredefinedMetricType":"ASGAverageCPUUtilization"},"TargetValue":50.0}' \
  --region "$AWS_REGION"
```

Check ASG:

```bash
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names asg-web-demo \
  --region "$AWS_REGION"
```

## Optional CPU Test
On one EC2 instance, run a temporary CPU load and watch CloudWatch/ASG Activity:

```bash
yes > /dev/null &
yes > /dev/null &
```

Stop the load:

```bash
pkill yes
```

> Scaling is based on the **ASG average CPU**, so one busy instance may not always be enough to trigger scale-out quickly. For a predictable demo, create load on multiple instances or temporarily use a lower target.

## Cleanup

```bash
aws autoscaling delete-auto-scaling-group \
  --auto-scaling-group-name asg-web-demo \
  --force-delete \
  --region "$AWS_REGION"

aws ec2 delete-launch-template \
  --launch-template-name asg-web-lt \
  --region "$AWS_REGION"
```

## Key Learning
- **Launch Template** defines *how* EC2 instances are created.
- **ASG** defines *how many* instances should run.
- **Min / Desired / Max** define capacity boundaries.
- **Scaling Policy + CloudWatch metric** changes desired capacity automatically.


# AWS EC2 Auto Scaling — Training & Hands-On Pack

I used your teaching sequence:

1. **Introduction to Auto Scaling**
2. **Create a Launch Template**
3. **Create an Auto Scaling Group**
4. Configure **Minimum, Desired, Maximum Capacity**
5. Understand **Scale Out / Scale In**
6. Configure **Target Tracking Scaling Policy**
7. Monitor using **CloudWatch**
8. Test automatic scaling
9. Cleanup resources

### Capacity example

| Setting | Value | Meaning                   |
| ------- | ----: | ------------------------- |
| Minimum | **1** | Never go below 1 EC2      |
| Desired | **2** | Normally maintain 2 EC2s  |
| Maximum | **4** | Never scale beyond 4 EC2s |

**Simple flow:** `Launch Template → Auto Scaling Group → EC2 Instances → CloudWatch → Scaling Policy → Scale Out / Scale In`

## Downloadable files

* [To-Do List — todo.txt](sandbox:/mnt/data/aws-auto-scaling-training/todo.txt)
* [Excalidraw Architecture — auto-scaling.excalidraw](sandbox:/mnt/data/aws-auto-scaling-training/auto-scaling.excalidraw)
* [Mermaid Diagram — auto-scaling.mmd](sandbox:/mnt/data/aws-auto-scaling-training/auto-scaling.mmd)
* [tldraw Whiteboard — auto-scaling-terms.tldr](sandbox:/mnt/data/aws-auto-scaling-training/auto-scaling-terms.tldr)
* [Terms & Definitions — terms.txt](sandbox:/mnt/data/aws-auto-scaling-training/terms.txt)
* [GitHub Practice Project — ZIP](sandbox:/mnt/data/aws-auto-scaling-training/aws-auto-scaling-practice.zip)
* [GitHub README.md](sandbox:/mnt/data/aws-auto-scaling-training/aws-auto-scaling-practice/README.md)
* [EC2 User Data Script](sandbox:/mnt/data/aws-auto-scaling-training/aws-auto-scaling-practice/user-data.sh)

### Mermaid preview/code

```mermaid

```

The **GitHub project ZIP** includes both **AWS Console practice and AWS CLI commands**, Launch Template creation, ASG creation with `Min=1 / Desired=2 / Max=4`, CPU target-tracking policy, scaling test, verification, and cleanup commands.
