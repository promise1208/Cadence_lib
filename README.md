# Cadence SPB 16.6 个人 CIS 元器件库与封装库

本仓库是面向 **Cadence SPB 16.6**（OrCAD Capture CIS 16.6 + Allegro PCB Editor 16.6）的个人受控元器件库与封装库，采用标准化 `01_rules` ~ `06_released` 分层结构、全小写统一命名规范以及可自动化维护的 32 位 Access `.mdb` / `.dbc` / ODBC CIS 数据库。

[FOC 公共器件](01_rules/FOC-CIS.md) · [新增器件表](05_cis_database/reports/foc_public_import.csv) · [封装优化与旧名迁移](01_rules/Package-Quality.md) · [活动 CIS 与停用记录](01_rules/CIS-Active.md) · [源图恢复和 43 项核对](01_rules/CIS-43.md) · [上轮符号与封装变动](01_rules/CIS-225.md) · [CIS 与封装验收说明](01_rules/CIS-Footprint-Audit.md) · [逐件核对表](05_cis_database/reports/cis_audit.csv) · [27 项修复记录](05_cis_database/reports/footprint_repairs_27.csv) · [295 项检索结果](05_cis_database/reports/cis_lookup_295.csv)

## 更新既有项目时请注意

[P0 修订说明](01_rules/P0-Review.md) 涵盖 25 项装配核查。SIM5320 的活动 CIS 记录已切换为 80 脚版，51 为 GPIO1，52 为 GPIO41。旧版 conn_sim_83p_p100_smd 仅供检查历史工程，禁止用于新板。AD9694、PMA2 和 AXK 等封装有铜面或开窗变化。请在工程副本中更新缓存，复核网表、板边和 CAM。

