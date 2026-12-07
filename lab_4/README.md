# Lab 4. Terraform and AWS (optional)

Terraform code that creates a network and an nginx web server in AWS, changes them through the code and removes them completely.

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
| [evidence/](evidence) | Terminal outputs of the run: version, authentication, plan, checks, experiments, destroy |

## Progress

### Task 1. Terraform and the project

Terraform is installed from the official HashiCorp apt repository, so it is updated together with the system.

```bash
terraform version             # Terraform v1.15.9 on linux_amd64
ssh-keygen -t ed25519 -f ~/.ssh/tf-lab -C "tf-lab"
cp terraform.tfvars.example terraform.tfvars   # set student_id, aws_region and my_ip_cidr (curl https://checkip.amazonaws.com)
```

The SSH key is used to log in to the server: only the public part `~/.ssh/tf-lab.pub` is uploaded to AWS.

### Task 2. Authentication

A separate AWS account on the Free plan is used, with MFA on the root user and a $5 budget with an email alert. The region is `eu-north-1`, set with `aws_region` in `terraform.tfvars`.

The IAM user `tf-student` has the policies `AmazonEC2FullAccess` and `AmazonSSMReadOnlyAccess`. Terraform authenticates with an access key of this user, stored only in `~/.aws/credentials` under a separate profile and deleted in IAM after the lab. No keys are written to `.tf` files.

```bash
aws --version                        # aws-cli/2.40.3
aws configure --profile tf-student   # region eu-north-1
export AWS_PROFILE=tf-student
aws sts get-caller-identity          # the Arn ends with user/tf-student
```

### Task 3. Infrastructure code

Terraform reads all `.tf` files in the folder as one configuration, so the code is split into files by purpose. Resource names get the prefix `tf-lab-<student_id>`, and every resource gets the default tags from `providers.tf`.

| Resource | What it does |
|---|---|
| `data.aws_availability_zones.available` | Finds the availability zones of the region; the subnet is placed in the first one |
| `aws_vpc.main` | Isolated virtual network `10.0.0.0/16` with DNS names enabled |
| `aws_subnet.public` | Subnet `10.0.1.0/24` for the server |
| `aws_internet_gateway.main` | Connects the VPC to the Internet |
| `aws_route_table.public` | Route `0.0.0.0/0` to the Internet Gateway: everything outside the VPC goes to the Internet |
| `aws_route_table_association.public` | Attaches the route table to the subnet, which makes the subnet public |
| `aws_security_group.web` | Stateful firewall of the server: answers to allowed connections pass automatically, any other inbound traffic is dropped |
| `aws_vpc_security_group_ingress_rule.http` | Inbound TCP 80 from anywhere |
| `aws_vpc_security_group_ingress_rule.ssh` | Inbound TCP 22 only from `my_ip_cidr` |
| `aws_vpc_security_group_egress_rule.all` | All outbound traffic, needed to install packages |
| `data.aws_ssm_parameter.al2023` | Latest Amazon Linux 2023 image id from the public SSM parameter, so no AMI id is hard-coded |
| `aws_key_pair.lab` | Uploads the public SSH key |
| `aws_instance.web` | `t3.micro` server with a public IP, `cpu_credits = "standard"` (no extra charges), IMDSv2 only (`http_tokens = "required"`) and an encrypted 8 GB gp3 disk |

`user_data.sh.tftpl` runs once on the first boot: it installs nginx, reads the instance id and availability zone from the metadata service with an IMDSv2 token and writes them to the start page. `${student_id}` is filled in by Terraform, the other variables by bash. `depends_on` starts the server only after the route and the outbound rule exist, otherwise `dnf` could not reach the Internet.

### Task 4. init, plan, apply

```bash
terraform init              # downloads the AWS provider and pins it in .terraform.lock.hcl
terraform fmt
terraform validate          # Success! The configuration is valid.
terraform plan -out=tfplan  # Plan: 11 to add, 0 to change, 0 to destroy.
```

Before `apply` the plan was checked for `instance_type = "t3.micro"`, `cpu_credits = "standard"` and SSH open only for one address. Plan symbols: `+` create, `~` change in place, `-` destroy, `-/+` destroy and create again, `(known after apply)` the value appears only after creation.

```bash
terraform apply tfplan      # Apply complete! Resources: 11 added, 0 changed, 0 destroyed.
terraform state list        # 11 resources and 2 data sources
terraform output            # instance_id, public_ip, web_url, ssh_command
terraform plan              # No changes.
```

`terraform.tfstate` links the code to the real resources and can contain sensitive data, so it is kept out of Git.

### Task 5. Checks and experiments

About two minutes after `apply`, nginx answers on the public address:

```bash
curl -i "$(terraform output -raw web_url)"   # HTTP/1.1 200 OK, Server: nginx/1.30.8
```

The page shows the student id, the instance id and the availability zone `eu-north-1a`. Checks on the server over SSH:

```bash
ssh -i ~/.ssh/tf-lab ec2-user@"$(terraform output -raw public_ip)"
cloud-init status --wait     # status: done
nginx -v                     # nginx version: nginx/1.30.8
sudo ss -tlnp | grep ':80'   # nginx listens on 0.0.0.0:80 and [::]:80
```

