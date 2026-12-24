# Cadence Library Rules

本文档用于规范 `Cadence_Library`（现已直接部署于 `D:\chr18\Documents\cadence\lib`）的目录、命名、建库流程和检查要求，适用于本机 Cadence Allegro / OrCAD Capture CIS 16.6。

## 1. Library Root

库根目录：

```text
D:\chr18\Documents\cadence\lib
```

建议 Cadence 工程、库路径、封装名、焊盘名全部避免中文和空格。

## 2. Directory Structure

```text
Cadence_Library\
  00_rules\
  01_datasheet\
    passive\
      crystal\
      filter\
      buzzer\
    discrete\
      diode_tvs_esd\
      transistor\
    connector\
      fpc\
      wire_to_board\
        ph20\
    ic\
      power\
    memory\
      flash\
    module\
    soc\
      d12x\
      d13x\
      d21x\
  02_padstack\
    smd\
    through_hole\
    via\
    mechanical\
  03_footprint\
    antenna\
    battery\
    resistor\
    capacitor\
    inductor\
    diode\
    crystal\
    filter\
    buzzer\
    switch\
    ic\
      soic\
      qfn\
      bga\
      sot\
      dip\
    connector\
      fpc\
      test_point\
      wire_to_board\
        hc125\
        ph20\
        xh254\
    module\
  04_capture_symbol\
    passive.olb
    discrete.olb
    connector.olb
    ic_power.olb
    memory.olb
    module.olb
    soc.olb
  05_3d_step\
  06_test_board\
  99_released\
```

目录用途：

| Directory | Purpose |
|---|---|
| `00_rules` | 库规范、命名规则、检查清单 |
| `01_datasheet` | 器件数据手册、硬件设计指南、参考原理图、封装图纸，可按器件类别/系列继续分目录 |
| `01_datasheet\soc\d12x` | SoC 类 D12x 系列文档示例目录 |
| `02_padstack` | Allegro `.pad` 焊盘文件 |
| `02_padstack\smd` | 贴片焊盘 |
| `02_padstack\through_hole` | 插件孔焊盘 |
| `02_padstack\via` | 过孔焊盘 |
| `02_padstack\mechanical` | 定位孔、安装孔、非电气孔 |
| `03_footprint` | Allegro `.dra` / `.psm` 封装文件 |
| `03_footprint\antenna` | 天线封装 |
| `03_footprint\battery` | 电池座、电池连接件封装 |
| `03_footprint\resistor` | 电阻封装 |
| `03_footprint\capacitor` | 电容封装 |
| `03_footprint\inductor` | 电感、电源电感封装 |
| `03_footprint\diode` | 二极管、TVS、ESD 封装 |
| `03_footprint\crystal` | 晶振、振荡器封装 |
| `03_footprint\filter` | 滤波器、共模电感封装 |
| `03_footprint\buzzer` | 蜂鸣器封装 |
| `03_footprint\switch` | 开关、按键封装 |
| `03_footprint\\ic` | IC 封装 |
| `03_footprint\\ic\\soic` | SOIC、SOP、SSOP、TSSOP、MSOP 等翼型引脚封装 |
| `03_footprint\\ic\\qfn` | QFN、DFN、VQFN、WSON 等底部焊盘封装 |
| `03_footprint\\ic\\bga` | BGA、LGA、FBGA、WLCSP 等球栅阵列封装 |
| `03_footprint\\ic\\sot` | SOT-23、SOT-89、SOT-223、TO-252、TO-263 等小外形晶体管封装 |
| `03_footprint\\ic\\dip` | DIP、PDIP、SIP、ZIP 等插件 IC 封装 |
| `03_footprint\connector` | 连接器封装 |
| `03_footprint\connector\fpc` | FPC、FFC 连接器封装 |
| `03_footprint\connector\test_point` | 测试点封装 |
| `03_footprint\connector\wire_to_board` | 线对板连接器封装 |
| `03_footprint\connector\wire_to_board\hc125` | HC 1.25mm 线对板连接器封装 |
| `03_footprint\connector\wire_to_board\ph20` | PH 2.0mm 线对板连接器封装 |
| `03_footprint\connector\wire_to_board\xh254` | XH 2.54mm 线对板连接器封装 |
| `03_footprint\module` | Wi-Fi 模组、电源模组等模块封装 |
| `04_capture_symbol` | OrCAD Capture `.olb` 原理图库 |
| `04_capture_symbol\passive.olb` | 基础被动件和简单无源器件符号 |
| `04_capture_symbol\discrete.olb` | 分立半导体符号，如二极管、TVS/ESD、MOSFET、BJT |
| `04_capture_symbol\connector.olb` | 连接器符号 |
| `04_capture_symbol\ic_power.olb` | 电源、驱动、电源管理 IC 符号 |
| `04_capture_symbol\memory.olb` | 存储器 IC 符号 |
| `04_capture_symbol\module.olb` | 模组符号 |
| `04_capture_symbol\soc.olb` | SoC、MCU、主控类符号 |
| `05_3d_step` | 3D 模型 `.step` / `.stp` |
| `06_test_board` | 建库验证测试工程 |
| `99_released` | 已审核发布的稳定库文件 |

