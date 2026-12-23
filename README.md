# disk_guard

[![test](https://github.com/Haruku25c1031/disk_guard_ros2/actions/workflows/test.yml/badge.svg)](https://github.com/Haruku25c1031/disk_guard_ros2/actions/workflows/test.yml)

指定パスのディスク使用率を監視してトピック配信し、閾値判定および厳格モード切替サービスを提供する ROS 2 パッケージです。

## 動作環境
- OS: Ubuntu 24.04 LTS
- ROS 2: Jazzy Jalisco
- 依存 ROS 2 パッケージ: `rclpy`, `std_msgs`, `std_srvs`
- ROS 2 以外の追加ライブラリ: 不要（Python 標準ライブラリ `os`, `shutil` のみ使用）

## ノードと通信仕様
- `disk_guard_node`: ディスク使用率の定期計測・配信と、閾値判定・モード切替を行うノード
  - パブリッシュ: `/disk_usage_pct`（`std_msgs/msg/Float32`）— 指定パスのディスク使用率（%）を定期配信
  - サービス: `/disk_guard_status`（`std_srvs/srv/Trigger`）— 使用率が閾値未満なら `success: true`（`[OK]`）、以上なら `success: false`（`[WARNING]`）と使用率・閾値・警告回数を返却
  - サービス: `/disk_guard_strict_mode`（`std_srvs/srv/SetBool`）— `true` で厳格閾値へ切替、`false` で通常閾値へ復帰
  - パラメータ:
    - `target_path`（既定: `/`）— 監視対象のパス（存在しない場合は `/` にフォールバック）
    - `warning_threshold_pct`（既定: `85.0`）— 通常時の警告閾値（%）
    - `strict_threshold_pct`（既定: `50.0`）— 厳格モード時の警告閾値（%）
    - `period_sec`（既定: `1.0`）— 計測・配信周期（秒、最小 `0.1`）

## 実行手順
```bash
$ source /opt/ros/jazzy/setup.bash
$ mkdir -p ~/ros2_ws/src
$ cd ~/ros2_ws/src
$ git clone https://github.com/Haruku25c1031/disk_guard_ros2.git
$ cd ~/ros2_ws
$ colcon build --packages-select disk_guard
$ source install/setup.bash
$ ros2 run disk_guard disk_guard_node
```

パラメータを指定して起動する例:

```bash
$ ros2 run disk_guard disk_guard_node --ros-args -p target_path:=/home -p warning_threshold_pct:=80.0 -p period_sec:=0.5
```

別の端末で環境を読み込み、通信を確認する例:

```bash
$ source /opt/ros/jazzy/setup.bash
$ source ~/ros2_ws/install/setup.bash
$ ros2 topic echo --once /disk_usage_pct
$ ros2 service call /disk_guard_status std_srvs/srv/Trigger
$ ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: true}"
$ ros2 service call /disk_guard_strict_mode std_srvs/srv/SetBool "{data: false}"
```

出力例（数値は環境により異なります）:

```text
data: 42.5
---
```

```text
response:
std_srvs.srv.Trigger_Response(success=True, message='[OK] path=/ usage=42.5% threshold=85.0% warnings=0')
```

## テスト
```bash
$ ROS_WS=~/ros2_ws bash ~/ros2_ws/src/disk_guard_ros2/disk_guard/test/test.bash
```

## ライセンス・著作権
- このソフトウェアパッケージは、3条項BSDライセンス（BSD-3-Clause）の下、再頒布および使用が許可されます。
- © 2026 Haruki Kanno