After every change `terraform plan` was run and read before `terraform apply`:

| Change | Plan result | What happened |
|---|---|---|
| Add the tag `Course = "devops"` to `default_tags` | `Plan: 0 to add, 10 to change, 0 to destroy`, `~ update in-place` | Only the tags of the 10 taggable resources changed; nothing was recreated |
| Change the `<h1>` heading in `user_data.sh.tftpl` | `aws_instance.web must be replaced`, `user_data # forces replacement`, `Plan: 1 to add, 0 to change, 1 to destroy` | `user_data` runs only on the first boot, so Terraform recreated the server (`user_data_replace_on_change = true`). The public IP changed and the page showed the new heading |
| Comment out the HTTP rule in `security.tf` | `aws_vpc_security_group_ingress_rule.http will be destroyed`, `Plan: 0 to add, 0 to change, 1 to destroy` | `curl` failed with `Connection timed out`: the security group drops all inbound traffic that is not allowed |
| Restore the HTTP rule | `Plan: 1 to add, 0 to change, 0 to destroy` | `curl` returned `HTTP/1.1 200 OK` again |
| Change the `Name` tag to `manual-change` in the AWS console | `"Name" = "manual-change" -> "tf-lab-nizhyvenko-web"`, `Plan: 0 to add, 1 to change, 0 to destroy` | `plan` found the drift between the code and AWS, and `apply` restored the value from the code |

After the experiments the code was returned to its original state.

### Task 6. Destroy

```bash
terraform plan -destroy     # Plan: 0 to add, 0 to change, 11 to destroy.
terraform destroy           # Destroy complete! Resources: 11 destroyed.
terraform state list        # empty
aws ec2 describe-instances --region eu-north-1 --filters Name=tag:Project,Values=tf-lab \
  Name=instance-state-name,Values=pending,running,stopping,stopped \
  --query 'Reservations[].Instances[].InstanceId' --output text
aws ec2 describe-volumes --region eu-north-1 --filters Name=tag:Project,Values=tf-lab \
  --query 'Volumes[].VolumeId' --output text
aws ec2 describe-vpcs --region eu-north-1 --filters Name=tag:Project,Values=tf-lab \
  --query 'Vpcs[].VpcId' --output text
```

All three `describe` commands print nothing: no resources are left. After that the access key of `tf-student` is deleted in IAM, and Billing and Cost Management shows that the lab was covered by the Free plan credits.

## Run outputs

The outputs of the real run are saved in [evidence/](evidence). IP addresses, the account id and resource ids are left out with `grep` filters or replaced with placeholders.

| File | Contents |
|---|---|
| [terraform-version.txt](evidence/terraform-version.txt) | `terraform version` |
| [0-authentication.txt](evidence/0-authentication.txt) | `aws sts get-caller-identity` for `tf-student` |
| [1-plan-apply.txt](evidence/1-plan-apply.txt) | The 11 resources of the first plan |
| [2-web-server-checks.txt](evidence/2-web-server-checks.txt) | `curl -I`, `cloud-init`, `nginx -v` and `ss` on the server |
| [3-experiments.txt](evidence/3-experiments.txt) | Plans and checks of the four experiments |
| [4-destroy.txt](evidence/4-destroy.txt) | `terraform destroy`, empty state and empty `describe` results |

## Differences from the task

- Region `eu-north-1` instead of `eu-central-1`: the Free plan account is set up there, so `aws_region` is set in `terraform.tfvars`.
- Authentication uses the alternative from section 3.4 of the task, an access key of `tf-student`, instead of `aws login`. The user has no console access, so it has no `SignInLocalDevelopmentAccess` policy and no MFA device; MFA is enabled on the root user. The profile is called `tf-student` instead of `tf-lab-keys`. The key was deleted after the lab.
- The project lives in the `lab_4/` folder of this repository instead of `~/terraform-aws-lab` with its own `git init`.
- In the third experiment the HTTP rule was commented out in `security.tf` and then uncommented, instead of being deleted and written again.
- Screenshots are replaced with text outputs in [evidence/](evidence); `aws logout` is not needed, because no `aws login` session was used.

## Conclusions

All tasks of the lab are done: the network, the firewall rules and the web server were created in AWS from code, checked, changed through the code and removed completely.

One `terraform apply` created 11 resources, and nginx answered with `HTTP/1.1 200 OK` about two minutes later. The experiments showed the three kinds of changes Terraform plans: a new tag changed 10 resources in place, a new `user_data` replaced the server (1 to add, 1 to destroy) and gave it a new IP address, and a rule removed from the code was removed from AWS, which made the site unreachable until the rule was restored. A tag changed by hand in the console was found by `plan` as drift and restored from the code. `terraform destroy` removed all 11 resources, and the `describe` commands confirmed that nothing was left.

Compared with creating the same resources by hand in the AWS console, Terraform repeats the result exactly, shows every change before it is made, keeps the infrastructure under version control and removes it in one command. Variable validation and fixed settings (`t3.micro`, standard CPU credits, SSH only from one address, IMDSv2, an encrypted disk) keep the lab within the Free plan credits and reasonably secure.
