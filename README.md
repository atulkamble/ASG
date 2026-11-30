# Amazon EC2 Auto Scaling Lab

Launch two EC2 instances across two Availability Zones, then use CPU load to see the group add and remove instances.

## What to know first

| Term | Meaning |
| --- | --- |
| Launch template | A versioned set of EC2 settings, including the AMI, instance type, security group, and startup script. |
| Auto Scaling group (ASG) | Manages where instances run, replaces unhealthy instances, and works to maintain the desired capacity. |
| Scaling policy | Changes the desired capacity in response to a metric such as average CPU utilization. |
| Scale out / scale in | Add instances / remove instances. |

The lab starts at **2 instances** and can scale between **1 and 4**.

| Capacity | Lab value | Meaning |
| --- | ---: | --- |
| Minimum | 1 | Lowest desired capacity the policy can set |
| Desired | 2 | Initial number of instances the group aims to run |
| Maximum | 4 | Highest desired capacity the policy can set |

```mermaid
flowchart TD
    LT["Launch template"] --> ASG["Auto Scaling group"]
    ASG --> A["EC2 in Availability Zone A"]
    ASG --> B["EC2 in Availability Zone B"]
    A --> CW["CloudWatch group CPU average"]
    B --> CW
    CW --> P["Scaling policy"]
    P -->|"Adjusts desired capacity"| ASG
```

## 1. Prepare the network

Use one AWS Region and two public subnets in different Availability Zones in the same VPC. For this lab, each subnet needs a route to an internet gateway and **auto-assign public IPv4** enabled. Select a security group that allows outbound access for package installation. Allow inbound SSH (TCP 22) from your public IP for the CPU test. For Apache, also allow HTTP (TCP 80) from your public IP. Have an EC2 key pair ready.

## 2. Create the launch template

1. In the EC2 console, open **Launch Templates → Create launch template**. Name it `asg-lab-lt`.
2. Choose **Amazon Linux 2023 (64-bit x86)** and **t3.micro**. Select your key pair and security group. Leave the subnet unset so the ASG can use both subnets.
3. In **Advanced details**, enable **Detailed CloudWatch monitoring** for one-minute CPU metrics.
4. Pick one example below, then choose **Create launch template**.

   | Example | User data |
   | --- | --- |
   | Basic EC2 scaling | Leave it blank. Use SSH to generate CPU load. |
   | Apache web server | In **Advanced details → User data**, paste [user-data.sh](user-data.sh). Apache serves a page with the instance hostname. |

## 3. Create the Auto Scaling group

1. In EC2, open **Auto Scaling Groups → Create Auto Scaling group**.
2. Name the group `asg-lab`. Select `asg-lab-lt` and choose **version 1**.
3. Select your VPC and both subnets. Continue with EC2 health checks and skip load balancer setup.
4. Set **Desired capacity** to **2**, **Min desired capacity** to **1**, and **Max desired capacity** to **4**. Leave automatic scaling off for now. Set **Default instance warmup** to **120 seconds** as a starting point for this lab.
5. Review and create the group. Under **Instance management**, wait for two instances to show `InService`. For Apache, open `http://PUBLIC_IP` for each instance after startup. If the page fails, check `/var/log/cloud-init-output.log` on the instance.

## 4. Add a CPU target tracking policy

1. Select `asg-lab` and open **Automatic scaling → Dynamic scaling policies → Create dynamic scaling policy**.
2. Choose **Target tracking scaling**. Name the policy `cpu-50`, select **Average CPU utilization**, and set the target to **50**.
3. Leave **Disable scale in** unchecked and choose **Create**. The policy can increase and decrease desired capacity. AWS manages the CloudWatch alarms for this policy.

## 5. Test scale-out and scale-in

SSH to each currently running instance as `ec2-user`. Run the following on each instance to use all its vCPUs for up to ten minutes.

```bash
cpu_count=$(nproc)
for ((worker = 0; worker < cpu_count; worker++)); do
  timeout 10m yes > /dev/null &
done
wait
```

Check **Activity** for scaling events and **Instance management** for the instance count. Sustained high average CPU can trigger scale-out. After the load stops, watch for scale-in. Allow several minutes for metrics, alarms, and warmup. The group can stabilize below four instances because idle new instances lower the average CPU.

## Optional exercise — Separate scale-out and scale-in policies

Disable the target tracking policy while practicing step scaling on this group.

1. In **CloudWatch → Alarms → Create alarm**, select **EC2 → By Auto Scaling Group → CPUUtilization** for `asg-lab`. Create a high alarm for **CPU ≥ 65%** and a low alarm for **CPU < 25%**. Use **Average**, a **1-minute** period, **2 of 2** datapoints, and **Treat missing data as missing**. Leave actions empty during alarm creation.
2. In the ASG, open **Automatic scaling → Create dynamic scaling policy** and choose **Step scaling**. Attach the high alarm and set the action to **Add 1 capacity unit**. Create a second policy with the low alarm and **Remove 1 capacity unit**.
3. Repeat the load test and check the **Activity** tab. The low alarm can trigger while the group is idle.

## Points to remember

- The template defines **how** to launch. The group defines **where** to launch and **how many** instances to maintain.
- Desired capacity can change during the lab. The in-service count may temporarily differ while instances launch or terminate.
- Health checks replace unhealthy instances to restore the current desired capacity. Scaling policies change that desired capacity.
- Average CPU covers the whole group. Load on just one instance can be diluted by idle instances.
- A new template version takes effect for new launches once the ASG selects that version. Use **Instance refresh** to roll it out to existing instances.

## 6. Clean up

Delete the ASG and confirm its instances terminate. Delete the launch template and any step scaling alarms you created. Remove the security group if you created it just for this lab.

[AWS launch template guide](https://docs.aws.amazon.com/autoscaling/ec2/userguide/create-launch-template.html) · [AWS target tracking guide](https://docs.aws.amazon.com/autoscaling/ec2/userguide/policy_creating.html) · [AWS step scaling guide](https://docs.aws.amazon.com/autoscaling/ec2/userguide/as-scaling-simple-step.html)
