# 焊盘修复与 CIS 匹配

本轮基线为 [707a8c6](https://github.com/promise1208/Cadence_lib/commit/707a8c6761f82bb837042c933a67148119afb765)。更换旧工程的库之前，先在副本里刷新设计缓存和封装，再比较网表、孔表、负片电源层、阻焊、钢网和装配方向。本次没有改动现有 PCB 或原理图工程。

## 核对结果

| 检查 | 结果 |
|---|---|
| [27 个原加载失败项](../05_cis_database/reports/footprint_repairs_27.csv) | 27 个均可加载，6 个从源图重新编译，其余补齐库依赖 |
| [295 个原 Pending 器件](../05_cis_database/reports/cis_lookup_295.csv) | 70 条新关联，225 条保留待核，待核中 61 条列出候选 |
| [CIS 总表](../05_cis_database/reports/cis_audit.csv) | 11 表 456 条，231 条 Verified，225 条 Pending。32 位 ODBC 与 CSV 的 8 个字段逐行一致 |
| 发布库 | 2,540 个 PAD、1,453 个 PSM、30 个 OLB，工作区和发布区逐文件一致 |
| SPB 16.6 | 严格隔离加载 1,453/1,453，已关联记录的电气脚号集与实际封装相符。DB25 和 BPRV2125AM 排除附加安装孔 |
| 三维库 | 保留 180 份模型和原 301 条绑定。新增 31 个封装仅加入未绑定清单 |

## 使用检索表

按 PartNumber 定位记录。Source 列记录选中的嘉立创料号、KiCad 封装名、原厂封装代码或历史库名。新建 31 个通用封装。20 个参考嘉立创几何，10 个参考本机 KiCad 10.0 官方库，1 个依据三星球位图与现有球阵列重建。29 条使用专门新建的封装，41 条使用可复用的封装。SS34、SS14HE 的新封装只作为候选。一个零件可有多种订货后缀，装配时请核对选定版本。

检索过程逐项使用本机 KiCad 符号、封装索引和嘉立创目录。表中的 JLCModel、JLCSpec 及 KiCadSymbol 也包含文本搜索的近似结果，空白表示没有保留可靠的检索线索。EasyEDA 详细几何接口在返回 28 份数据后限制了请求。没有完整几何的器件按原厂封装资料及既有库交叉比对。仅有脚数相同、方向或具体型号无法确认的器件保留 Pending。Candidate 不会写入活动 PCB Footprint 字段。

Verified 表示已经选定封装、编号一致并实测可加载。尚未逐个在 Capture GUI 放置，没有完成每种物料的原厂推荐焊盘公差、热设计、原理图网络功能或板厂 DFM 验收。特别注意 RF 和 QFN 的裸露焊盘尺寸、钢网覆盖率与地过孔。新建封装将部分圆角矩形按矩形实现，按间距设置阻焊扩展。未提供钢网分窗的较大散热焊盘按分窗方案处理。装配外框由参考图和焊盘边界生成，不能用于精密干涉检查。

## 使用限制

- 2 号旧封装缺失的 2AQ 参照另一端的孔径和外径制作方形 1 脚，需用实物核实。82400163 的 R340_400 使用库内 3.40 × 4.00 mm 几何重建。
- 14 个 Flash 文件按原 padstack 引用名和尺寸生成，含两种命名分隔符。采用四辐条负片避空图形，公制名称未给辐条宽度时按同库相近结构取 0.40 mm。请对照板厂规则检查负片 Gerber。
- mech_10p_2p9x2p2_2l_th 为单独命名的两层试版。原 2、7、8 号孔为 TOP 到 GND2 的盲孔。试版外围九孔统一为 0.30 mm 钻孔、0.54 mm 焊盘的通孔。原多层设计须保留原层对，不能直接套用试版。HOLE72 仍为 Pending。
- RJ45 的 BO1、BO2 按定位孔处理。SFP 的 62 mil 安装位按 NPTH 处理，修整重复丝印、去除指定 INNER1/INNER2 的重复圆形铜图，保留顶底图形。需要屏蔽接地或原内层铜图时须核实原设计。
- PEX 继续使用 324 个扇出过孔。QFN49 保留源图散热焊盘中心偏移，增加独立 4.05 mm 方焊盘和 3×3 钢网窗口。KF2 反导后删除与 2 号同位的 0 号脚，复编为 conn_kf_2p_p500_th。原图与已发布名称可在修复表中对照。
- IDC26_2.54 和 PS2801 按原数字标签补齐空缺的物理脚号。IDC26_2.54 选立式，IDC26-2.54-90 选卧式。更新旧原理图缓存前后应比较连接。B560C、SK56B 使用 1 号阳极、2 号阴极的专用变体，丝印短线指示阴极。

## 复验和来源

在仓库根目录运行以下命令。第二项需要 Allegro 16.6 授权。加载错误清单已清空，原异常记录保存在修复表。

```powershell
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\05_cis_database\scripts\Test-LibraryHealth.ps1
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\01_rules\Test-CisFootprints.ps1 -Strict
```

封装资料可通过 [KiCad 官方库](https://www.kicad.org/libraries/) 和 [嘉立创元件目录](https://jlcpcb.com/parts) 按表内标识复核。基于 KiCad 的封装按 [KiCad 库许可](https://www.kicad.org/libraries/license/) 保留署名及许可说明。参考的原厂和目录资料包括 [AM335x ZCZ](https://www.ti.com/lit/ds/symlink/am3358.pdf)、[PS2801-1](https://www.renesas.com/en/products/ps2801-1)、[USB2514BI](https://jlcpcb.com/partdetail/MicrochipTech-USB2514BIAEZG/C633339)、[RTL8305NB](https://jlcpcb.com/partdetail/RealtekSemicon-RTL8305NBCG/C52146)、[F2258](https://jlcpcb.com/partdetail/Renesas-F2258NLGK8/C1511899) 和 [MAX2659](https://www.analog.com/en/products/MAX2659.html)。

## 复核差异

- [LFCN-722+ 原厂资料](https://www.minicircuits.com/MCLStore/dashboardPdf?model=LFCN-722%2B)标注 FV1206-4。按 KiCad 的 Filter_Mini-Circuits_FV1206-4 复建四个 SMD 端子。地过孔应随板级接地设计补上。嘉立创条目中不一致的外廓信息未采用。
- [三星 K4T51163QG 封装图](https://www.insidegadgets.com/wp-content/uploads/2011/08/K4T51163QG.pdf#page=9)和本地 84 球阵列间距相符。单独建立 7.5 × 12.5 mm 版本，不改原来的 9 × 13 mm 版本。
- SS34 与 SS14HE 有同名异封装，MT29F2G08 的原记录还使用 TC58128FT 作为 Value。三者均回到 Pending。[TVP5150PBS](https://www.ti.com/product/TVP5150/part-details/TVP5150PBSR) 使用 32 脚 TQFP，按对应目录的 5 × 5 mm 版核对。SWPA4030S4R7MT 为原有器件记录，此次仅补入其通用系列焊盘，没有按感值新建 CIS 行。
- 本阶段没有新增或修改任何 STEP 文件。检索表使用已选料号或搜索候选作为线索，不能将其直接作为采购替代料表。
