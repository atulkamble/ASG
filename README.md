# AWS EC2 Auto Scaling — Theory and Hands-On Lab

Build an Auto Scaling group (ASG) across two Availability Zones using an EC2 launch template. Start with **minimum 1, desired 2, maximum 4**. Then use CloudWatch CPU metrics to practice scale-out and scale-in.

## Introduction and definitions

Amazon EC2 Auto Scaling manages a fleet of EC2 instances. It launches instances to reach the group's desired capacity, replaces instances marked unhealthy, and can change desired capacity as demand changes.

| Term | Definition |
| --- | --- |
| Launch template | Versioned EC2 settings such as the AMI, instance type, security groups, storage, and user data. |
| Auto Scaling group (ASG) | Manages instance placement, health, and capacity. |
| Minimum capacity | Lower limit for desired capacity. In this lab, policies can scale down to one instance. |
| Desired capacity | The capacity the group currently aims to maintain. It starts at two and can change manually or through scaling policies. |
| Maximum capacity | Upper limit for desired capacity. In this lab, policies can scale out to four instances. |
| Scale out / scale in | Add instances / remove instances. |
| CloudWatch alarm | Evaluates metric data against a threshold over configured periods and can invoke a scaling policy. |
| Instance warmup | Gives a newly launched instance time to stabilize before its metrics contribute to dynamic scaling. |
| Health check grace period | Gives a new instance startup time before failed optional health checks can cause replacement. |

```mermaid
flowchart LR
  LT["Launch template"] --> ASG["Auto Scaling group"]
  ASG --> A["EC2 in AZ A"]
  ASG --> B["EC2 in AZ B"]
  CW["CloudWatch CPU metrics"] --> P["Scaling policy"]
  P -->|"Changes desired capacity"| ASG
```

## Prerequisites

- Use the same AWS Region throughout, for example `ap-south-1`. Pick two subnets in different Availability Zones within one VPC.
- For the Apache lab, the instances need outbound access to Amazon Linux package repositories. For direct browser testing, use public subnets with an internet gateway route, enable public IPv4 assignment, and allow TCP 80 from your public IP in the instance security group. For private instances, provide outbound package access and verify through Session Manager or an ALB.
- For SSH-based testing, choose a key pair and allow TCP 22 from your public IP. If using Session Manager, configure the instance profile and connectivity required by Systems Manager.
- AWS CLI credentials are required only for the optional CLI path.

## 1. Create a launch template in the EC2 console

1. Open **EC2 → Launch Templates → Create launch template**. Name it `asg-web-lt`. Optionally enable **Auto Scaling guidance**.
2. Under **Application and OS Images**, choose **Amazon Linux 2023 (64-bit x86)**. Choose `t3.micro` or an available x86-compatible instance type.
3. Choose your key pair if using SSH. Under **Network settings**, select the security group from your lab VPC and leave the subnet unset. You will choose the subnets when you create the ASG.
4. Under **Advanced details**, enable **Detailed CloudWatch monitoring** for one-minute EC2 CPU metrics and set **Metadata version** to require IMDSv2. Paste the contents of [user-data.sh](user-data.sh) into **User data** for the Apache example. Paste the script as plain text in the console.
5. Choose **Create launch template** and note the version number.

### Launch template examples

| Setting | Basic CPU scaling lab | Apache web server lab |
| --- | --- | --- |
| Template name | `asg-basic-lt` | `asg-web-lt` |
| AMI and instance type | Amazon Linux 2023 x86-64, `t3.micro` | Amazon Linux 2023 x86-64, `t3.micro` |
| Security group | Access for your chosen management method | TCP 80 from your test IP, plus management access as needed |
| User data | Leave blank | Paste [user-data.sh](user-data.sh) to install Apache and display the hostname |
| Availability Zones | Select subnets in the ASG wizard | Select subnets in the ASG wizard |

For a versioning exercise, select `asg-web-lt` and choose **Actions → Modify template (Create new version)**. Use version 1 as the source and change the heading in the user data. Update the ASG to use version 2. Newly launched instances use the selected version. Use **Instance refresh** when you want the group to replace existing instances with the new version.

## 2. Create the Auto Scaling group in the EC2 console

1. Open **EC2 → Auto Scaling Groups → Create Auto Scaling group**. Enter `asg-web-demo`, choose `asg-web-lt`, and select version **1**.
2. Under **Choose instance launch options**, use the template's instance type, select the lab VPC, and choose two subnets in different Availability Zones.
3. Keep the load balancer optional for this CPU-only lab. Keep EC2 health checks enabled.
4. Set **Desired capacity** to **2**, **Min desired capacity** to **1**, and **Max desired capacity** to **4**. Leave automatic scaling unconfigured for now. Enable **Default instance warmup** and use **120 seconds** as a starting value for this lab. Increase it if your instances take longer to stabilize.
5. Continue through notifications and tags, review, and choose **Create Auto Scaling group**.
6. Check **Activity** for successful launches and **Instance management** for two `InService` instances. For the public Apache example, visit each instance's public IPv4 address on HTTP and verify the page displays that instance's hostname.

## 3. Create scaling policies in the EC2 console

### Target tracking — one policy for both directions

1. Select `asg-web-demo` in **EC2 → Auto Scaling Groups**.
2. Open **Automatic scaling → Dynamic scaling policies → Create dynamic scaling policy**.
3. Choose **Target tracking scaling**, name it `cpu-50-target`, select **Average CPU utilization**, and set **Target value** to **50**.
4. Leave **Disable scale in** unchecked and choose **Create**.

