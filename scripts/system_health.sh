#!/usr/bin/env bash
# Alerts when CPU, memory, disk or process count crosses a threshold.
# Override defaults like: CPU_LIMIT=50 ./system_health.sh

CPU_LIMIT=${CPU_LIMIT:-80}
MEM_LIMIT=${MEM_LIMIT:-80}
DISK_LIMIT=${DISK_LIMIT:-80}
PROC_LIMIT=${PROC_LIMIT:-300}
LOG_FILE=${LOG_FILE:-system_health.log}

log() { echo "$(date '+%F %T') $1" | tee -a "$LOG_FILE"; }

check() { # name value limit unit
    if [ "$2" -gt "$3" ]; then
        log "ALERT: $1 is $2$4 (limit $3$4)"
    else
        log "OK: $1 is $2$4"
    fi
}

# CPU usage: compare two /proc/stat samples taken 1 second apart
read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat
sleep 1
read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat
idle=$(( (i2 + w2) - (i1 + w1) ))
total=$(( (u2+n2+s2+i2+w2+q2+sq2+st2) - (u1+n1+s1+i1+w1+q1+sq1+st1) ))
cpu=$(( 100 * (total - idle) / total ))

mem=$(free | awk '/^Mem:/ {printf "%d", ($2 - $7) * 100 / $2}')
disk=$(df -P / | awk 'NR==2 {gsub("%",""); print $5}')
procs=$(ps -e --no-headers | wc -l)

check "CPU usage" "$cpu" "$CPU_LIMIT" "%"
check "Memory usage" "$mem" "$MEM_LIMIT" "%"
check "Disk usage (/)" "$disk" "$DISK_LIMIT" "%"
check "Process count" "$procs" "$PROC_LIMIT" ""

echo "Top 5 processes by CPU:"
ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6
