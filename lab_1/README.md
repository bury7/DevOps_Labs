# Lab 1. Automation with bash

Four bash scripts that automate routine Linux administration checks.

## Goal

Learn to automate routine Linux administration tasks with bash scripts: checking disk space, working with files and directories, and collecting system information.

## Tasks

1. Check the free space of the root partition `/` with `df` and print a warning when it drops below 10% (or another threshold).
2. Count the files with a given extension in a given directory and print `Directory [path] has [N] files with extension .[ext].`
3. Create a directory named after the current date (`YYYY-MM-DD`) in the current directory, or print `Directory exists: [dirname]` if it already exists.
4. Print the host name, IP addresses with interface names, kernel version, uptime and current user.

## Project structure

| File | Task | Commands used |
|---|---|---|
| [check_disk_space.sh](check_disk_space.sh) | 1. Disk space check | `df` |
| [count_files.sh](count_files.sh) | 2. Counting files | `find`, `wc` |
| [make_date_dir.sh](make_date_dir.sh) | 3. Dated directory | `date`, `mkdir` |
| [system_info.sh](system_info.sh) | 4. System diagnostics | `hostname`, `ip`, `grep`, `awk`, `uname`, `uptime`, `whoami` |
| [evidence/run-output.txt](evidence/run-output.txt) | Output of every script, including wrong arguments, with exit codes | — |

## Progress

Every task is a separate script. The scripts start with `set -euo pipefail`, so they stop on the first error, an unset variable or a failed command in a pipeline. They are made executable once and run from the repository root:

```bash
chmod +x lab_1/*.sh
```

All scripts pass `shellcheck` without warnings. The outputs below are taken from [evidence/run-output.txt](evidence/run-output.txt), recorded on a Kali Linux virtual machine.

### Task 1. Disk space check

[check_disk_space.sh](check_disk_space.sh) reads `df --output=size,avail,target`, computes the free space in percent and compares it with the threshold (10% by default). Other mount points can be passed after the threshold, and virtual filesystems with zero size are skipped. The exit code is `0` when there is enough space, `1` when some filesystem is below the threshold and `2` for invalid arguments, so the script can be used in cron or CI.

```bash
lab_1/check_disk_space.sh
lab_1/check_disk_space.sh 20 / /dev/shm
```

```text
WARNING: / has only 5% free space (threshold 10%)
```

The virtual machine really had only 5% free space on `/`, so the script printed the warning and exited with code `1`. With several mount points every one is checked:

```text
WARNING: / has only 5% free space (threshold 20%)
OK: /dev/shm has 99% free space (threshold 20%)
```

### Task 2. Counting files

[count_files.sh](count_files.sh) checks that it got exactly two arguments and that the first one is a directory, then counts regular files with `find` in the directory and its subdirectories. The extension is accepted with or without the dot, and file names with spaces or new lines are counted correctly.

```bash
lab_1/count_files.sh lab_1 sh
```

```text
Directory lab_1 has 4 files with extension .sh.
```

### Task 3. Dated directory

[make_date_dir.sh](make_date_dir.sh) builds the name with `date +%Y-%m-%d` and checks `[[ -d ... ]]` before `mkdir`.

```bash
lab_1/make_date_dir.sh
lab_1/make_date_dir.sh
```

```text
Directory created: 2026-12-07
Directory exists: 2026-12-07
```

### Task 4. System diagnostics

[system_info.sh](system_info.sh) uses `hostname`, `ip -o address` filtered with `grep` (without the loopback interface) and formatted with `awk`, `uname -r`, `uptime` and `whoami`.

```bash
lab_1/system_info.sh
```

```text
Hostname: kali
IP addresses (without loopback):
  eth0         inet   10.0.2.15/24
  eth0         inet6  fd17:625c:f037:2:79f0:8901:ac8e:ff29/64
  eth0         inet6  fe80::facd:59f8:7805:5022/64
  eth1         inet   192.168.56.4/24
  eth1         inet6  fe80::2176:426:e772:49fd/64
  docker0      inet   172.17.0.1/16
  ...
Kernel:   7.2.15+kali-amd64
Uptime:   up 1 hour, 23 minutes (since 2026-12-07 10:01:00)
User:     kali
```

The full list of interfaces, including the Docker bridges, is in [run-output.txt](evidence/run-output.txt).

## Differences from the task

Everything the task asks for is done. Additions beyond it:

- `check_disk_space.sh` takes an optional threshold and extra mount points (the task checks only `/` with 10%) and returns exit codes `0`, `1` and `2`.
- `make_date_dir.sh` also prints `Directory created: ...` when it creates the directory (the task defines only the message for an existing one).
- The outputs were recorded on a Kali Linux virtual machine, in [evidence/run-output.txt](evidence/run-output.txt).

## Conclusions

All four tasks are done, each as a separate script. The scripts check their arguments, report errors to stderr and return meaningful exit codes, so they can be used in cron jobs and CI pipelines, not only by hand. The lab showed how standard Linux utilities (`df`, `find`, `date`, `ip`, `awk`) are combined in bash to automate everyday checks, and how `set -euo pipefail` and `shellcheck` make such scripts safer.
