# Day 3 – Terraform: Infrastructure as Code

**Date:** 16 December 2026  
**Training:** KSquare / Scaler FDE  
**Cloud Provider:** AWS  
**Region:** `us-east-1`  
**Project:** ClaimDesk

## 1. Today's Learning Objectives

Today's session focused on understanding how Terraform helps us create, manage, detect changes, and rebuild cloud infrastructure.

Key objectives:

- Create an S3 bucket using Terraform.
- Understand infrastructure drift.
- Detect manually changed AWS resources.
- Reconcile infrastructure using Terraform.
- Destroy and rebuild infrastructure from a fresh Git clone.
- Understand Terraform resource replacement.
- Learn the importance of Terraform state management.

## 2. Terraform Basics

Terraform is an Infrastructure as Code (IaC) tool developed by HashiCorp.

It allows us to define infrastructure using configuration files instead of manually creating resources through the AWS Console.

### Important Terraform commands

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
terraform output
terraform destroy
```

| Command | Purpose |
|---|---|
| `terraform init` | Initializes Terraform |
| `terraform fmt` | Formats configuration files |
| `terraform validate` | Validates configuration |
| `terraform plan` | Previews infrastructure changes |
| `terraform apply` | Applies infrastructure changes |
| `terraform output` | Displays output values |
| `terraform destroy` | Destroys managed infrastructure |

## 3. Job A – Create an S3 Bucket

Created a new file named `storage.tf`.

```hcl
resource "aws_s3_bucket" "documents" {
  bucket_prefix = "claimdesk-documents-"

  tags = {
    purpose = "claim documents"
  }
}

output "documents_bucket" {
  description = "Name of the bucket for claim documents"
  value       = aws_s3_bucket.documents.bucket
}
```

Executed Terraform validation and planning.

### Terraform plan result

```text
Plan: 1 to add, 0 to change, 0 to destroy.
```

**What I learned:**

- S3 is AWS object storage.
- Terraform can create S3 buckets through configuration.
- Outputs help us retrieve important resource information.
- `bucket_prefix` allows AWS to generate a unique bucket name.

## 4. Job B – Infrastructure Drift Detection

### What is infrastructure drift?

Infrastructure drift happens when someone manually changes an AWS resource outside Terraform.

Terraform can identify these differences by comparing the actual infrastructure with the declared configuration.

### Manual security-group modification

An inbound HTTP rule was manually added to the security group.

```bash
aws ec2 authorize-security-group-ingress \
  --group-id "$(terraform output -raw door_id)" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0 \
  --region us-east-1
```

Then executed:

```bash
terraform plan
```

### Observed result

```text
Plan: 0 to add, 1 to change, 0 to destroy.
```

Terraform detected the manually added rule.

After reviewing the plan, executed:

```bash
terraform apply
```

Terraform removed the extra rule and restored the security group to match the configuration.

Finally, executed:

```bash
terraform plan
```

Result:

```text
No changes. Your infrastructure matches the configuration.
```

**What I learned:**

- Terraform detects infrastructure drift.
- Manual AWS changes can create configuration differences.
- Terraform helps maintain the desired infrastructure state.
- Always review a plan before applying it.

## 5. Job C – Destroy and Rebuild Infrastructure

The objective was to prove that infrastructure could be recreated using Terraform configuration.

### Step 1: Destroy original infrastructure

Navigated to:

```bash
cd /home/ubuntu/day3/server
```

Executed:

```bash
terraform destroy
```

Reviewed the resources and confirmed the operation.

Result:

```text
Destroy complete! Resources: 3 destroyed.
```

The Terraform-managed EC2 instance, security group, and S3 bucket were destroyed.

### Step 2: Create a fresh Git clone

```bash
cd /home/ubuntu

git clone --branch day-03-start \
  https://github.com/ayushrajsd/k-square-learner-repo.git \
  ~/handover
```

### Step 3: Copy the S3 configuration

```bash
cp ~/day3/server/storage.tf ~/handover/server/
```

Only the required configuration file was copied, not the previous Terraform state.

### Step 4: Initialize and rebuild

```bash
cd ~/handover/server