[三款独立封装与选型限制](01_rules/FOC-CIS.md#按采购料号区分封装) 包括讯普三针侧插、首韩八针侧插和星坤四焊脚按键。保留原 302 条 CIS 关联。

## 当前资产概览

| 资产类型 | 数量 | 说明 |
|---|---:|---|
| 焊盘（`.pad`） | **2,601** | `mechanical` (99) / `smd` (958) / `through_hole` (1,442) / `via` (102)，全部 `<= 16.6` |
| [3D 模型](05_3d_step/README.md) | **309** | 470 个封装已绑定 STEP，覆盖 302/302 条活动器件，其中 12 条仅供布局占位。[25 项复核中有 14 项仍待实物确认](05_3d_step/cis_pending_20261229.csv)，见 [映射清单](05_3d_step/mapping.csv) 和 [更名对照](05_3d_step/rename.csv) |
| PCB 封装（`.psm`） | **1,483** | 按 12 大类归档，均有同目录同名 DRA，全部通过隔离实载检查，全部 `<= 16.6` |
| 原理图库（`.olb`） | **30** | 小写规范化命名，工作区与 `06_released/olb` 1:1 一致 |
| CIS 数据库记录 | **302** | 11 张表（`Verified=302`, `Pending=0`），无悬空封装引用、无重复项 |

### CIS 11 张表分布

| 表名 | 总数 | Verified | Pending |
|---|---:|---:|---:|
| `resistor` | 9 | 9 | 0 |
| `capacitor` | 10 | 10 | 0 |
| `inductor` | 8 | 8 | 0 |
| `diode` | 25 | 25 | 0 |
| `transistor` | 11 | 11 | 0 |
| `ic` | 194 | 194 | 0 |
| `connector` | 33 | 33 | 0 |
| `crystal_oscillator` | 4 | 4 | 0 |
| `switch` | 3 | 3 | 0 |
| `module` | 4 | 4 | 0 |
| `mechanical` | 1 | 1 | 0 |

## 目录结构

```text
Cadence_lib/
├── 01_rules/                         # 库规范与 PADPATH/PSMPATH 更新脚本
│   ├── Cadence_Library_Rules.md
│   ├── Update-CadenceLibraryPath.ps1
│   └── Update-CadenceLibraryPath.bat
├── 02_padstack/                      # .pad 焊盘分类工作库
│   ├── mechanical/
│   ├── smd/
│   ├── through_hole/
│   └── via/
├── 03_footprint/                     # .dra / .psm 封装分类工作库
│   ├── capacitor/                    # 95 .psm
│   ├── connector/                    # 502 .psm
│   ├── crystal_oscillator/           # 37 .psm
│   ├── diode/                        # 41 .psm
│   ├── fuse/                         # 1 .psm
│   ├── ic/                           # bga/dfn/dip/lga/other/qfn/qfp/soic/sop/sot
│   ├── inductor/                     # 30 .psm
│   ├── mechanical/                   # 124 .psm
│   ├── module/                       # 48 .psm
│   ├── resistor/                     # 22 .psm
│   ├── switch/                       # 20 .psm
│   └── transistor/                   # 3 .psm
├── 04_capture_symbol/                # .olb 原理图符号工作库（30 个）
├── 05_3d_step/                       # STEP、映射、更名及待核清单
├── 05_cis_database/                  # CIS 数据库、脚本、工具模板、报告
│   ├── config/library-config.psd1
│   ├── generated/                    # cadence_parts.mdb / .dbc / cis_parts.csv
│   ├── modules/CisDatabase.psm1
│   ├── reports/                      # 去重、重分类、几何命名与清理审计 CSV
│   ├── scripts/
│   │   ├── New-CisDatabase.ps1
│   │   ├── Update-OrCadCaptureConfiguration.ps1
│   │   ├── Invoke-FootprintStandardRename.ps1
│   │   └── Test-LibraryHealth.ps1
│   ├── templates/
│   └── tools/
│       ├── enumerate_olb.tcl
│       └── New-FootprintTemplate.il
├── 06_released/                      # 扁平发布副本（供 Cadence 运行时加载）
│   ├── pad/                          # 2,601 .pad
│   ├── psm/                          # 1,483 .psm
│   └── olb/                          # 30 .olb
├── .agents/skills/
│   └── cadence-166-cis-library/      # Agent 维护与手册建库 Skill
│       └── SKILL.md
├── AGENTS.md                         # AI Agent 维护强约束规范
└── README.md
```

## 新机器快速部署

假设将本仓库克隆到 `D:\chr18\Documents\cadence\lib`（如路径不同，请替换参数）：

```powershell
# 1. 更新 Allegro PCB Editor 16.6 的 PADPATH / PSMPATH / STEPPATH（自动备份原 env）
powershell -NoProfile -ExecutionPolicy Bypass -File ".\01_rules\Update-CadenceLibraryPath.ps1" `
  -LibraryRoot "$PWD" -EnvFile "D:\Cadence\SPB_Data\pcbenv\env"

# 2. 注册并校验 32 位 ODBC DSN（CadenceParts1660）并重建 .mdb / .dbc
# 注意：请先关闭正在运行的 OrCAD Capture CIS
powershell -NoProfile -ExecutionPolicy Bypass -File ".\05_cis_database\scripts\New-CisDatabase.ps1" `
  -ManifestPath "$PWD\05_cis_database\generated\cis_parts.csv" `
  -OutputDirectory "$PWD\05_cis_database\generated" -RegisterDsn

# 3. 更新 OrCAD Capture 16.6 的 Capture.ini（自动备份）
powershell -NoProfile -ExecutionPolicy Bypass -File ".\05_cis_database\scripts\Update-OrCadCaptureConfiguration.ps1" `
  -CaptureIni "D:\Cadence\SPB_Data\cdssetup\OrCAD_Capture\16.6.0\Capture.ini" `
  -DbcPath "$PWD\05_cis_database\generated\cadence_parts.dbc" `
  -OlbDirectory "$PWD\06_released\olb" `
  -PsmDirectory "$PWD\06_released\psm"

# 4. 运行全库健康体检
powershell -NoProfile -ExecutionPolicy Bypass -File ".\05_cis_database\scripts\Test-LibraryHealth.ps1"
```

重启 OrCAD Capture CIS 16.6 与 Allegro PCB Editor 16.6 后，按 `Z`（`Place -> Database Part`）即可浏览全部 11 张 CIS 表。

## 依据数据手册新增器件（Agent 协作）

本仓库配套了 [AGENTS.md](AGENTS.md) 与 [cadence-166-cis-library Skill](.agents/skills/cadence-166-cis-library/SKILL.md)。把器件 PDF 数据手册交给 Agent 后，会按以下标准流水线自动完成建库与验证：

1. 提取 Pinout 引脚表、封装机械尺寸图与推荐焊盘尺寸（Land Pattern）；
2. 生成原生 16.6 `.pad`（`02_padstack/` + `06_released/pad/`）；
3. 基于 [New-FootprintTemplate.il](05_cis_database/tools/New-FootprintTemplate.il) 调用 `allegro.exe -product Allegro_PCB_Design_GXL -nographic` 自动生成 `.dra` 并执行 `axlCompileSymbol(?type "package" ?silent t)` 编译 `.psm`（`03_footprint/` + `06_released/psm/`）；
4. 创建/更新 OrCAD Capture `.olb` 符号并填好 `PCB Footprint` 属性（`04_capture_symbol/` + `06_released/olb/`）；
5. 更新 `05_cis_database/generated/cis_parts.csv`，重建 `.mdb`/`.dbc`/ODBC 并跑通 `Test-LibraryHealth.ps1`。

## 版本与质量门禁

- **数据库版本红线**：所有 `.pad` / `.dra` / `.psm` 必须满足 `dbstat.exe <= 16.6`（严禁混入 17.2/24.1 等高版本二进制文件）。
- **命名规范**：全小写 `[a-z0-9_]`、长度 `<= 31` 字符、无中文与空格。
- **重命名铁律**：严禁直接用文件管理器改名 `.psm`，必须通过 `Invoke-FootprintStandardRename.ps1` 用 Allegro 16.6 重新编译。
- **阻容感去冗余**：CIS `resistor` / `capacitor` / `inductor` 表仅保留通用封装级符号，不入库具体阻值/容值/感值细分项。

## 常用脚本一览

| 脚本 | 用途 |
|---|---|
| `01_rules/Update-CadenceLibraryPath.ps1` | 自动扫描并更新 `pcbenv/env` 的 `padpath` / `psmpath` |
| `05_cis_database/scripts/New-CisDatabase.ps1` | 从 `cis_parts.csv` 重建 `cadence_parts.mdb` / `.dbc` 并注册校验 32 位 ODBC |
| `05_cis_database/scripts/Update-OrCadCaptureConfiguration.ps1` | 配置 `Capture.ini` 的 CIS `.dbc`、`.olb`、`.psm` 路径 |
| `05_cis_database/scripts/Invoke-FootprintStandardRename.ps1` | 基于 CSV 对照表通过 Allegro 16.6 SKILL 批量重编译改名（支持 `-DryRun` / `-Execute`） |
| `05_cis_database/scripts/Test-LibraryHealth.ps1` | 一键全库健康检查（结构、垃圾文件、1:1 一致性、`dbstat <= 16.6`、32 位 ODBC） |
| `05_cis_database/tools/New-FootprintTemplate.il` | Allegro 16.6 SKILL 参数化建封装与自动编译模板 |
| `05_cis_database/tools/enumerate_olb.tcl` | OrCAD Capture TCL 枚举 `.olb` 符号与属性 |