## 3. Cadence 库路径设置

不同版本/语言包的菜单翻译不完全一致。如果中文界面里找不到“路径 -> 库”，不要按菜单名硬找，直接按变量名设置。

### 3.1 PCB Editor 路径入口

推荐方式是在 PCB Editor 的命令窗口输入 `set`，打开用户首选项编辑器后搜索并设置以下变量：

- `PADPATH`：`.pad` 焊盘库搜索路径
- `PSMPATH`：`.psm` 封装库搜索路径

如果你的界面有对应菜单，常见入口可能是：

```text
设置 -> 用户首选项 -> 路径 -> 库
```

英文界面常见入口是：

```text
Setup -> User Preferences -> Paths -> Library
```

如果界面里仍然找不到，可以直接编辑或新建用户环境文件：

```text
D:\Cadence\SPB_Data\pcbenv\env
```

### 3.2 一键更新 PADPATH / PSMPATH

新增焊盘或封装目录后，推荐直接运行脚本自动更新 Cadence 用户环境文件：

```powershell
powershell -ExecutionPolicy Bypass -File D:\chr18\Documents\cadence\lib\00_rules\Update-CadenceLibraryPath.ps1
```

脚本会自动扫描：

```text
D:\chr18\Documents\cadence\lib\02_padstack
D:\chr18\Documents\cadence\lib\03_footprint
```

然后更新：

```text
D:\Cadence\SPB_Data\pcbenv\env
```

脚本每次修改前会备份原文件，备份格式为 `env.bak_yyyyMMdd_HHmmss`。更新后建议重启 PCB Editor，或至少重新载入用户首选项。

### 3.3 PADPATH 焊盘库路径

`PADPATH` 用来让 PCB Editor 找到 `.pad` 焊盘文件，至少加入以下目录：

```text
D:\chr18\Documents\cadence\lib\02_padstack\smd
D:\chr18\Documents\cadence\lib\02_padstack\through_hole
D:\chr18\Documents\cadence\lib\02_padstack\via
D:\chr18\Documents\cadence\lib\02_padstack\mechanical
```

如果直接写入 `D:\Cadence\SPB_Data\pcbenv\env`，可使用：

```text
set PADPATH = . D:\chr18\Documents\cadence\lib\02_padstack\smd D:\chr18\Documents\cadence\lib\02_padstack\through_hole D:\chr18\Documents\cadence\lib\02_padstack\via D:\chr18\Documents\cadence\lib\02_padstack\mechanical
```

### 3.4 PSMPATH PCB 封装库路径