AWS manages the policy's CloudWatch alarms. The policy adjusts desired capacity toward the target as group average CPU rises or falls. Scale-in can take longer than scale-out.

### Step scaling — separate scale-out and scale-in policies

For this exercise, turn off the target tracking policy under **Dynamic scaling policies** so you can observe the effect of each step policy independently.

1. In **CloudWatch → Alarms → All alarms → Create alarm**, select **EC2 → By Auto Scaling Group → CPUUtilization** for `asg-web-demo`.
2. Create both alarms using **Average**, a **1-minute** period with detailed monitoring, **2 of 2** datapoints to alarm, and **Treat missing data as missing**. With basic monitoring, use a **5-minute** period. Leave alarm actions empty during creation so you can attach the policies in EC2.

   | Alarm | Static condition | Step policy |
   | --- | --- | --- |
   | `asg-cpu-high` | CPU ≥ 65% | Add 1 capacity unit |
   | `asg-cpu-low` | CPU < 25% | Remove 1 capacity unit |

3. Back in the ASG's **Automatic scaling** tab, choose **Create dynamic scaling policy → Step scaling**. Name it `cpu-step-out`, select `asg-cpu-high`, and set the action to **Add 1 capacity unit** for the default range above the threshold. Choose **Create**.
4. Repeat with `cpu-step-in`, select `asg-cpu-low`, and set the action to **Remove 1 capacity unit** for the default range below the threshold. Choose **Create**.
5. Check the alarms in CloudWatch and correlate their state changes with the ASG **Activity** history. Idle CPU may trigger the low alarm before you start the load test.

## 4. Test and verify scaling

Connect to enough lab instances to raise the **group average**, and run the following on each. This starts one bounded CPU worker per vCPU for up to ten minutes.

```bash
for ((worker = 0; worker < $(nproc); worker++)); do
  timeout 10m yes > /dev/null &
done
wait
```

Watch the group CPU metric, **Activity**, and **Instance management**. Look for scale-out when the load is sustained and scale-in after the workers stop and low CPU persists. New instances can lower group average CPU, so the group may stabilize before reaching four. If no policy fires, check the alarm metric, monitoring period, warmup, and current desired capacity.

## Points to remember

- **Launch template = how to launch. ASG = where to launch and how much capacity to maintain. Scaling policy = when and how to resize.**
- Keep `minimum ≤ desired ≤ maximum`. Desired capacity is a changing target, and the actual in-service count can differ while instances launch or terminate.
- When an instance becomes unhealthy, replacement restores capacity toward the existing desired count. A scaling policy changes the desired count itself.
- CPU tracking uses the group's average. One busy instance can have limited impact as the group grows.
- Detailed EC2 monitoring supplies one-minute CPU data. ASG group metrics track counts such as desired and in-service capacity.
- An ASG manages instance capacity. An Application Load Balancer distributes HTTP traffic across registered targets.
- Pin a launch template version for reproducible labs. Use Instance Refresh when a configuration change must roll out to existing instances.

## 5. Clean up in the console

1. Delete the `asg-web-demo` group and confirm its EC2 instances terminate.
2. Delete the manually created step-scaling alarms and your lab launch templates.
3. If you created resources specifically for this lab, delete the load balancer, target group, security group, or NAT gateway after their dependencies are removed.

## Optional AWS CLI practice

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

Run from the repository root to create the launch template:

```bash
USER_DATA=$(base64 < user-data.sh | tr -d '\n')

aws ec2 create-launch-template \
  --launch-template-name asg-web-lt \
  --launch-template-data "{\"ImageId\":\"$AMI_ID\",\"InstanceType\":\"t3.micro\",\"SecurityGroupIds\":[\"$SG_ID\"],\"UserData\":\"$USER_DATA\",\"Monitoring\":{\"Enabled\":true},\"MetadataOptions\":{\"HttpTokens\":\"required\"}}" \
  --region "$AWS_REGION"
```

Create Auto Scaling Group:

```bash
aws autoscaling create-auto-scaling-group \
  --auto-scaling-group-name asg-web-demo \
  --launch-template 'LaunchTemplateName=asg-web-lt,Version=1' \
  --min-size 1 \
  --desired-capacity 2 \
  --max-size 4 \
  --default-instance-warmup 120 \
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

### CLI cleanup

```bash
aws autoscaling delete-auto-scaling-group \
  --auto-scaling-group-name asg-web-demo \
  --force-delete \
  --region "$AWS_REGION"

aws ec2 delete-launch-template \
  --launch-template-name asg-web-lt \
  --region "$AWS_REGION"
```

## AWS documentation

- [Create a launch template](https://docs.aws.amazon.com/autoscaling/ec2/userguide/create-launch-template.html)
- [Create an Auto Scaling group](https://docs.aws.amazon.com/autoscaling/ec2/userguide/create-asg-launch-template.html)
- [Create a target tracking scaling policy](https://docs.aws.amazon.com/autoscaling/ec2/userguide/policy_creating.html)
- [Create a step scaling policy for scale out](https://docs.aws.amazon.com/autoscaling/ec2/userguide/step-scaling-create-scale-out-policy.html)
- [Create a step scaling policy for scale in](https://docs.aws.amazon.com/autoscaling/ec2/userguide/step-scaling-create-scale-in-policy.html)
