# Lab 2. Configuring a local Linux system with Ansible

An Ansible playbook that brings a fresh Debian-based system to a configured developer workstation with one command.

## Goal

Learn to describe the state of a Linux workstation as code with Ansible, so that after a reinstall one command, `ansible-playbook local.yml -K`, brings the system back to the required state. Ansible manages the same machine it runs on (`ansible_connection=local`), without SSH.

The playbook is written for Debian-based systems (Ubuntu, Debian, Kali Linux) and was tested on Kali Linux.

## Tasks

1. Host name, time zone and locale.
2. System upgrade, installing and removing packages, automatic security updates.
3. SSH key and `~/.ssh/config`.
4. Local nginx web server for development on `127.0.0.1:8080`.

## Project structure

| File | Purpose |
|---|---|
| [ansible.cfg](ansible.cfg) | Project settings: local inventory, `sudo` for privilege escalation |
| [inventory.ini](inventory.ini) | Group `local` with `localhost ansible_connection=local` |
| [requirements.yml](requirements.yml) | Collections `community.general`, `community.crypto`, `ansible.posix` |
| [group_vars/local.yml](group_vars/local.yml) | All variables: name, host name, time zone, locale, packages, aliases, git user, nginx port and root |
| `host_vars/localhost.yml` | Optional private overrides, for example a real git email; ignored by Git through [.gitignore](.gitignore) |
| [local.yml](local.yml) | The playbook |
| [templates/](templates) | `bash_aliases.j2`, `ssh_config.j2`, `nginx_dev.conf.j2`, `index.html.j2` |
| [evidence/](evidence) | Outputs for the report: `ansible --version`, `ansible-inventory --graph`, `PLAY RECAP` of both runs, the system state before and after, the start page |

The student's name, group and host name are set in `group_vars/local.yml`. Values that should not be published can be put in `host_vars/localhost.yml`: Ansible applies it on top of `group_vars`, and Git ignores it.

## Progress

### Preparation

```bash
sudo apt update && sudo apt install -y ansible git
ansible-galaxy collection install -r requirements.yml
ansible --version
ansible-inventory --graph
ansible local -m ansible.builtin.ping
```

The state of the system before the playbook is saved for comparison:

```bash
{ hostnamectl; timedatectl; locale -a; grep 127.0.1.1 /etc/hosts; } > ~/before.txt
```

The play runs as the normal user; `become: true` is set only on tasks that change the system, so files in the home directory belong to the user and not to root. The sudo password is asked once with `-K`.

### Task 1. Host name, time zone, locale

- `ansible.builtin.hostname` sets `workstation_hostname`, and `lineinfile` maps it to `127.0.1.1` in `/etc/hosts`, otherwise `sudo` complains about an unknown host.
- `community.general.timezone` sets `Europe/Kyiv`.
- `community.general.locale_gen` generates `uk_UA.UTF-8`.

Check: `hostnamectl`, `timedatectl`, `locale -a`.

### Task 2. Packages

- `apt: upgrade=safe` upgrades the system.
- One `apt` task installs `base_packages` and another removes `removed_packages` (`telnet`, `ftp`), each without a loop.
- Automatic updates are turned on: `/etc/apt/apt.conf.d/20auto-upgrades` enables the daily package list update and `unattended-upgrade`, the `apt-daily.timer` and `apt-daily-upgrade.timer` timers that run them are enabled, and the `unattended-upgrades` service is enabled and started. `service_facts` checks first that the distribution ships this unit, so the playbook does not fail where it is missing.

Check: `apt list --installed | grep htop`, `systemctl list-timers 'apt-daily*'`.

The shell aliases from `shell_aliases` are deployed to `~/.bash_aliases` (on Kali, where zsh is the default shell, they are also loaded from `~/.zshrc`), the directories from `dev_dirs` are created, and the git user name and email are set.

### Task 3. SSH key

- `~/.ssh` is created with mode `0700`.
- `community.crypto.openssh_keypair` generates `~/.ssh/id_ed25519`; a second run keeps the existing key.
- `~/.ssh/config` for `github.com` is deployed from a template with mode `0600`.
- The public key is printed with `debug` through `register`.