`PSMPATH` 用来让 PCB Editor 找到 `.psm` / `.dra` PCB 封装文件，加入以下目录：

```text
D:\chr18\Documents\cadence\lib\03_footprint\antenna
D:\chr18\Documents\cadence\lib\03_footprint\battery
D:\chr18\Documents\cadence\lib\03_footprint\buzzer
D:\chr18\Documents\cadence\lib\03_footprint\capacitor
D:\chr18\Documents\cadence\lib\03_footprint\crystal
D:\chr18\Documents\cadence\lib\03_footprint\diode
D:\chr18\Documents\cadence\lib\03_footprint\filter
D:\chr18\Documents\cadence\lib\03_footprint\inductor
D:\chr18\Documents\cadence\lib\03_footprint\module
D:\chr18\Documents\cadence\lib\03_footprint\resistor
D:\chr18\Documents\cadence\lib\03_footprint\switch
D:\chr18\Documents\cadence\lib\03_footprint\connector\fpc
D:\chr18\Documents\cadence\lib\03_footprint\connector\test_point
D:\chr18\Documents\cadence\lib\03_footprint\connector\wire_to_board\hc125
D:\chr18\Documents\cadence\lib\03_footprint\connector\wire_to_board\ph20
D:\chr18\Documents\cadence\lib\03_footprint\connector\wire_to_board\xh254
D:\chr18\Documents\cadence\lib\03_footprint\ic\qfn
D:\chr18\Documents\cadence\lib\03_footprint\ic\soic
D:\chr18\Documents\cadence\lib\03_footprint\ic\sot
```

如果直接写入 `D:\Cadence\SPB_Data\pcbenv\env`，可使用：

```text
set PSMPATH = . D:\chr18\Documents\cadence\lib\03_footprint\antenna D:\chr18\Documents\cadence\lib\03_footprint\battery D:\chr18\Documents\cadence\lib\03_footprint\buzzer D:\chr18\Documents\cadence\lib\03_footprint\capacitor D:\chr18\Documents\cadence\lib\03_footprint\crystal D:\chr18\Documents\cadence\lib\03_footprint\diode D:\chr18\Documents\cadence\lib\03_footprint\filter D:\chr18\Documents\cadence\lib\03_footprint\inductor D:\chr18\Documents\cadence\lib\03_footprint\module D:\chr18\Documents\cadence\lib\03_footprint\resistor D:\chr18\Documents\cadence\lib\03_footprint\switch D:\chr18\Documents\cadence\lib\03_footprint\connector\fpc D:\chr18\Documents\cadence\lib\03_footprint\connector\test_point D:\chr18\Documents\cadence\lib\03_footprint\connector\wire_to_board\hc125 D:\chr18\Documents\cadence\lib\03_footprint\connector\wire_to_board\ph20 D:\chr18\Documents\cadence\lib\03_footprint\connector\wire_to_board\xh254 D:\chr18\Documents\cadence\lib\03_footprint\ic\qfn D:\chr18\Documents\cadence\lib\03_footprint\ic\soic D:\chr18\Documents\cadence\lib\03_footprint\ic\sot
```

### 3.5 OrCAD Capture 原理图库路径

OrCAD Capture 原理图库主要添加 `.olb` 文件，不是只设置一个目录。打开 Capture 后进入：

```text
Place -> Part -> Add Library...
```

加入以下原理图库：

```text
D:\chr18\Documents\cadence\lib\04_capture_symbol\connector.olb
D:\chr18\Documents\cadence\lib\04_capture_symbol\discrete.olb
D:\chr18\Documents\cadence\lib\04_capture_symbol\ic_power.olb
D:\chr18\Documents\cadence\lib\04_capture_symbol\memory.olb
D:\chr18\Documents\cadence\lib\04_capture_symbol\module.olb
D:\chr18\Documents\cadence\lib\04_capture_symbol\passive.olb
D:\chr18\Documents\cadence\lib\04_capture_symbol\soc.olb
```

