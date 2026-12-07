# DevOps Labs

[![Lab 3 CI](https://github.com/bury7/DevOps_Labs/actions/workflows/sample-ci.yml/badge.svg)](https://github.com/bury7/DevOps_Labs/actions/workflows/sample-ci.yml) [![Docker Hub](https://img.shields.io/badge/Docker%20Hub-bury7%2Fdevops--lab--3-2496ED?logo=docker&logoColor=white)](https://hub.docker.com/repository/docker/bury7/devops-lab-3)

**Student:** Artem Nizhyvenko, group IST-23-1

Laboratory works for the DevOps course: automation with bash, configuration management with Ansible, continuous integration with GitHub Actions and infrastructure as code with Terraform in AWS.

| Lab | Topic | Tools | Result |
|---|---|---|---|
| [Lab 1](lab_1) | Automation with bash | bash, `df`, `find`, `date`, `ip`, `awk` | Four scripts: disk space check, file counter, dated directory, system diagnostics |
| [Lab 2](lab_2) | Configuring a local Linux system | Ansible, nginx, systemd | A playbook that turns a fresh Debian-based system into a developer workstation, idempotent on a second run |
| [Lab 3](lab_3) | Continuous Integration | GitHub Actions, Docker, Docker Hub, pytest | A Flask service that is tested on every push and published to Docker Hub as an image |
| [Lab 4](lab_4) | Terraform and AWS (optional) | Terraform, AWS EC2 and VPC | A VPC with a public subnet and an EC2 web server with nginx, created, changed and destroyed from code |

Each lab folder has its own README with the goal, the tasks, the project structure, the progress of the work and the conclusions.

## Repository layout

```text
.
├── .github/workflows/sample-ci.yml   # CI pipeline of Lab 3
├── lab_1/                            # bash scripts
├── lab_2/                            # Ansible project
├── lab_3/                            # Flask service, Dockerfile, tests
└── lab_4/                            # Terraform configuration
```

## Quick start

```bash
# Lab 1
chmod +x lab_1/*.sh && lab_1/check_disk_space.sh

# Lab 2 (on a Debian-based virtual machine)
cd lab_2 && ansible-galaxy collection install -r requirements.yml && ansible-playbook local.yml -K

# Lab 3
cd lab_3 && pip install -r requirements-dev.txt && pytest && docker build -t devops-lab-3 .

# Lab 4 (needs an AWS account and credentials)
cd lab_4 && cp terraform.tfvars.example terraform.tfvars && terraform init && terraform plan
```

No passwords, access keys, Terraform state or personal values are stored in the repository: they are kept in files ignored by Git (`terraform.tfvars`, `host_vars/`) or in GitHub secrets.
