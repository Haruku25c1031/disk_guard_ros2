#!/bin/bash
# SPDX-FileCopyrightText: 2026 Haruki Kanno
# SPDX-License-Identifier: BSD-3-Clause

set -eo pipefail

export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST

source /opt/ros/jazzy/setup.bash
if [ -f "${ROS_WS:-/tmp/ros2_ws}/install/setup.bash" ]; then
  source "${ROS_WS:-/tmp/ros2_ws}/install/setup.bash"
fi

LOG_FILE=/tmp/disk_guard.log
rm -f "$LOG_FILE"

NODE_PID=""
cleanup() {
  local rc=$?
  if [ "$rc" -ne 0 ]; then
    echo "=== TEST FAILED (exit code: $rc) ==="
    echo "=== disk_guard.log ==="
    cat "$LOG_FILE" 2>/dev/null || echo "(no log file)"
  fi
  if [ -n "$NODE_PID" ]; then
    kill -TERM -- "-$NODE_PID" 2>/dev/null || kill "$NODE_PID" 2>/dev/null || true
    wait "$NODE_PID" 2>/dev/null || true
  fi
}
trap cleanup EXIT

echo "[1/6] Starting disk_guard_node..."
if command -v setsid >/dev/null 2>&1; then
  setsid ros2 run disk_guard disk_guard_node \
    --ros-args -p period_sec:=0.5 -p warning_threshold_pct:=101.0 -p strict_threshold_pct:=0.0 \
    > "$LOG_FILE" 2>&1 &
else
  ros2 run disk_guard disk_guard_node \
    --ros-args -p period_sec:=0.5 -p warning_threshold_pct:=101.0 -p strict_threshold_pct:=0.0 \
    > "$LOG_FILE" 2>&1 &
fi
NODE_PID=$!

echo "[2/6] Waiting for disk_guard_node to appear..."
found=0
nodes=""
for i in $(seq 1 15); do
  if ! kill -0 "$NODE_PID" 2>/dev/null; then
    echo "ERROR: disk_guard_node exited unexpectedly."
    exit 1
  fi
  nodes=$(ros2 node list 2>&1 || true)
  if grep -F "disk_guard_node" <<< "$nodes" > /dev/null; then
    echo "Found node after ${i}s: $nodes"
    found=1
    break
  fi
  sleep 1
done
if [ "$found" -ne 1 ]; then
  echo "ERROR: disk_guard_node not found in ros2 node list. Last output:"
  echo "$nodes"
  exit 1
fi

echo "[3/6] Checking /disk_usage_pct topic..."
topic_out=$(timeout 15 ros2 topic echo --once /disk_usage_pct 2>&1) || {
  echo "$topic_out"
  exit 1
}
echo "$topic_out"
grep -F "data:" <<< "$topic_out" > /dev/null

echo "[4/6] Checking /disk_guard_status (OK)..."
status_ok=$(timeout 15 ros2 service call /disk_guard_status std_srvs/srv/Trigger 2>&1) || {
  echo "$status_ok"
  exit 1
}
echo "$status_ok"
grep -F "success=True" <<< "$status_ok" > /dev/null
grep -F "[OK]" <<< "$status_ok" > /dev/null

echo "[5/6] Checking /disk_guard_strict_mode (ON) and /disk_guard_status (WARNING)..."
strict_on=$(timeout 15 ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: true}" 2>&1) || {
  echo "$strict_on"
  exit 1
}
echo "$strict_on"
grep -F "Strict mode enabled" <<< "$strict_on" > /dev/null

status_warn=$(timeout 15 ros2 service call /disk_guard_status std_srvs/srv/Trigger 2>&1) || {
  echo "$status_warn"
  exit 1
}
echo "$status_warn"
grep -F "success=False" <<< "$status_warn" > /dev/null
grep -F "[WARNING]" <<< "$status_warn" > /dev/null

echo "[6/6] Checking /disk_guard_strict_mode (OFF) and /disk_guard_status (OK)..."
strict_off=$(timeout 15 ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: false}" 2>&1) || {
  echo "$strict_off"
  exit 1
}
echo "$strict_off"
grep -F "Normal mode restored" <<< "$strict_off" > /dev/null

status_restored=$(timeout 15 ros2 service call /disk_guard_status std_srvs/srv/Trigger 2>&1) || {
  echo "$status_restored"
  exit 1
}
echo "$status_restored"
grep -F "success=True" <<< "$status_restored" > /dev/null
grep -F "[OK]" <<< "$status_restored" > /dev/null

echo "=== disk_guard.log ==="
cat "$LOG_FILE"
echo "TEST_OK"