原理图器件的 `PCB Footprint` 属性必须填写对应 PCB 封装名，也就是 `.psm` 文件名去掉扩展名，例如 `qfn88_10x10_p040_ep674x674`。

### 3.6 可选 STEP 3D 模型路径

如果后续需要在 PCB Editor 里显示 3D 模型，可把 STEP 模型统一放到：

```text
D:\chr18\Documents\cadence\lib\05_3d_step
```

再按当前 Cadence 版本的 3D/STEP 搜索路径设置方式加入该目录。

注意：`PADPATH`、`PSMPATH` 是 Cadence 的路径变量名，不要改成中文；路径目录和文件名也建议继续用英文，避免后续生成 `.pad`、`.psm` 或导入网表时出现兼容问题。

## 4. File Types

| File Type | Meaning |
|---|---|
| `.pad` | Padstack 焊盘文件 |
| `.dra` | PCB footprint 源文件 |
| `.psm` | PCB footprint 调用文件 |
| `.olb` | OrCAD Capture 原理图库 |
| `.step` / `.stp` | 3D 模型 |

PCB 调用封装时使用 `.psm`，但 `.dra` 必须保留，后续修改封装需要它。

## 5. Naming Rules

### 5.1 General Rules

- 使用英文、数字、下划线。
- 不使用中文、空格、特殊符号。
- 名称尽量包含封装类型、尺寸、引脚数、间距。
- 同类封装命名保持一致。
- Cadence 库产物文件名统一使用小写，包括 `.pad`、`.dra`、`.psm`、`.olb`。
- OrCAD Capture 中的 `PCB Footprint` 属性填写 `.psm` 文件名，不带后缀，并保持小写。

### 5.2 Padstack Naming

**单位换算规则：**

焊盘命名中的数字 = 实际尺寸（mm）× 100，即 1 个单位 = 0.01 mm（10 µm）。
这是 Allegro 默认精度单位，也是 PCB 行业通用做法。

```text
实际 1.00 mm  → 数字 100
实际 0.50 mm  → 数字  50
实际 0.30 mm  → 数字  30
实际 3.20 mm  → 数字 320
```

**命名格式：**

| 类型 | 格式 | 示例 |
|---|---|---|
| 贴片焊盘 | `smd_{W}x{H}` | `smd_100x50` → 1.00 mm × 0.50 mm |
| 插件孔 | `th_{OD}d{ID}` | `th_100d60` → 外径 1.00 mm，孔径 0.60 mm |
| 过孔 | `via_{OD}d{ID}` | `via_030d015` → 外径 0.30 mm，孔径 0.15 mm |
| 非金属化孔 | `npth_{D}` | `npth_320` → 直径 3.20 mm |
| 定位/安装孔 | `mh_{D}` | `mh_320` → Mounting Hole 3.20 mm |

**注意：**
- Padstack Editor 24.1 保存 `.pad` 时会自动转换为小写文件名，因此库内 `.pad` 文件统一按小写命名和引用。
- 相同尺寸不同形状（方/圆/椭圆）必须在命名中体现，例如：
  - `smd_100x50r` → 矩形焊盘（Rectangular），默认不写 `r` 也认为是矩形
  - `smd_100x50c` → 圆形焊盘（Circle）
  - `smd_100x50ob` → 椭圆焊盘（Oblong）

### 5.3 Footprint Naming

示例：

```text
r0402_1005m
c0603_1608m
sot23_3
sop8_150mil
qfn32_5x5_p050
conn_2p_2p54_th
module_esp8685_wroom_05
```

建议：

- 公制尺寸后缀用 `m`，例如 `1005m`、`1608m`。
- 间距用 `p050` 表示 0.50 mm，`p254` 表示 2.54 mm。
- 插件可加 `th`，贴片可加 `smd`。

## 6. Padstack Rules

建立 `.pad` 时必须检查：

