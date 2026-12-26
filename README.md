# A57 解锁Bootloader工具

OPPO A57 (A572016) 解锁 / 回锁工具，自包含，可独立运行。

## 声明

### 用途

本工具包用于 OPPO A57（A572016）设备的 bootloader 状态研究，包含解锁与回锁两个操作。工具通过 EDL/9008 模式与设备通信，在内存中注入代码并调用设备自身的解锁接口。

### 风险提示

使用本工具可能造成以下后果，请充分知悉：

1. **设备变砖**：工具会写入 `devinfo` 分区，并在检测到非 A.32 aboot 时自动刷入 A.32 aboot。刷写过程中如断电、断开连接或遇到反回滚（ARB）限制，设备可能无法启动。
2. **数据丢失**：解锁/回锁操作可能触发设备恢复出厂设置，请提前备份所有重要数据。
3. **安全损失**：解锁后的设备无法保证系统完整性校验，可能面临更高的安全风险。
4. **兼容性问题**：本工具针对 A.32 aboot 设计（hook 地址与该版本绑定）。虽然工具会自动校验并修复 aboot 版本，但无法保证在所有设备个体、所有硬件批次上均可正常工作。

### 责任归属

- 本工具按"现状"提供，不提供任何明示或暗示的保证。
- 使用者应自行判断是否使用本工具，并独自承担使用过程中产生的全部后果与损失。
- 工具作者及分发方不对任何直接或间接损失（包括但不限于设备损坏、数据丢失）承担责任。

### 使用前须知

- 确保设备电量充足（建议 50% 以上）。
- 备份关键分区（`aboot`、`devinfo`、`boot`）。工具会在 `temp/` 目录自动备份被替换的 aboot，但建议自行额外备份。
- 确保已安装正确的 Qualcomm 9008 驱动（设备应识别为 `Qualcomm HS-USB QDLoader 9008 (COMx)`）。
- 首次使用请先运行 `检测安装依赖.bat`。

### 合法性

使用者应遵守所在国家或地区的相关法律法规，以及设备厂商的使用条款。本工具仅供个人学习与研究使用，不得用于非法目的。

**使用本工具即表示你已阅读、理解并接受以上全部内容。**

---

## 目录结构

```
A57_解锁独立包/
├── 一键解锁.bat              双击解锁
├── 一键回锁.bat              双击回锁
├── 检测安装依赖.bat          首次运行先跑这个（检测 Python + 自动装依赖）
├── scripts/
│   ├── run_unlock_ace.py     主脚本
│   └── a57_firehose.py       firehose 库
├── README.md                 本说明
├── images/
│   ├── aboot_A32_ref.mbn            A.32 aboot 参考镜像（校验用）
│   ├── recovery_A32.img             A.32 recovery 参考镜像（校验用）
│   ├── misc_formatdata_oppo.img     OPPO 专用 misc BCB
│   ├── sbl1_v32_v47_force_scm.mbn   解锁 SBL (setter(0,1))
│   ├── sbl1_v32_v48_relock.mbn      回锁 SBL (setter(0,0))
│   ├── a57_copier_v5.bin            copier
│   ├── aboot_wrapper_v47.bin        解锁 wrapper
│   └── aboot_wrapper_v48.bin        回锁 wrapper
├── tools/
│   ├── edl.exe                      分区读写工具
│   ├── prog_emmc_firehose_8937_ddr.mbn  firehose loader
│   └── libusb-1.0.dll               libusb 后端（备用，串口模式不用）
├── logs/                     运行时日志（自动创建）
└── temp/                     运行时临时文件（自动创建）
```

## 用法

**首次使用先双击 `检测安装依赖.bat`**——检测 Python，缺依赖则自动 pip 安装，装完提示重开 bat。

之后双击对应 bat：
- `一键解锁.bat` — 解锁
- `一键回锁.bat` — 回锁

或命令行：
```
python scripts\run_unlock_ace.py                 # 解锁
python scripts\run_unlock_ace.py --relock        # 回锁
python scripts\run_unlock_ace.py --devinfo-only  # 只改 devinfo，不做 ACE
python scripts\run_unlock_ace.py --wipe          # 写 misc BCB，自动清 data/cache 并重启
```

`--wipe` 用于清除数据（写 `misc` 分区 BCB），重启后 recovery 自动完成格式化。使用 OPPO 专用 BCB 镜像（`misc_formatdata_oppo.img`，8KB）：
```
offset 0x00: boot-recovery
offset 0x40: recovery\n--format_data\n--reason=MasterClearConfirm,...\n--locale=zh-CN\n\n
```

