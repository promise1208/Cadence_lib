# 2026-12-26 源图恢复与 43 项候选核对

接续 [225 项核对](CIS-225.md)。[当前 CIS 明细](../05_cis_database/reports/cis_audit.csv) 共 456 条，267 条 Verified，189 条 Pending，其中 37 条保留候选、152 条无候选。历史核对表按当时的状态保留。

## 源图恢复

1,475 个发布封装在工作库中均有同目录同名 DRA。[77 项恢复清单](../05_cis_database/reports/recovered_dra_77.csv) 标明原始和复编后的引脚数、重复脚及外框。源图来自 Allegro 16.6 临时板导出，原设计的编辑历史无法恢复。

- 51 个保留原 PSM。另 26 个旧 PSM 各有一个与正常引脚同坐标、同名焊盘、同角度、同边界的重复 0 号脚。移除该脚后重新编译并同步发布库。没有改变其他脚号。旧板更新前先在副本确认没有网络引用 0 号脚。
- 77 对 DRA 和复编 PSM 均通过 dbstat 版本门限和 dbdoctor 检查。隔离回读核对了 1,478 个保留焊盘，2,306 个图形或文字对象和 3,155 段路径。72 项的符号总边界数值有变化，明细见表。逐对象边界、文字、层和路径段比对一致。板级复用时仍须检查位号显示、装配间距及输出文件。
- rsl48_4p05x4p05 导出依赖 ths20x30x45x10.fsm。使用发布库中的该图形重新导出后，25 个遗漏焊盘均已恢复。保留 53500578、53500579 的旧 STEP 属性，未新增模型或映射。

[另外 257 份 DRA](../05_cis_database/reports/dra_without_psm_257.csv) 没有同目录同名 PSM。用 axlDesignType 读取副本得到 110 个机械符号、85 个形状、28 个格式、24 个热焊盘图形、9 个 PACKAGE 和 1 个未标明子类型的符号。9 个 PACKAGE 中含空图、自动保存文件和未确认用途的图纸，未直接发布。

## 新增关联

[43 项逐件记录](../05_cis_database/reports/cis_candidates_43.csv) 中符号与候选的脚号集合都相符。结合嘉立创记录中的订货号、TI 引脚表、封装外形和本库的铜层、阻焊和钢网数据，限定以下 6 个版本。CIS 保留旧 Value，在 Description 中写入适用订货号。生成采购 BOM 时须带上该后缀。

| 订货号与资料 | 通用封装 | 适用图纸 |
|---|---|---|
| [LM2903DR](https://www.ti.com/lit/ds/symlink/lm2903.pdf)、[MC33063AD](https://www.ti.com/lit/ds/symlink/mc33063a.pdf)、[TLV9152IDR](https://www.ti.com/lit/ds/symlink/tlv9152.pdf) | soic8_p127 | D0008A |
| [SN74AUP1G125DCKR](https://www.ti.com/lit/ds/symlink/sn74aup1g125.pdf) | sc70_5 | DCK0005A |
| [SN74LVC2G00DCUR](https://www.ti.com/lit/ds/symlink/sn74lvc2g00.pdf) | vssop8_p050 | DCU0008A |
| [TXS0108EPWR](https://www.ti.com/lit/ds/symlink/txs0108e.pdf) | tssop20_p065 | PW0020A |

selflib 的 TLV9152 第 7 脚由 OU2 修正为 OUT2。重新读取该库的 124 个 CIS 符号，仅此标签改变。上述 6 项复用现有焊盘，具体尺寸见表。尚未验证整板导入、钢网工艺和实物装配。

## 与 Git 基线的差异

当前工作区包含两轮未提交的变动。相对 95b3717，cis_parts.csv 共改 36 条，逐项对应上轮 30 条和本轮 6 条。cis_audit.csv 另有 41 条只改备注，3 条移除候选并更新备注。unmatched.csv 上轮新增 22 条 Deferred，本轮更新 73 条恢复状态，其余 4 个恢复项保留 NoConfirmedMatch。

longhorn1、sch-library、sch2-library 和 selflib 的上轮变更见 [225 项核对](CIS-225.md)。本轮仅在 selflib 上更正 TLV9152 的标签。工作库和发布库同步更新。
