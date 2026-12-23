#!/bin/bash
# SPDX-FileCopyrightText: 2026 Haruki Kanno
# SPDX-License-Identifier: BSD-3-Clause

set -eo pipefail

export ROS_AUTOMATIC_DISCOVERY_RANGE=LOCALHOST

source /opt/ros/jazzy/setup.bash
if [ -f "${ROS_WS:-/tmp/ros2_ws}/install/setup.bash" ]; then
  source "${ROS_WS:-/tmp/ros2_ws}/install/setup.bash"
fi

setsid ros2 run disk_guard disk_guard_node --ros-args -p period_sec:=0.5 > /tmp/disk_guard.log 2>&1 &
NODE_PID=$!
trap 'kill -TERM -- -${NODE_PID} 2>/dev/null || kill ${NODE_PID} 2>/dev/null || true; wait ${NODE_PID} 2>/dev/null || true' EXIT

sleep 2

nodes=$(ros2 node list)
echo "$nodes" | grep "disk_guard_node" > /dev/null

topic_out=$(timeout 10 ros2 topic echo --once /disk_usage_pct)
echo "$topic_out" | grep "data:" > /dev/null

status_out=$(timeout 10 ros2 service call /disk_guard_status std_srvs/srv/Trigger)
echo "$status_out" | grep "message=" > /dev/null

strict_on=$(timeout 10 ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: true}")
echo "$strict_on" | grep "Strict mode enabled" > /dev/null

strict_off=$(timeout 10 ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: false}")
echo "$strict_off" | grep "Normal mode restored" > /dev/null

cat /tmp/disk_guard.log
echo "TEST_OK"