terraform init
terraform validate
terraform plan
terraform apply
```

Terraform successfully recreated the infrastructure.

### Recreated AWS resources

| Resource | Value |
|---|---|
| EC2 Instance ID | `i-06692cb4a50e6c11d` |
| Public IP | `67.202.46.172` |
| Private IP | `172.31.19.164` |
| Security Group | `sg-0ed77321b6b688774` |
| S3 Bucket | `claimdesk-documents-07c85c5fc3891ca4e359c186ea` |

The security group was configured to allow HTTP access from the specified laptop IP.

**What I learned:**

- Infrastructure can be recreated from Terraform configuration.
- Terraform state belongs to its respective working directory.
- A fresh clone can initialize and create new infrastructure.
- EC2, security groups, and S3 can be managed through Terraform.

## 6. Job D – Terraform Resource Replacement

The objective was to understand how changing EC2 user data affects infrastructure.

Temporarily added the following value to `terraform.tfvars`:

```hcl
app_env = "demo"
```

Then executed:

```bash
terraform plan
```

### Observed plan

```text
Plan: 1 to add, 0 to change, 1 to destroy.
```

Terraform planned to replace the EC2 instance because the user-data configuration changed.

The EC2 configuration contains:

```hcl
user_data_replace_on_change = true
```

This setting tells Terraform to replace the instance when its user data changes.

**Important:** The replacement plan was reviewed but not applied.

### Reverted the temporary change

```bash
sed -i '$d' terraform.tfvars
```

Verified:

```bash
cat terraform.tfvars
terraform plan
```

Final result:

```text
No changes. Your infrastructure matches the configuration.
```

**What I learned:**

- Some infrastructure changes require resource replacement.
- Terraform displays replacement operations in its plan.
- `terraform plan` helps identify potentially destructive changes before applying them.
- Reviewing plans is an important infrastructure safety practice.

## 7. Important Concepts Learned Today

### Infrastructure as Code

Managing cloud infrastructure through code instead of manual console operations.

### Infrastructure Drift

Differences between the actual cloud infrastructure and Terraform configuration.

### Terraform State

Terraform's record of resources it manages.

### Idempotency

Repeated Terraform plans should show no changes when the infrastructure already matches the configuration.

### Resource Replacement

Terraform may destroy and recreate a resource when a particular configuration change cannot be applied in place.

### EC2 User Data

A startup script that can install dependencies and configure an application when an EC2 instance launches.

## 8. Commands Practiced

```bash
terraform init
terraform fmt
terraform validate
terraform plan
terraform apply
terraform output
terraform destroy

aws ec2 authorize-security-group-ingress \
  --group-id "$(terraform output -raw door_id)" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0 \
  --region us-east-1

git clone --branch day-03-start \
  https://github.com/ayushrajsd/k-square-learner-repo.git \
  ~/handover

cp ~/day3/server/storage.tf ~/handover/server/

sed -i '$d' terraform.tfvars
```

## 9. Day 3 Learning Outcomes

By completing today's exercises, I gained practical experience with:

1. Creating AWS resources using Terraform.
2. Managing S3 buckets through Infrastructure as Code.
3. Detecting and correcting infrastructure drift.
4. Managing AWS security groups.
5. Destroying and rebuilding infrastructure.
6. Working with fresh Git clones and Terraform state.
7. Understanding EC2 user-data changes.
8. Identifying resource replacement through Terraform plans.
9. Reviewing infrastructure changes before applying them.

## 10. Final Summary

Today I successfully completed the Terraform exercises involving S3 bucket creation, infrastructure drift detection, security-group reconciliation, infrastructure destruction and rebuilding, and EC2 replacement planning.

I also learned how Terraform state works, why configuration consistency matters, and how to review infrastructure changes safely.

**Day 3 takeaway:** Terraform makes infrastructure repeatable, manageable, and easier to maintain. A good FDE should understand not only how to create infrastructure but also how to detect changes, rebuild resources, and verify the resulting application.