**为什么用 `--format_data` 而不是 `--wipe_data`**：
从 A.32 官方 recovery ramdisk 确认：
- `--wipe_data` → "Erase data and cache"，只删数据文件，不重建文件系统（密钥残留）
- `--format_data` → "Format the data partition"，真正格式化 data（重建文件系统，密钥彻底清除）

解锁/回锁涉及加密密钥切换，必须用 `--format_data`。`oppo_format_data` 是 recovery 菜单内部标识，不是 BCB 参数。

**自动 wipe**：解锁和回锁都会在 ACE 注入前自动写 format BCB，重启后由 recovery 自动格式化 data。
- 解锁：格式化后解锁警告屏才会正确显示。
- 回锁：data 按解锁态密钥加密，locked 下无法解密，必须先格式化。

两个 bat 都已包含此步骤。独立的 `--wipe` 模式保留，用于单独清数据而不改解锁状态。

**手机只需进 9008（QDLoader），不需要手动发引导**——脚本会自动通过 Sahara 上传 firehose loader。

## USB 驱动说明

- 当前设备识别为 `Qualcomm HS-USB QDLoader 9008 (COMx)` **串口驱动**，edl.exe 走 COM 串口通道，`libusb-1.0.dll` 不会被加载。
- 如果换用 WinUSB 驱动（无 COM 口），edl.exe 会走 libusb 后端，`tools/libusb-1.0.dll` 随包提供（sha `72B00219...`）。

## 依赖

- Python 3.8+
- `keystone-engine`（构造 ACE payload）
- `pyserial`（串口）

脚本启动自动检查，缺失会提示：
```
pip install keystone-engine pyserial
```

## 工作流程

1. **依赖检查** — keystone / pyserial / a57_firehose.py
2. **镜像自检** — SBL 长度、wrapper 嵌入校验
3. **发引导** — `edl --loader <loader> --memory Sdcc ... upload-loader`（Sahara→firehose）
4. **aboot 校验/修复** — 读设备 aboot 分区与 `aboot_A32_ref.mbn` 比对；非 A.32 时**先备份当前 aboot 到 temp/，再自动刷入 A.32**（官方签名，升级方向 ARB 通常允许），读回验证后才继续（hook 地址只对 A.32 有效）
5. **recovery 校验/修复** — 同 aboot：读 recovery 分区与 `recovery_A32.img` 比对；非 A.32 时先备份再自动刷入 A.32，读回验证后才继续（wipe 依赖 A.32 recovery）
6. **devinfo 修复** — 读分区 → 检查 magic/+0x10 → 写入 → 读回验证
7. **ACE 注入** — 上传 copier/veneer/SBL → 触发 saved-LR 劫持
8. **观察重启**

## 解锁/回锁原理（v47 实测成功）

`setter` 内部按 secure boot 标志分流：
```asm
0x8F62C348: bl 0x8F6178EC      ; 返回 [0x8F687950]
0x8F62C34C: cmp r0,#0
0x8F62C354: bne 0x8F62C39C     ; 非0 → SCM 0x203 (TZ 权威写)  ★
0x8F62C358: bl 0x8F62B4E4      ; 0 → eMMC 写(缓存，无效)
```

wrapper 先强制 `[0x8F687950]=1`，setter 才会走 SCM 0x203：
- `setter(0,1)` → TZ 写 **unlocked**（v47）
- `setter(0,0)` → TZ 写 **locked**（v48）

**关键**：不是 hook 点，是让 setter 走 SCM 分支。

## devinfo 字段

| 偏移 | 值 | 含义 |
|---|---|---|
| `0x00` | `"ANDROID-BOOT!"` | magic；无效则 aboot `0x8F62C230` 重置 devinfo |
| `0x10` | 1=unlocked / 0=locked | `is_unlocked()`：`+0x10=1` → 返回 0 → "unlocked" |
| `0x14` | 0/1 | critical 解锁 |
| `0x18` | 1 | |
| `0xE0` | 1 | |

## 关键地址

| 用途 | 地址 |
|---|---|
| devinfo 基址 | `0x8F68845C` |
| devinfo magic 校验 | `0x8F62C1F4` |
| devinfo 重置分支 | `0x8F62C230` |
| is_unlocked() | `0x8F62CFF4` |
| setter | `0x8F62C648` |
| secure boot 标志 | `0x8F687950` |
| AVB 点（hook 点） | `0x8F62A8E4` |
| trace 地址 | `0x8F683380` |

## 警告

- 会改 devinfo 分区和 RAM/DDR，操作前建议备份
- 写入后自动读回验证，失败可恢复