- 单位是否正确，建议统一使用 mm 或 mil。
- SMD pad 是否设置 Regular Pad。
- Soldermask 开窗是否合理。
- Pastemask 钢网开口是否合理。
- 插件孔是否区分 Plated / Non-plated。
- 插件孔是否设置 Begin Layer、Default Internal、End Layer。
- 电气孔是否有 Anti Pad 和 Thermal Relief。

## 7. Footprint Rules

一个 PCB footprint 至少包含：

- Pins，编号必须和原理图符号一致。
- `PACKAGE GEOMETRY / SILKSCREEN_TOP`
- `PACKAGE GEOMETRY / ASSEMBLY_TOP`
- `PACKAGE GEOMETRY / PLACE_BOUND_TOP`
- `REF DES / SILKSCREEN_TOP`
- `REF DES / ASSEMBLY_TOP`
- Pin 1 标识。
- 合理原点，常规 SMT 器件建议放在器件中心。

封装完成后保存并确认生成：

```text
xxx.dra
xxx.psm
```

## 8. Capture Symbol Rules

OrCAD Capture 符号必须填写关键属性：

```text
Value
PCB Footprint
Manufacturer
MPN
Description
Datasheet
Tolerance
Voltage
Package
```

`PCB Footprint` 填 `.psm` 文件名但不带后缀。

示例：

```text
封装文件：sot23_3.psm
PCB Footprint：sot23_3
```

### 8.1 OLB 分类规则

`04_capture_symbol` 目录按器件类型拆分 `.olb`，不要把所有符号都放进一个库文件。当前库文件分类如下：

| OLB | 放置内容 | 当前建议符号 / footprint |
|---|---|---|
| `passive.olb` | 电阻、电容、电感、晶振、滤波器、蜂鸣器等基础无源/简单器件 | `r` / `smr0402`、`smr0603`、`smr0805`、`smr1206`; `c` / `smc0402`、`smc0603`、`smc0805`、`smc1206`; `l` / `l2-2x2_5h1_2a`; `xtal_4p` / `xtal3225_4p`; `cmf_4p` / `cmf7060_4p`; `buzzer_2p` / `buz_smd_mlt9032_2p` |
| `discrete.olb` | 分立半导体，包括二极管、TVS/ESD、MOSFET、BJT | `b5819w` / `sod123`; `pesd0402v05` / `udfn1006_2_l10_w06_p070`; `wnm2306` / `sot23_3`; `gt3401` / `sot23_3`; `2sk3018` / `sot23_3`; `bc847` / `sot23_3` |
| `connector.olb` | FPC/FFC、线对板、排针排母等连接器 | `afc24_6p` / `fpc_afc24_6p_p050`; `afc24_30p` / `fpc_afc24_30p_p050`; `afc24_40p` / `fpc_afc24_40p_p050`; `ph20_wt_2p` 到 `ph20_wt_7p` / `conn_ph20_wt_2p` 到 `conn_ph20_wt_7p` |
| `ic_power.olb` | 电源管理、DC-DC、LED 驱动、电源/负载驱动 IC | `sy8088iaac` / `sot23_5`; `lp3320b6f` / `sot23_6` |
| `memory.olb` | Flash、EEPROM、RAM 等存储器 | `w25n01gvzeig` / `wson8_8x6_p127_ep325x405` |
| `module.olb` | Wi-Fi/BT/通信模组、电源模组等模块 | `wbr3` / `wbr3`; `bl_m8189fs6` / `bl_m8189fs6` |
| `soc.olb` | SoC、MCU、MPU、主控芯片 | D12x / D13x / D21x 系列，按实际封装填写 `PCB Footprint` |

### 8.2 Symbol 命名和属性

