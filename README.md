# Chiller Monitor

![CI](https://github.com/mdzuhailizainudin-collab/chiller-monitor-aws/actions/workflows/ci.yml/badge.svg)

A small cloud project: a web dashboard showing **simulated** chiller data (supply/return temperature, pressure, vibration, status). All data is made up. The point is the cloud setup, built with Infrastructure as Code on AWS.

Demo video: [docs/dashboard.mov](docs/dashboard.mov)

## Architecture

```mermaid
flowchart LR
    User["Browser"] -->|"HTTP :8000"| Task
    ECR["ECR image repo"] -.->|"pull image"| Task
    subgraph AWS["AWS ap-southeast-1"]
        subgraph VPC["VPC 10.0.0.0/16"]
            subgraph Subnet["Public subnet"]
                Task["ECS Fargate task - FastAPI container"]
            end
        end
        Task -->|"logs"| CWL["CloudWatch Logs"]
        CWL --> MF["Metric filter: CHILLER_FAULT"]
        MF --> Alarm["CloudWatch alarm"]
        Alarm --> SNS["SNS topic"]
        SNS --> Email["Email alert"]
    end
```

## What it does

- FastAPI app with a dashboard page, a `/health` check, and a `/fault` endpoint that simulates a chiller fault and writes an error to the logs.
- Packaged as a Docker image and stored in **ECR**.
- Runs on **ECS Fargate** (no servers to manage) in a public subnet.
- Container logs go to **CloudWatch Logs**.
- A **metric filter** counts `CHILLER_FAULT` log lines. A **CloudWatch alarm** watches the count and emails me through **SNS**.
- **GitHub Actions CI** builds the Docker image, smoke-tests `/health`, and runs `terraform fmt` and `terraform validate` on every push.

## Infrastructure (Terraform)

| File | What it builds |
|---|---|
| `main.tf` | VPC, public subnet, internet gateway, route table, security group |
| `ecr.tf` | ECR repository |
| `ecs.tf` | Log group, IAM role, ECS cluster, task definition, service |
| `alarm.tf` | SNS topic and email subscription, metric filter, alarm |

No NAT gateway, to keep cost near zero. The whole stack was built and destroyed with Terraform.

## Proof it works

The `/fault` endpoint returns a simulated fault:

![Fault page](docs/fault-page.png)

The error lines reached CloudWatch Logs:

```
ERROR:chiller:CHILLER_FAULT code=E102 high vibration 9.8 mm/s on compressor 1 (simulated)
```

The alarm fired:

![Alarm](docs/alarm.png)

And the alert email arrived:

![Email](docs/alert-email.png)

## Run it

```bash
# locally
docker build -t chiller-monitor .
docker run --rm -p 8000:8000 chiller-monitor

# on AWS
cd terraform
terraform init
terraform apply -var="alert_email=you@example.com"
# push the image to ECR, then ECS runs it
terraform destroy   # clean up when done
```

## What I'd improve in v2

- **Private subnets and a load balancer.** The app sits in private subnets. Only an Application Load Balancer is public, with HTTPS.
- **Multi-AZ.** Run in at least two availability zones so one failure doesn't take it down.
- **Continuous deployment.** CI already builds the image and validates the Terraform on every push. Next step: push to ECR and deploy to ECS automatically.
- **Remote Terraform state** (S3 with locking) instead of a local state file.
- **Predictive maintenance.** Replace simulated data with real sensor data and train a model to flag a fault before it happens.
- **Tighter security.** Restrict inbound traffic, use least-privilege IAM, and manage secrets properly.
