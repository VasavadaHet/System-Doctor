#!/usr/bin/env bash

# ================================
# System Doctor (Linux + macOS)
# ================================

# --- Environment Detection ---
OS="$(uname -s)"
HOSTNAME="$(hostname)"
USER_ID="$(id -u)"

# --- Visuals ---
RECOVER='\033[0m'
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'

echo -e "${CYAN}Starting System Doctor for $HOSTNAME ($OS)...${RECOVER}"

if [ "$USER_ID" -ne 0 ]; then
    echo -e "${YELLOW}Info: Running as non-root. Some actions may be skipped.${RECOVER}"
fi

# -------------------------------
# Get Free Memory Percentage
# -------------------------------
get_mem_percent() {

    if [[ "$OS" == "Linux" ]]; then
        TOTAL_MEM=$(awk '/MemTotal/ {print $2}' /proc/meminfo)
        AVAILABLE_MEM=$(awk '/MemAvailable/ {print $2}' /proc/meminfo)

        if [[ -z "$TOTAL_MEM" || -z "$AVAILABLE_MEM" ]]; then
            echo 0
            return
        fi

        FREE_PERCENT=$(( AVAILABLE_MEM * 100 / TOTAL_MEM ))

    elif [[ "$OS" == "Darwin" ]]; then
        PAGES_FREE=$(vm_stat | awk '/Pages free/ {print $3}' | tr -d '.')
        PAGES_SPEC=$(vm_stat | awk '/Pages speculative/ {print $3}' | tr -d '.')
        TOTAL_MEM_BYTES=$(sysctl -n hw.memsize)

        if [[ -z "$PAGES_FREE" || -z "$TOTAL_MEM_BYTES" ]]; then
            echo 0
            return
        fi

        FREE_BYTES=$(( (PAGES_FREE + PAGES_SPEC) * 4096 ))
        FREE_PERCENT=$(( FREE_BYTES * 100 / TOTAL_MEM_BYTES ))

    else
        echo 0
        return
    fi

    echo "$FREE_PERCENT"
}

# -------------------------------
# Optimize RAM (Safe Mode)
# -------------------------------
optimize_ram() {

    echo -e "${CYAN}Step 1: Syncing file system buffers...${RECOVER}"
    sync
    sleep 1

    if [[ "$OS" == "Linux" ]]; then
        echo -e "${CYAN}Step 2: Dropping page cache (Linux only)...${RECOVER}"

        if [ "$USER_ID" -ne 0 ]; then
            echo -e "${RED}Skipped: Requires root privileges.${RECOVER}"
            return
        fi

        echo 3 > /proc/sys/vm/drop_caches 2>/dev/null
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}Linux memory cache cleared successfully.${RECOVER}"
        else
            echo -e "${RED}Failed to drop caches.${RECOVER}"
        fi

    elif [[ "$OS" == "Darwin" ]]; then
        echo -e "${CYAN}macOS manages memory automatically.${RECOVER}"
        echo -e "${GREEN}No manual memory purge performed (best practice).${RECOVER}"
    fi
}

# -------------------------------
# Main Logic
# -------------------------------
CURRENT_FREE=$(get_mem_percent)

echo -e "Current Health: ${GREEN}${CURRENT_FREE}% memory available.${RECOVER}"

if [ "$CURRENT_FREE" -lt 20 ]; then
    echo -e "${YELLOW}Low memory detected. Running optimization...${RECOVER}"
    optimize_ram
else
    echo -e "${GREEN}Memory levels are healthy. No action required.${RECOVER}"
fi

echo -e "${CYAN}System Doctor completed.${RECOVER}"