- Symbol 名称使用小写英文、数字、下划线，优先使用 MPN 或通用器件名，例如 `pesd0402v05`、`w25n01gvzeig`、`ph20_wt_4p`。
- 通用电阻/电容可以使用 `r`、`c` 作为符号名，通过 `Value` 和 `PCB Footprint` 区分具体阻值/容值和封装。
- 多引脚连接器符号名必须带 pin 数，例如 `ph20_wt_4p`、`afc24_40p`。
- `PCB Footprint` 必须填写 `.psm` 文件名但不带后缀，并保持小写。
- 一个 MPN 如果可能对应不同封装，应单独建符号或明确在 `Package` 属性中注明封装。

## 9. Device File Rules

如果使用第三方原理图工具或需要导出 "Allegro PCB Editor" 格式网表，必须提供 `.txt` 格式的 Device 文件，用于描述封装与焊接引脚之间的映射关系。

> **注意：** 如果全程使用 OrCAD Capture + Allegro 整合流程（Capture CIS 直接 Forward Annotation），通常不需要手动维护 Device 文件，Allegro 会自动生成。此规范主要面向混合工具链或需要手动控制 Device 映射的场景。

### 9.1 命名

Device 文件与 `.psm` 封装名保持一致，放在对应 `03_footprint` 子目录中：

```text
sot23_3.txt
qfn32_5x5_p050.txt
conn_2p_2p54_th.txt
```

### 9.2 文件格式

```text
PACKAGE: <psm_name>
CLASS: <device_class>
PINS: <pin_count>
PINLIST: <pin1> <pin2> ...
PINUSE: <SIGNAL|POWER|GROUND|UNSPEC>
```

**字段说明：**

| 字段 | 说明 |
|---|---|
| `PACKAGE` | 对应的 `.psm` 封装名，不带后缀 |
| `CLASS` | 器件类别，如 `IC`、`IO`、`DISCRETE` |
| `PINS` | 引脚总数 |
| `PINLIST` | 引脚编号列表，空格分隔，顺序与符号引脚一致 |
| `PINUSE` | 引脚用途类型 |

### 9.3 示例

**sot23_3.txt：**

```text
PACKAGE: sot23_3
CLASS: IC
PINS: 3
PINLIST: 1 2 3
PINUSE: SIGNAL
```

**conn_2p_2p54_th.txt：**

```text
PACKAGE: conn_2p_2p54_th
CLASS: IO
PINS: 2
PINLIST: 1 2
PINUSE: SIGNAL
```

### 9.4 存放位置

Device 文件与对应的 `.dra` / `.psm` 放在同一 `03_footprint` 子目录下。

```text
03_footprint\ic\sot\sot23_3.dra
03_footprint\ic\sot\sot23_3.psm
03_footprint\ic\sot\sot23_3.txt
```

## 10. 3D Model Rules

- 3D 文件放在 `05_3d_step`。
- 3D 文件名建议和 footprint 名称一致。
- 检查 3D 模型方向、高度、中心位置。
- 模组、连接器、大体积器件优先添加 3D。

示例：

```text
module_esp8685_wroom_05.step
sop8_150mil.step
```

## 11. Verification Checklist

每建一个新器件，必须做一次测试工程验证：

- 原理图可以正常放置该器件。
- `PCB Footprint` 属性正确。
- 导入 PCB 后能正常加载 footprint。
- Pin number 与 datasheet 对应。
- 焊盘尺寸与 datasheet 推荐封装一致。
- 丝印不压焊盘。
- Pin 1 标识清楚。
- Place bound 合理。
- DRC 无明显错误。
- 1:1 打印检查尺寸。
- Gerber 中阻焊、钢网、钻孔正确。
- 3D 模型方向和高度正确。

## 12. Release Rules

库文件发布到 `99_released` 前必须满足：

- 有 datasheet 或封装图纸依据。
- 通过测试工程验证。
- `.dra` 和 `.psm` 同时保留。
- 使用统一命名规则。
- 不覆盖已有稳定封装，必要时使用版本后缀。

版本后缀示例：

