# Lab 4. Terraform and AWS (optional)

## Goal

Learn to describe cloud infrastructure as code with Terraform: create a network and a virtual machine in AWS, run the nginx web server on it, change the infrastructure through the code and remove it completely.

## Tasks

1. Install Terraform and set up the project.
2. Authenticate Terraform in AWS with a separate IAM user.
3. Write the infrastructure code: VPC, subnet, Internet Gateway, route table, security group, key pair and an EC2 instance with nginx.
4. Run `init`, `plan` and `apply`, and inspect the state.
5. Check the web server and experiment with changes.
6. Destroy everything and make sure nothing is left.

Free plan rules: only `t3.micro` with `standard` CPU credits, no NAT Gateway, Elastic IP, load balancers or databases, a $5 budget with an email alert, `terraform destroy` at the end, and no keys or state files in Git.

## Project structure

| File | Purpose |
|---|---|
| [versions.tf](versions.tf) | Terraform `>= 1.10`, AWS provider `~> 6.23` |
| [providers.tf](providers.tf) | Region and default tags `Project`, `Owner`, `ManagedBy` |
| [variables.tf](variables.tf) | Variables with validation: `student_id`, `my_ip_cidr` (`/32` only), `instance_type` (only `t3.micro`) |
| [terraform.tfvars.example](terraform.tfvars.example) | Example values; copied to `terraform.tfvars`, which is ignored by Git |
| [network.tf](network.tf) | VPC `10.0.0.0/16`, public subnet `10.0.1.0/24`, Internet Gateway, route table and its association |
| [security.tf](security.tf) | Security group: HTTP 80 from anywhere, SSH 22 only from `my_ip_cidr`, all outbound traffic |
| [compute.tf](compute.tf) | Key pair, EC2 `t3.micro` with the latest Amazon Linux 2023 from SSM, IMDSv2 only, encrypted gp3 8 GB |
| [user_data.sh.tftpl](user_data.sh.tftpl) | Installs nginx and writes a page with the student id, instance id and availability zone |
| [outputs.tf](outputs.tf) | `instance_id`, `public_ip`, `web_url`, `ssh_command` |
| [.gitignore](.gitignore) | `.terraform/`, state files, plans, `terraform.tfvars`, `crash.log` |
| [.terraform.lock.hcl](.terraform.lock.hcl) | Locked provider version |

## Progress

### Task 1. Terraform and the project

```bash
terraform version
ssh-keygen -t ed25519 -f ~/.ssh/tf-lab -C "tf-lab"
cp terraform.tfvars.example terraform.tfvars   # set student_id and my_ip_cidr (curl https://checkip.amazonaws.com)
```

### Task 2. Authentication

A separate AWS account on the Free plan is used, with MFA on the root user and a $5 budget. The IAM user `tf-student` has MFA and the policies `AmazonEC2FullAccess`, `AmazonSSMReadOnlyAccess` and `SignInLocalDevelopmentAccess`. Terraform gets temporary credentials from `aws login`, so no long-term access keys are created:

```bash
aws login --profile tf-lab
export AWS_PROFILE=tf-lab
aws sts get-caller-identity   # the Arn must end with user/tf-student
```

### Task 3. Infrastructure code

The code is split into files by purpose. The subnet gets a route to the Internet Gateway; the security group is stateful, so answers to allowed connections pass automatically. The instance uses `cpu_credits = "standard"` to avoid extra charges, `http_tokens = "required"` for IMDSv2, and `user_data` installs nginx on the first boot.

### Task 4. init, plan, apply

```bash
terraform init
terraform fmt
terraform validate          # Success! The configuration is valid.
terraform plan -out=tfplan  # Plan: 11 to add, 0 to change, 0 to destroy.
terraform apply tfplan      # Apply complete! Resources: 11 added.
terraform state list
terraform plan              # No changes.
```

### Task 5. Checks and experiments

```bash
curl -i "$(terraform output -raw web_url)"            # HTTP/1.1 200 OK
ssh -i ~/.ssh/tf-lab ec2-user@"$(terraform output -raw public_ip)"
systemctl status nginx --no-pager                     # on the server
```

| Change | Plan result |
|---|---|
| Add the tag `Course = "devops"` to `default_tags` | `~` resources are changed in place |
| Change the heading in `user_data.sh.tftpl` | `-/+` the server is recreated, the IP address changes |
| Remove the HTTP rule, apply, check with `curl`, restore | the site is unreachable until the rule is back |
| Change the `Name` tag in the AWS console | `plan` finds the drift and restores the value from the code |

### Task 6. Destroy

```bash
terraform destroy           # Destroy complete! Resources: 11 destroyed.
terraform state list        # empty
aws ec2 describe-instances --region eu-central-1 --filters Name=tag:Project,Values=tf-lab \
  Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].InstanceId' --output text
aws ec2 describe-volumes --region eu-central-1 --filters Name=tag:Project,Values=tf-lab \
  --query 'Volumes[].VolumeId' --output text
aws ec2 describe-vpcs --region eu-central-1 --filters Name=tag:Project,Values=tf-lab \
  --query 'Vpcs[].VpcId' --output text
aws logout --profile tf-lab
```

All three `describe` commands print nothing: no resources are left.

## Conclusions

Terraform describes the whole environment (network, firewall rules and server) in readable code that can be reviewed, versioned and recreated at any time. `plan` shows exactly what will change before anything happens, including in-place updates, replacements and drift made by hand. Variable validation and fixed settings (`t3.micro`, standard CPU credits, SSH only from one address) keep the lab within the Free plan and reasonably secure, and `destroy` removes every resource in one command.