Check: `ls -l ~/.ssh`.

### Task 4. Local nginx

- nginx is installed and the default site link `/etc/nginx/sites-enabled/default` is removed.
- `nginx_dev_root` (`/var/www/dev`) is owned by the user, so the page can be edited without sudo.
- The site `/etc/nginx/sites-available/dev` listens only on `127.0.0.1:8080` and is enabled with a symbolic link (`state: link`).
- Configuration changes notify the `Reload nginx` handler.
- The page is deployed from `index.html.j2` and checked with the `uri` module (status 200).

Check: `curl http://127.0.0.1:8080`.

### Running the playbook

```bash
ansible-playbook local.yml --syntax-check
ansible-playbook local.yml --check --diff -K   # dry run
ansible-playbook local.yml -K                  # first run
ansible-playbook local.yml -K                  # second run
```

Results of the test run on Kali Linux:

```text
first run:  localhost : ok=33  changed=6   unreachable=0  failed=0
second run: localhost : ok=33  changed=0   unreachable=0  failed=0
```

The second run reports `changed=0`: the playbook is idempotent. The full outputs are in [evidence/](evidence): [ansible-version.txt](evidence/ansible-version.txt), [inventory-graph.txt](evidence/inventory-graph.txt) and [play-recap.txt](evidence/play-recap.txt). The state of the system is saved again after the run and compared with the state before it:

```bash
{ hostnamectl; timedatectl; locale -a; grep 127.0.1.1 /etc/hosts; } > ~/after.txt
diff ~/before.txt ~/after.txt
```

| | Before ([before.txt](evidence/before.txt)) | After ([after.txt](evidence/after.txt)) |
|---|---|---|
| Host name | `kali` | `ws-nizhyvenko` (`workstation_hostname`) |
| Time zone | `UTC (UTC, +0000)` | `Europe/Kyiv (EET, +0200)` |
| Locales | `C`, `C.utf8`, `en_US.utf8`, `POSIX` | the same plus `uk_UA.utf8` |
| `/etc/hosts` | `127.0.1.1 kali` | `127.0.1.1 ws-nizhyvenko` |

http://127.0.0.1:8080 shows the page with the host name, the OS, the user and the student's name ([page.txt](evidence/page.txt)).

## Differences from the task

- The task targets Ubuntu; the playbook supports any Debian-based system and was run on Kali Linux.
- The project lives in the `lab_2/` folder of this repository instead of a separate `ansible-local` repository.
- The history has one commit per subtask (5.1, 5.2, 5.3, 5.4), but no separate `first local playbook` commit from the warm-up steps.
- The task mentions subtasks 5.1–5.8 and the files `templates/backup-home.sh.j2`, `files/` and `roles/`, but only 5.1–5.4 are described in it, so only they are implemented.
- 5.2 asks to enable and start the `unattended-upgrades` service. On a fresh Kali system the unit was not found right after installing the package, so the playbook also writes `/etc/apt/apt.conf.d/20auto-upgrades` and enables `apt-daily.timer` and `apt-daily-upgrade.timer`, and starts the service only when `service_facts` finds it. On the final run the service was found and started.
- Services are managed with `ansible.builtin.systemd_service` instead of `ansible.builtin.service`, including the `Reload nginx` handler.
- `base_packages` also contains `openssh-client`, `locales` and `tzdata`.
- `before.txt` and `after.txt` contain `locale -a` and the `127.0.1.1` line from `/etc/hosts` instead of `sudo ufw status`: Kali has no `ufw`, and the playbook does not manage the firewall.
- The start page is saved as text ([page.txt](evidence/page.txt)) instead of a screenshot.

## Conclusions

The playbook turns a fresh Debian-based system into a configured developer workstation with one command. All four tasks are done with Ansible modules instead of shell commands, which makes every task idempotent: the repeated run changes nothing. Keeping the variables in `group_vars` separates the data from the logic, and handlers reload nginx only when its configuration actually changes. `ansible-lint` reports no issues with the `production` profile.
