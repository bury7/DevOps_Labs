# Lab 1. Automation with bash

## Goal

Learn to automate routine Linux administration tasks with bash scripts: checking disk space, working with files and directories, and collecting system information.

## Tasks

1. Check the free space of the root partition `/` with `df` and print a warning when it drops below 10% (or another threshold).
2. Count the files with a given extension in a given directory and print `Directory [path] has [N] files with extension .[ext].`
3. Create a directory named after the current date (`YYYY-MM-DD`) in the current directory, or print `Directory exists: [dirname]` if it already exists.
4. Print the host name, IP addresses with interface names, kernel version, uptime and current user.

## Progress

Every task is a separate script. The scripts are executable (`chmod +x lab_1/*.sh`) and are run from the repository root.

### Task 1. Disk space check — [check_disk_space.sh](check_disk_space.sh)

The script reads `df --output=size,avail,target`, computes the free space in percent and compares it with the threshold (10% by default). Other mount points can be passed after the threshold. The exit code is `0` when there is enough space, `1` when some filesystem is below the threshold and `2` for invalid arguments.

```bash
lab_1/check_disk_space.sh
lab_1/check_disk_space.sh 20 / /home
```

```text
OK: / has 62% free space (threshold 10%)
```

### Task 2. Counting files — [count_files.sh](count_files.sh)

The script checks the arguments, then counts regular files with `find` in the directory and its subdirectories. The extension is accepted with or without the dot.

```bash
lab_1/count_files.sh lab_1 sh
```

```text
Directory lab_1 has 4 files with extension .sh.
```

### Task 3. Dated directory — [make_date_dir.sh](make_date_dir.sh)

The name is built with `date +%Y-%m-%d`. The script checks `[[ -d ... ]]` before `mkdir`.

```bash
lab_1/make_date_dir.sh
lab_1/make_date_dir.sh
```

```text
Directory created: 2026-12-07
Directory exists: 2026-12-07
```

### Task 4. System diagnostics — [system_info.sh](system_info.sh)

The script uses `hostname`, `ip -o address` filtered with `grep` and formatted with `awk`, `uname -r`, `uptime` and `whoami`.

```bash
lab_1/system_info.sh
```

```text
Hostname: my-laptop
IP addresses (without loopback):
  wlan0        inet   192.168.1.10/24
Kernel:   6.12.1-arch1-1
Uptime:   up 1 hour, 54 minutes (since 2026-12-07 10:20:18)
User:     student
```

## Conclusions

All four tasks are done. The scripts use `set -euo pipefail`, check their arguments and return meaningful exit codes, so they can be used in cron jobs and CI pipelines, not only by hand. The lab showed how standard Linux utilities (`df`, `find`, `date`, `ip`, `awk`) are combined in bash to automate everyday checks.
