# Amazon EC2 Auto Scaling (ASG)

An Auto Scaling group manages a fleet of EC2 instances. It replaces unhealthy instances and can add or remove instances as demand changes.

**Example:** A website starts with two servers. When traffic increases and average CPU stays high, the group can add servers. When traffic drops, it can remove servers to reduce cost.

## Key concepts

| Concept | What it means |
| --- | --- |
| Launch template | The settings for each new EC2 instance, such as the AMI, instance type, security group, and startup script. |
| Auto Scaling group | Chooses where to launch instances and maintains the group's desired capacity. |
| Scaling policy | Changes desired capacity based on a metric, such as average CPU utilization. |
| Scale out / scale in | Add instances / remove instances. |
| Health check | Detects an unhealthy instance so the group can replace it. |

### Minimum, desired, and maximum capacity

| Setting | Lab value | What it controls |
| --- | ---: | --- |
| Minimum | 1 | How far the group can scale in |
| Desired | 2 | How many instances the group currently aims to run |
| Maximum | 4 | How far the group can scale out |

If demand rises, a scaling policy might change desired capacity from **2 to 3**. If an instance fails while desired capacity is **2**, the group replaces it and still aims for **2**.

## Console lab

### 1. Create a launch template

Use one AWS Region and a VPC with two public subnets in different Availability Zones. For direct HTTP and SSH access, use subnets with an internet gateway route and public IPv4 auto-assignment. Have a key pair and a security group that allows inbound TCP **22** and **80** from your public IP, plus outbound access to install Apache.

1. Open **EC2 → Launch Templates → Create launch template**. Name it `asg-lab-lt`.
2. Choose **Amazon Linux 2023 (64-bit x86)** and **t3.micro**. Select the key pair and security group. Choose the subnets later, when you create the ASG.
3. Under **Advanced details**, enable **Detailed CloudWatch monitoring** for one-minute CPU metrics. Paste [user-data.sh](user-data.sh) into **User data** to install Apache and display the instance hostname. For a CPU-only lab, leave user data blank.
4. Choose **Create launch template**.

### 2. Create the Auto Scaling group

1. Open **EC2 → Auto Scaling Groups → Create Auto Scaling group**. Name it `asg-lab` and select version **1** of `asg-lab-lt`.
2. Select the VPC and two subnets. Skip the load balancer and keep EC2 health checks.
3. Set **minimum 1**, **desired 2**, and **maximum 4**. Create the group.
4. Under **Instance management**, wait for both instances to show `InService`. If you used the Apache script, open each instance's public IP over HTTP.

### 3. Add a scaling policy

1. In the group, open **Automatic scaling → Dynamic scaling policies → Create dynamic scaling policy**.
2. Choose **Target tracking scaling**, select **Average CPU utilization**, and set the target to **50**.
3. Leave **Disable scale in** unchecked and create the policy. The same policy can add or remove instances.

### 4. Observe scaling

SSH to each running instance as `ec2-user` and run this temporary CPU load:

```bash
cpu_count=$(nproc)
for ((worker = 0; worker < cpu_count; worker++)); do
  timeout 10m yes > /dev/null &
done
wait
```

Watch **Activity** for scaling events and **Instance management** for instance counts. Sustained high group CPU can trigger scale-out. After the load ends, allow several minutes for scale-in.

### 5. Clean up

Delete the Auto Scaling group and confirm its instances terminate. Delete the launch template and the security group if you created it for this lab.

## Points to remember

- The launch template defines **how** each instance is built. The ASG defines **where** it runs and **how many** to maintain.
- Desired capacity is a target. The running count can differ while instances launch or terminate.
- The policy uses **group average CPU**. A single busy instance might have little effect in a larger group.
- An ASG manages capacity. A load balancer distributes traffic.

[AWS launch template guide](https://docs.aws.amazon.com/autoscaling/ec2/userguide/create-launch-template.html) · [AWS target tracking guide](https://docs.aws.amazon.com/autoscaling/ec2/userguide/policy_creating.html)
