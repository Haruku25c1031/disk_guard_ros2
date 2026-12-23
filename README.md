# disk_guard

[![test](https://github.com/Haruku25c1031/disk_guard_ros2/actions/workflows/test.yml/badge.svg)](https://github.com/Haruku25c1031/disk_guard_ros2/actions/workflows/test.yml)

指定パスのディスク使用率を監視してトピック配信し、閾値判定および厳格モード切替サービスを提供する ROS 2 パッケージです。

## 動作環境
- OS: Ubuntu 24.04 LTS
- ROS 2: Jazzy Jalisco
- 依存パッケージ: `rclpy`, `std_msgs`, `std_srvs`

## ノードと通信仕様
- `disk_guard_node`
  - パブリッシュ: `/disk_usage_pct` (`std_msgs/msg/Float32`) — ディスク使用率（%）を定期配信
  - サービス: `/disk_guard_status` (`std_srvs/srv/Trigger`) — 閾値未満なら `success: true`、以上なら `success: false` と状態・警告回数を返却
  - サービス: `/disk_guard_strict_mode` (`std_srvs/srv/SetBool`) — `true` で厳格閾値へ切替、`false` で通常閾値へ復帰
  - パラメータ: `target_path` (既定 `/`), `warning_threshold_pct` (既定 `85.0`), `strict_threshold_pct` (既定 `50.0`), `period_sec` (既定 `1.0`)

## ビルドと実行
```bash
$mkdir -p ~/ros2_ws/src$ ln -s $(pwd)/disk_guard ~/ros2_ws/src/disk_guard$ cd ~/ros2_ws
$colcon build --packages-select disk_guard$ source install/setup.bash
$ ros2 run disk_guard disk_guard_node --ros-args -p warning_threshold_pct:=80.0
```

## テスト
```bash
$ ROS_WS=~/ros2_ws bash ~/ros2_ws/src/disk_guard/test/test.bash
```

## ライセンス・著作権
- このソフトウェアパッケージは、3条項BSDライセンス（BSD-3-Clause）の下、再頒布および使用が許可されます。
- © 2026 Haruki Kanno