```text
qfn32_5x5_p050_v1
qfn32_5x5_p050_v2
```

## 13. Recommended Learning Order

建议按以下顺序练习建库：

1. `r0402_1005m`
2. `c0603_1608m`
3. `sot23_3`
4. `sop8_150mil`
5. `conn_2p_2p54_th`
6. `module_esp8685_wroom_05`

完成以上 6 类后，基本可以覆盖常见 PCB 建库流程。

## 14. Git Version Control

推荐使用 Git 管理库文件，确保每次变更可追溯、可回滚。

### 14.1 .gitignore

在库根目录 `D:\chr18\Documents\cadence\lib` 下创建 `.gitignore`：

```gitignore
# Cadence 日志与临时文件
*.log
*.log,*
*.jrl
*.jrl,*
*.tag
*.tag,*

# Cadence 备份文件
*.bak
*.sav
*.sav,*

# 自动生成的中间文件
*.geo
*.rep

# 原理图备份
*.DBK
*.OBK

# 操作系统临时文件
Thumbs.db
desktop.ini
.DS_Store
```

**注意：** `.pad`、`.dra`、`.psm`、`.olb`、`.step`/`.stp`、`.txt`（Device）文件**必须纳入版本控制**，不要写入 `.gitignore`。

### 14.2 分支策略

| 分支 | 用途 |
|---|---|
| `main` | 已审核发布的稳定库，仅从 `dev` 合并进入 |
| `dev` | 日常建库开发分支，所有新器件在此开发 |

推荐工作流程：

```text
dev  →  新建或修改器件  →  commit  →  通过测试工程验证  →  合并到 main  →  打 Tag
```

简单器件可直接在 `dev` 分支提交；复杂器件或多人协作时可创建 feature 分支：

```text
git checkout -b feature/qfn32_5x5_p050 dev
# 完成后合并回 dev
git checkout dev
git merge feature/qfn32_5x5_p050
git branch -d feature/qfn32_5x5_p050
```

### 14.3 版本发布与 Tag

稳定库发布到 `99_released` 后，在 `main` 分支打 Tag 记录版本：

```text
git tag -a v1.0.0 -m "初始库发布：包含 R/C/SOT/SOP/CONN/MODULE"
git tag -a v1.1.0 -m "新增 qfn32_5x5_p050"
```

Tag 命名建议使用语义化版本：`v{major}.{minor}.{patch}`

- `major`：库结构变更或大量封装重命名
- `minor`：新增器件封装
- `patch`：修复封装错误

### 14.4 Commit 规范

Commit message 使用以下格式：

```text
<类型>: <简短描述>

- 详细变更点（可选）
```

**类型示例：**

| 类型 | 说明 |
|---|---|
| `add` | 新增器件封装 |
| `fix` | 修复封装错误 |
| `update` | 更新已有封装 |
| `docs` | 规范文档更新 |
| `release` | 发布版本 |

**Commit 示例：**

```text
add: r0402_1005m 电阻封装

- 新建焊盘 smd_100x50
- 新建封装 r0402_1005m
- 通过测试工程验证
```

```text
fix: sop8_150mil Pin 1 标识方向修正
```

### 14.5 注意事项

1. **二进制文件冲突：** `.pad`、`.dra`、`.psm`、`.olb` 为二进制格式，Git 无法自动合并。两人同时编辑同一文件会导致冲突，建议：
   - 编辑前先 `git pull`
   - 口头沟通避免同时编辑同一器件
   - 复杂器件使用独立 feature 分支

2. **文件锁定（可选）：** 如果冲突频繁，可启用 Git LFS 文件锁定：
   ```text
   git lfs track "*.dra" "*.psm" "*.pad" "*.olb" --lockable
   ```

3. **不提交敏感信息：** 不要将公司内部未公开的 datasheet 放入版本库（放在 `01_datasheet` 目录但加入 `.gitignore` 的个人子目录）。
