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
flowchart LR
    U[Users / Traffic] --> ASG[EC2 Auto Scaling Group]
    LT[Launch Template<br>AMI + Instance Type + SG + User Data] --> ASG

    ASG --> EC2A[EC2 Instance<br>AZ-A]
    ASG --> EC2B[EC2 Instance<br>AZ-B]

    CW[CloudWatch Metric<br>Example: Avg CPU] --> POL[Target Tracking Policy]
    POL --> ASG

    ASG --> CAP[Capacity<br>Min 1 | Desired 2 | Max 4]
```

The **GitHub project ZIP** includes both **AWS Console practice and AWS CLI commands**, Launch Template creation, ASG creation with `Min=1 / Desired=2 / Max=4`, CPU target-tracking policy, scaling test, verification, and cleanup commands.
