#!/bin/bash
# SPDX-FileCopyrightText: 2026 Haruki Kanno
# SPDX-License-Identifier: BSD-3-Clause

set -euo pipefail

source /opt/ros/jazzy/setup.bash
if [ -f "${ROS_WS:-/tmp/ros2_ws}/install/setup.bash" ]; then
  source "${ROS_WS:-/tmp/ros2_ws}/install/setup.bash"
fi

ros2 run disk_guard disk_guard_node --ros-args -p period_sec:=0.5 > /tmp/disk_guard.log 2>&1 &
NODE_PID=$!
trap 'kill ${NODE_PID} 2>/dev/null || true; wait ${NODE_PID} 2>/dev/null || true' EXIT

sleep 2

ros2 node list | grep -q "disk_guard_node"
timeout 10 ros2 topic echo --once /disk_usage_pct | grep -q "data:"
timeout 10 ros2 service call /disk_guard_status std_srvs/srv/Trigger | grep -q "message:"
timeout 10 ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: true}" | grep -q "Strict mode enabled"
timeout 10 ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: false}" | grep -q "Normal mode restored"

cat /tmp/disk_guard.log
echo "TEST_OK"
