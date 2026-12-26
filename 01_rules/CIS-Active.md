# 2026-12-26 活动 CIS 选型库

Capture CIS 的 CadenceParts1660 使用 [cis_parts.csv](../05_cis_database/generated/cis_parts.csv) 对应的 32 位 Access 数据库。日常选型使用 CIS Explorer。直接浏览 OLB 仍能看到旧项目符号。为兼容旧原理图和 PCB，未从共享 OLB 或 PSM 中批量删除符号。

| 上轮状态 | 本次保留或补齐 | 本次停用 |
|---|---:|---:|
| Verified 267 条 | 247 | 20 |
| Pending 189 条 | 28 | 161 |
| 共 456 条 | 275 | 181 |

活动库 11 张表均有数据。Pending 为零表示未完成核实的条目已退出选型表。停用原因包括激光雷达专用光电及射频件、内部料号、无完整后缀、重复符号、脚号不符和试制未通过。部分记录仍可查到商品资料，尚无足够证据确认具体变体。未对全部 181 条逐件完成公开资料检索。

- [当前核对表](../05_cis_database/reports/cis_audit.csv) 与活动清单按 Part Number 一一对应。此前的 295、225、43 项表保留为历史快照。
- [新增 28 项关联](../05_cis_database/reports/cis_qualified.csv) 列出订货范围、封装和资料来源。新建 15 项，复用 13 项。通用名使用前核对 Description 中的订货号和规格。排针和 IDC 选用直立 2.54 mm 双排、1 mm 孔，测试点为 2 mm 焊盘、1 mm 孔。按本机 KiCad 10.0 库尺寸建立，IDC 1 脚使用方焊盘。
- [停用原因](../05_cis_database/reports/inactive_review.csv) 和 [原始记录](../05_cis_database/reports/inactive_parts.csv) 仅供追溯，未装入 MDB。旧工程需要时按 Part Number 找回原记录，重新核实脚序与焊盘后再加入活动清单。旧的 Verified 状态仅反映移出前的状态。

## 本轮封装注意事项

- [XTR111](https://www.ti.com/lit/ds/symlink/xtr111.pdf#page=34) 限 DGQ0010D。11 接 GND，铜面 2.20 × 3.10 mm，阻焊及钢网开口 1.83 × 1.89 mm，钢网按 0.125 mm。热过孔由板级设计处理。
- [SS14HE](https://www.onsemi.com/download/data-sheet/pdf/ss13he-d.pdf#page=5) 按 477AD 不对称焊盘，1 为阴极。[SS34](https://datasheet.ersaelectronics.com/static/datasheets/mdd/mdd-ss34.pdf#page=3) 采用 NextGen SMASS340000S34 数据，不套用其他同名封装。
- [VRB2409YMD-6WR3](https://www.mornsun-power.com/public/uploads/pdf/VRB_YMD-6WR3.pdf#page=5) 按单路版取消符号的 4 号空脚，将 5 改为 0V。[VRB4805ZP-6WR3](https://www.mornsun-power.com/public/uploads/pdf/VRB_ZP-6WR3.pdf#page=6) 的 11 须悬空。两者均按顶视图布孔。KBU610 限所列 Suntan 图纸，正极在 1，负极在 4，按最大 1.3 mm 引线选 1.5 mm 孔。旧工程在副本中刷新缓存并复核网表和装配方向。

## 验收范围

本轮新增 15 对 DRA/PSM 和 4 个 PAD，通过版本及 dbdoctor 检查，新增封装编译 DRC 为零。回读 197 个焊盘的位置、尺寸、孔径、阻焊和钢网。全部 1,490 个发布封装可隔离加载。275 条活动记录中，274 条符号与封装脚号集合完全相同，DB25 另有 26、27 两个固定位置。无符号脚号缺失。32 位 ODBC 逐字段回读 2,200 项与清单一致。未做逐件实物装配、整板网表导入和量产验收。301 个 STEP 关联保持原状。
