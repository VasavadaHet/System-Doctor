#!/usr/bin/env python3

import os
import platform
import socket
import subprocess
import time

try:
    import psutil
except ImportError:
    psutil = None

# -----------------------------
# Visuals
# -----------------------------
RESET = "\033[0m"
RED = "\033[0;31m"
GREEN = "\033[0;32m"
CYAN = "\033[0;36m"
YELLOW = "\033[1;33m"

# -----------------------------
# Environment Detection
# -----------------------------
OS = platform.system()
HOSTNAME = socket.gethostname()
IS_ROOT = (os.geteuid() == 0) if hasattr(os, "geteuid") else False

print(f"{CYAN}Starting System Doctor for {HOSTNAME} ({OS})...{RESET}")

if not IS_ROOT:
    print(f"{YELLOW}Info: Running as non-root. Some actions may be skipped.{RESET}")

# -----------------------------
# Get Free Memory Percentage
# -----------------------------
def get_mem_percent():
    try:
        if OS == "Linux":
            meminfo = {}
            with open("/proc/meminfo") as f:
                for line in f:
                    key, value = line.split(":")
                    meminfo[key] = int(value.strip().split()[0])

            total = meminfo.get("MemTotal", 0)
            available = meminfo.get("MemAvailable", 0)
            return int((available * 100) / total) if total else 0

        elif OS == "Darwin":
            vm = subprocess.check_output(["vm_stat"]).decode()
            pages_free = pages_spec = 0

            for line in vm.splitlines():
                if "Pages free" in line:
                    pages_free = int(line.split(":")[1].strip().replace(".", ""))
                elif "Pages speculative" in line:
                    pages_spec = int(line.split(":")[1].strip().replace(".", ""))

            total_bytes = int(
                subprocess.check_output(["sysctl", "-n", "hw.memsize"]).decode().strip()
            )

            free_bytes = (pages_free + pages_spec) * 4096
            return int((free_bytes * 100) / total_bytes) if total_bytes else 0

        elif OS == "Windows" and psutil:
            mem = psutil.virtual_memory()
            return int(mem.available * 100 / mem.total)

    except Exception:
        pass

    return 0

# -----------------------------
# Optimize RAM (Safe)
# -----------------------------
def optimize_ram():
    print(f"{CYAN}Step 1: Syncing filesystem buffers...{RESET}")
    if OS != "Windows":
        subprocess.run(["sync"])
        time.sleep(1)

    if OS == "Linux":
        if not IS_ROOT:
            print(f"{RED}Skipped: Requires root privileges.{RESET}")
            return
        try:
            with open("/proc/sys/vm/drop_caches", "w") as f:
                f.write("3\n")
            print(f"{GREEN}Linux memory cache cleared successfully.{RESET}")
        except Exception:
            print(f"{RED}Failed to drop Linux caches.{RESET}")

    elif OS == "Darwin":
        print(f"{CYAN}macOS manages memory automatically.{RESET}")
        print(f"{GREEN}No manual memory purge performed (best practice).{RESET}")

    elif OS == "Windows":
        print(f"{CYAN}Windows manages memory automatically.${RESET}")
        print(f"{GREEN}No manual memory purge performed (best practice).${RESET}")

# -----------------------------
# Main Logic
# -----------------------------
current_free = get_mem_percent()
print(f"Current Health: {GREEN}{current_free}% memory available.{RESET}")

if current_free < 20:
    print(f"{YELLOW}Low memory detected. Running optimization...{RESET}")
    optimize_ram()
else:
    print(f"{GREEN}Memory levels are healthy. No action required.{RESET}")

print(f"{CYAN}System Doctor completed.{RESET}")

