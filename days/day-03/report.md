# Day 3 Field Report: ClaimDesk's Server, Built from Code

## 1. Summary for Ramesh

Ramesh, I used Terraform (Infrastructure as Code) to create and manage the AWS infrastructure required for ClaimDesk. I created an EC2 server, a security group and an S3 bucket for claim documents. I successfully detected and corrected an unauthorized security group change using Terraform. I then destroyed the original infrastructure and rebuilt it using a fresh repository clone. The security group restricts HTTP access on port 80 to the configured laptop public IP address. I also demonstrated that changing the application environment causes Terraform to plan an EC2 replacement. The infrastructure rebuild was successful, but the ClaimDesk application health endpoint still needs verification.

## 2. What I did

### Job A: A home for claim documents

- **My Plan line:**

  `Plan: 1 to add, 0 to change, 0 to destroy.`

- **Why it matters to Meridian:**

  I created an Amazon S3 bucket to provide separate object storage for claim documents. This keeps document storage independent of the application server and provides a foundation for storing claim-related files. For a real insurance environment, appropriate access controls, encryption, backup and data-retention policies would also be required.

### Job B: Somebody left the door open

- **What `terraform plan` showed me:**

  Terraform detected an additional inbound TCP port 80 rule that had been manually added to the security group outside Terraform.

  The plan showed:

  `Plan: 0 to add, 1 to change, 0 to destroy.`

  I applied the Terraform plan, and Terraform removed the manually added ingress rule. I then ran another plan and confirmed:

  `No changes. Your infrastructure matches the configuration.`

- **What I would ask before closing the door at a real client:**

  I would first ask which employees, applications and monitoring systems require access to ClaimDesk. I would confirm whether access should be provided through an office network, VPN or approved public IP addresses. I would verify these requirements before changing firewall rules to avoid blocking legitimate users.

### Job C: The handover test

- **How long the rebuild took:**

  I did not record the exact elapsed time of the rebuild, so I cannot provide a verified duration.

- **What came back, and what did not:**

  I destroyed the original Terraform-managed infrastructure and created a fresh repository clone. I copied the S3 bucket configuration into the fresh Terraform directory without copying the previous Terraform state.

  Terraform successfully recreated the following resources:

  - EC2 instance: `i-06692cb4a50e6c11d`
  - Security group: `sg-0ed77321b6b688774`
  - S3 bucket: `claimdesk-documents-07c85c5fc3891ca4e359c186ea`

  Terraform outputs also confirmed the new server's public IP address and application URL.

  The EC2 instance reached the running state, and both EC2 system and instance status checks passed. However, I could not verify that the ClaimDesk application was responding successfully through its `/health` endpoint. Application startup logs and container health still require verification.

### Job D: Proving replacement behaviour

I temporarily changed the application environment variable from `dev` to `demo` in `terraform.tfvars`.

After running `terraform plan`, Terraform identified that the EC2 instance needed replacement.

The plan showed:

`Plan: 1 to add, 0 to change, 1 to destroy.`

The reason was the configuration:

`user_data_replace_on_change = true`

This setting tells Terraform to replace the EC2 instance when its startup configuration changes.

I did not apply this destructive plan. Instead, I restored the original configuration by removing the temporary change from `terraform.tfvars`.

I ran `terraform plan` again and received:

`No changes. Your infrastructure matches the configuration.`

This confirmed that the configuration and Terraform-managed infrastructure were synchronized.

## 3. One risk I see

One important risk is that an EC2 instance can be running even when the application inside it has failed to start. For example, Docker installation, repository cloning, image building or container startup could fail during the startup script execution.

This could make ClaimDesk unavailable to Meridian Mutual's claims handlers even though AWS reports that the EC2 instance is healthy.

I would first inspect the cloud-init startup log at `/var/log/cloud-init-output.log`. I would then check Docker container status, application logs, database connectivity and the `/health` endpoint. I would also recommend adding automated application-level health monitoring and alerts.

## 4. How I used AI

- **The most useful question I asked, and what I learned:**

  I asked how Terraform detects infrastructure drift and corrects changes made outside Terraform. I learned that Terraform compares the declared configuration with the actual infrastructure and identifies differences during `terraform plan`.

- **One thing the AI told me that I checked in my own terminal, and what I found:**

  I checked whether changing the `app_env` variable would replace the EC2 instance. My Terraform plan confirmed that the change to `user_data` caused an EC2 replacement, showing one resource to add and one resource to destroy. I restored the original configuration and verified that the final plan reported no changes.

## 5. One problem I hit

After rebuilding the infrastructure, I experienced difficulty accessing the ClaimDesk `/health` endpoint.

When I tested the endpoint from my Windows laptop, I received an HTTP 403 response generated by the FortiGuard web filter. When I tested the same endpoint from my AWS training VM, the connection timed out.

I checked the EC2 instance status and confirmed that the instance was running and that both AWS status checks had passed. I also verified that the security group allowed inbound TCP port 80 from my configured laptop public IP address.

The FortiGuard response indicated that the Windows network was filtering access to the public IP address. The timeout from the training VM was consistent with its source IP not being allowed by the security group.

I have not yet confirmed whether the ClaimDesk startup script completed successfully or whether both application and database containers are healthy. The next step is to inspect the EC2 startup logs, verify Docker containers and test the application from an allowed network.

## Conclusion

This exercise helped me understand how Terraform can create, manage, rebuild and validate AWS infrastructure. I learned how to create an S3 bucket, detect infrastructure drift, reconcile manual changes, rebuild infrastructure from a fresh configuration and identify when a change requires resource replacement.

I also learned that a running EC2 instance does not automatically mean the application is healthy. Infrastructure verification and application-level verification are both necessary before handing a system over to a client.