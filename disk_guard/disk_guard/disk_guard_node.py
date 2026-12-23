#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Haruki Kanno
# SPDX-License-Identifier: BSD-3-Clause

import os
import shutil

import rclpy
from rclpy.node import Node
from std_msgs.msg import Float32
from std_srvs.srv import SetBool, Trigger


class DiskGuardNode(Node):
    """Monitor disk usage percentage, serve status, and toggle strict mode."""

    def __init__(self) -> None:
        super().__init__('disk_guard_node')

        self.declare_parameter('target_path', '/')
        self.declare_parameter('warning_threshold_pct', 85.0)
        self.declare_parameter('strict_threshold_pct', 50.0)
        self.declare_parameter('period_sec', 1.0)

        self.target_path = str(self.get_parameter('target_path').value)
        self.default_threshold_pct = float(
            self.get_parameter('warning_threshold_pct').value
        )
        self.strict_threshold_pct = float(
            self.get_parameter('strict_threshold_pct').value
        )
        self.warning_threshold_pct = self.default_threshold_pct
        period_sec = max(0.1, float(self.get_parameter('period_sec').value))

        self.pub = self.create_publisher(Float32, 'disk_usage_pct', 10)
        self.status_srv = self.create_service(
            Trigger, 'disk_guard_status', self.handle_status_request
        )
        self.mode_srv = self.create_service(
            SetBool, 'disk_guard_strict_mode', self.handle_strict_mode
        )

        self.latest_usage_pct = 0.0
        self.warning_count = 0
        self.timer = self.create_timer(period_sec, self.timer_callback)

    def measure_usage_pct(self) -> float:
        path = self.target_path if os.path.exists(self.target_path) else '/'
        total, _used, free = shutil.disk_usage(path)
        if total <= 0:
            return 0.0
        return ((total - free) / total) * 100.0

    def timer_callback(self) -> None:
        usage_pct = self.measure_usage_pct()
        self.latest_usage_pct = usage_pct

        msg = Float32()
        msg.data = float(usage_pct)
        self.pub.publish(msg)

        if usage_pct >= self.warning_threshold_pct:
            self.warning_count += 1
            self.get_logger().warning(
                f'Disk usage high on {self.target_path}: {usage_pct:.1f}% '
                f'(threshold: {self.warning_threshold_pct:.1f}%)'
            )

    def handle_status_request(
        self, _request: Trigger.Request, response: Trigger.Response
    ) -> Trigger.Response:
        usage_pct = self.measure_usage_pct()
        self.latest_usage_pct = usage_pct
        is_ok = usage_pct < self.warning_threshold_pct

        response.success = is_ok
        state = 'OK' if is_ok else 'WARNING'
        response.message = (
            f'[{state}] path={self.target_path} usage={usage_pct:.1f}% '
            f'threshold={self.warning_threshold_pct:.1f}% '
            f'warnings={self.warning_count}'
        )
        return response

    def handle_strict_mode(
        self, request: SetBool.Request, response: SetBool.Response
    ) -> SetBool.Response:
        if request.data:
            self.warning_threshold_pct = self.strict_threshold_pct
            response.success = True
            response.message = (
                f'Strict mode enabled (threshold={self.warning_threshold_pct:.1f}%)'
            )
        else:
            self.warning_threshold_pct = self.default_threshold_pct
            response.success = True
            response.message = (
                f'Normal mode restored (threshold={self.warning_threshold_pct:.1f}%)'
            )
        return response


def main(args=None) -> None:
    rclpy.init(args=args)
    node = DiskGuardNode()
    try:
        rclpy.spin(node)
    except KeyboardInterrupt:
        pass
    finally:
        node.destroy_node()
        rclpy.shutdown()


if __name__ == '__main__':
    main()
