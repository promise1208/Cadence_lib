# AGENTS.md — Cadence 16.6 CIS 库维护规范

本文件约束后续维护本仓库的所有 AI Agent。操作本仓库前请先阅读 [.agents/skills/cadence-166-cis-library/SKILL.md](.agents/skills/cadence-166-cis-library/SKILL.md)。

## 1. 强约束红线（不可豁免）

1. **Cadence 16.6 版本红线**：本仓库严格面向 **SPB 16.6**。任何新增或修改的 `.pad` / `.dra` / `.psm` 提交前必须通过 `D:\Cadence\SPB_16.6\tools\pcb\bin\dbstat.exe` 检查，数据库版本必须 `<= 16.6`，严禁混入 17.2 / 17.4 / 22.1 / 24.1 二进制文件。
2. **禁止直接重命名 `.psm`**：Allegro `.psm` 文件内部嵌有封装符号名，禁止使用 `Rename-Item` / `mv` 直接改名。必须通过 `05_cis_database/scripts/Invoke-FootprintStandardRename.ps1` 调用 `allegro.exe -product Allegro_PCB_Design_GXL -nographic` 执行 `axlCompileSymbol(?symbol "<path>" ?type "package" ?silent t)` 从 `.dra` 重编译。
3. **Allegro 16.6 命令行参数要点**：
   - 本机无默认授权时必须显式传入 `-product Allegro_PCB_Design_GXL`；
   - `axlOpenDesign` 在 16.6 中**不支持** `?noShow t` 关键字；
   - `axlCompileSymbol` 在 16.6 中必须传入 `?type "package"`；
   - `allegro.exe` 会向 `stderr` 输出版本横幅，PowerShell 调用时须临时设 `$ErrorActionPreference = 'Continue'` 避免被误判为终止异常。
4. **32 位 ODBC 约束**：Access `.mdb`（`Microsoft Access Driver (*.mdb)` / `Jet 4.0`）仅支持 32 位进程。重建或查询 `DSN=CadenceParts1660` 必须通过 `New-CisDatabase.ps1` 或 `C:\Windows\SysWOW64\WindowsPowerShell\v1.0\powershell.exe`。
5. **删除保护**：清理废弃或被替代文件时，在 Windows 下优先送入回收站（`Microsoft.VisualBasic.FileIO.FileSystem::DeleteFile(..., 'OnlyErrorDialogs', 'SendToRecycleBin')`），不要盲目永久删除。
6. **禁止提交垃圾与锁文件**：`.log`、`.jrl`、`.bak`、`.ldb`、`.sav`、`.tag`、`.obk`、`.dbk` 及 `dsn-backups/` 不得入库（已写入 `.gitignore`）。
7. **不要锁死 `cadence_parts.mdb`**：执行 `New-CisDatabase.ps1` 前确认 `Capture.exe` 未占用数据库（无 `cadence_parts.ldb`）。

## 2. 命名与分类规则

- **字符与长度**：`.pad`、`.dra`、`.psm`、`.olb` 文件名统一小写 `[a-z0-9_]`，不含空格、中文和特殊符号，基名长度 `<= 31` 字符。
- **工作区与发布区 1:1 同步**：
  - `02_padstack/<type>/*.pad` ↔ `06_released/pad/*.pad`
  - `03_footprint/<cat>/*.psm` ↔ `06_released/psm/*.psm`
  - `04_capture_symbol/*.olb` ↔ `06_released/olb/*.olb`
- **常用封装命名**：
  - 电容/电阻/电感：`c0402`/`c0603`/`c0805`/`c1206`、`r0402`/`r0603`/`r0805`/`r1206`、`l0402`/`l0603`/`l0805`；非标准片式按 `<r|c|l|d>_<W>x<H>_<smd|th>`。
  - QFN/DFN/BGA/LGA/QFP：`<pkg><pins>_<W>x<H>_p<pitch100>[_ep]`（小数点用 `p`，单位 `mm`）。
  - SOIC/SOP/DIP：`<pkg><pins>_p<pitch100>[_ep|_w]`；SOT：`sot23_3`/`sot23_5`/`sot23_6`/`sot223` 或 `sot_<pins>p_<W>x<H>`。
  - 连接器：`conn_[hint_]<pins>p[_p<pitch100>]_<smd|th|mixed>`。
- **CIS 入库准则**：
  - 11 张表固定为：`resistor`, `capacitor`, `inductor`, `diode`, `transistor`, `ic`, `connector`, `crystal_oscillator`, `switch`, `module`, `mechanical`。
  - `resistor` / `capacitor` / `inductor` 只保留通用封装级符号，不入库具体阻值/容值/感值细分项（如 `R0603-10K`、`C0603-100nF`、`C10X10-220uF/50V`）。
  - 同一 `(Category, logical PartName)` 在 `cis_parts.csv` 中必须唯一。
  - `Status = Verified` 时 `Allegro PCB Footprint` 必须存在于 `06_released/psm/`；`Status = Pending` 允许为空。

## 3. 提交前必跑验收

每次新增/修改/删除焊盘、封装、符号或 CIS 记录后，提交 Git 前必须执行并通过：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\05_cis_database\scripts\Test-LibraryHealth.ps1"
```

若改动涉及 `02_padstack` 或 `03_footprint` 目录结构，同时运行：

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\01_rules\Update-CadenceLibraryPath.ps1"
```

## 4. Commit 规范

- `feat:` 新增器件/封装/焊盘或工具
- `fix:` 修复封装尺寸、分类错误或悬空引用
- `chore:` 整理去重、配置或报告更新
- `docs:` 文档或 Skill 更新
