# CIS 和通用封装核对记录

2026-12-26，SPB 16.6。检索器件时用 CIS 的型号和 Part Number，布板时用通用 PCB Footprint。旧工程先复制备份，按[更名对照](../05_3d_step/rename.csv)更新封装引用。此次没有改动任何已有工程或 PCB 的规则。

## 当前版本

见[封装优化与旧名迁移](Package-Quality.md)和[活动 CIS 与停用记录](CIS-Active.md)。[FOC 器件入库](FOC-CIS.md)后有 1,479 个发布封装和 302 条活动记录，均已关联封装。上轮见[源图恢复和 43 项核对](CIS-43.md)。历史记录见[225 项核对](CIS-225.md)和[焊盘修复与 CIS 匹配](Pad-CIS-Update.md)。

## 707a8c6 基线核对结果

| 检查 | 结果 |
|---|---|
| Capture CIS | 11 张表，456 条记录。161 条 Verified，295 条 Pending |
| 关联变动 | 原 70 条中保留 48 条，同步更名 19 条，撤下 3 条。新关联 94 条 |
| PCB 库 | 1,422 个 PSM 中 1,395 个在测试板上成功加载，27 个失败。已关联记录均可加载 |
| 三维库 | 180 份独立 STEP，覆盖 301 个封装、115 条 CIS 记录 |
| 原理图 | 更新 selflib.olb 中 7 个符号的物理编号。同步 3 个 OLB 内的 6 处默认封装属性 |
| 运行环境 | 32 位 ODBC 对比全部 456 行、每行 8 个字段，差异 0。工作区与发布区 PAD、PSM、OLB 逐文件一致 |

[逐件核对表](../05_cis_database/reports/cis_audit.csv) 中 Candidate 仅供核实。空白的 PCB Footprint 保留 Pending。Verified 表示已有封装依据、编号匹配且能实际加载。仍需按采购料核对电气功能、封装公差、焊膏设计、装配方向及生产工艺。多单元器件用整个 Package 的引脚编号并集统计。DB25 和 BPRV2125AM 的附加固定孔不作信号脚。SMP 的符号有 14 脚，旧封装只有 2 脚。QH8193 的第 5 脚用途未定。HOLE72 的盲埋孔层对无法在测试板上加载。这三条旧映射留在审计表，已从活动 CIS 撤下。

## 命名和复用

- 保留 c0402、r0603、l0805 等常用短名。lqfp144_20x20_p050 表示本体 20 × 20 mm、144 引脚、0.50 mm 间距。
- qfn24_4x4_p050_ep 中的 24 只计外围引脚。独立编号的散热焊盘通常使总数达到 25。后缀 v2、v3 等区分焊盘、原点或图层版本，不能仅靠名称互换。尚未确认的历史名称仍保留原样。
- 本轮更名 130 个，新增 12 个通用封装。2 个从原发布 PSM 恢复源图，移除与 9 号焊盘完全重叠的 0 号引脚。29 个原封装修复了同名焊盘冲突。11 个旧连接器通过临时板重新导出，清理非法层定义，其中 1 个清除重叠丝印。已核对全部引脚位置与编号。
- 新建 QFN68、QFN88 的铜间距为 0.10 mm，源图 TOP 层 SMD 引脚间距规则设为 0.10 mm。板厂和目标 PCB 若要求更大间距，应暂停使用。其他板级设计规则未修改。新的 KiCad 参考封装使用原始坐标与尺寸，圆角矩形按矩形实现，BGA 使用圆形焊盘，散热盘钢网按源文件分窗。没有预置板级散热过孔。焊盘阻焊扩展需按工厂要求确认。
- TF 卡、接插件和宽窄体 IC 请同时检查实际方向与机械图。部分旧件本体尺寸、散热盘尺寸和后缀仍缺证据，清单中已标记待核项。历史报告保留迁移前的名称。

## 标号变动和已有设计

| 符号 | 修改 |
|---|---|
| 74LVC1G14W5-7、74LVC1G17W5-7 | VCC 改为 5，输出改为 4 |
| LM321、TLV3201AIDBVR、TLV74311PDBVR、TPS60403 | 原误标的 6 改为 5 |
| TPS7A9401DSCR | 未编号的 POWERPAD 改为 11，匹配 WSON10 的独立散热焊盘 |

旧原理图会缓存旧定义。刷新前后应对比网表，尤其检查电源、输出、飞跨电容和裸露焊盘接地。不要直接将新版库批量刷新到已投产板。

## 复验

在库根目录运行以下命令。第二项实际使用 Allegro 授权，在独立临时板上加载所有 PSM，遇到 Verified 对应加载失败或 STEP 回读不一致时返回错误。本次进程只使用 06_released 下的焊盘和封装，并将 STEPPATH 指向 05_3d_step。未列入失败清单的新增失败会触发错误。已知失败单独警告，使用 -Strict 可让任何加载失败都返回错误。可选的 ReportPath 指向本机导出 CSV。此测试未在 Capture GUI 内逐条放置元件。

```powershell
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\05_cis_database\scripts\Test-LibraryHealth.ps1
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\01_rules\Test-CisFootprints.ps1 -Strict
```

[原 27 项修复记录](../05_cis_database/reports/footprint_repairs_27.csv)记录历史依赖。当前加载失败清单为空。失败可能与模板叠层、特定层对或历史库中的焊盘和 Flash 有关。已从源图恢复 105 个 SSM（含上轮 17 个）和 24 个 FSM，并从本机 SPB 16.6 自带符号目录补齐 ab00.fsm、ab85.fsm，仅用于本地库。对外分发前需核对供应商授权。未找到原始资料的热焊盘没有用普通圆形焊盘替代。

## 参考依据

- 五脚逻辑器件参照 [74LVC1G14](https://www.diodes.com/datasheet/download/74LVC1G14.pdf) 和 [74LVC1G17](https://www.diodes.com/datasheet/download/74LVC1G17.pdf) 的 SOT25 引脚图。
- TI 器件按 [LM321](https://www.ti.com/lit/ds/symlink/lm321.pdf)、[TLV3201](https://www.ti.com/lit/ds/symlink/tlv3201.pdf)、[TLV743P](https://www.ti.com/lit/ds/symlink/tlv743p.pdf)、[TPS60403](https://www.ti.com/lit/ds/symlink/tps60403.pdf) 和 [TPS7A94](https://www.ti.com/lit/ds/symlink/tps7a94.pdf) 核对。11 是库内独立散热焊盘编号。
- 四边封装参照 [STM32F103ZE](https://estore.st.com/en/stm32f103zet6-cpn.html)、[STM32F407](https://www.st.com/resource/en/datasheet/DM00037051.pdf)、[ArtInChip D13x](https://aicdoc.artinchip.com/out/marketing/D13x%20Brief.pdf) 和 [TPS7A47](https://www.ti.com/lit/ds/symlink/tps7a47.pdf)。
- PH20 WT 四位连接器的几何和固定脚编号参考 [baotouyu/Library 的 PH20 源文件](https://github.com/baotouyu/Library/blob/45ade92ee79dd76dd64e5d5e816f6c100dad3f74/PCB/source/conn_ph20_wt/generate_conn_ph20_wt_16_6.il)。其他位数尚未外推。
- 机械模型的文件路径和校验值见 [STEP 清单](../05_3d_step/mapping.csv)。新增 11 个封装的几何基于 KiCad 10.0 同名官方焊盘库，按 [KiCad 库许可](https://www.kicad.org/libraries/license/) 保留署名和许可信息。
