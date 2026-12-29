# 25 项 P0 封装复核

以 7e1637a 为基线。25 项均经 Allegro 16.6 装载、DRC 报告检查和 STEP 导出回读。10 项按指定图纸核对了列明的几何或脚位，1 项按裸测试点使用，14 项仍需确认实物。在 CIS 的 Description 中查找 `VERIFY MECHANICAL FIT` 可直接筛出待确认的 14 项。数据库 Verified 用于库关联检查。采购件版本、公差、整板装配和试焊还需工程确认。

[逐件结论及依据](../05_3d_step/cis_pending_20261229.csv) · [25 项几何回读](../05_3d_step/p0_geometry.csv) · [272 个焊盘与开窗](../05_3d_step/p0_lands.csv) · [原生文件验证](../05_3d_step/p0_native.csv)

![AD9694、AXK5S30347YG 和 SIM5320 修订前后](../05_3d_step/p0_comparison.png)

## 已有设计的迁移顺序

1. 在项目副本中复核库路径和工程本地同名文件，保留既有网表、板和加工文件做差异比较。
2. 先核对 SIM5320 的原理图符号、网络及封装属性，再重导网表。不要把旧版 83 脚网表直接送入新版 80 脚封装。
3. 更新受影响的板内封装缓存和关联焊盘，检查位置、脚序、丝印、阻焊、钢网、板边间隙及过孔禁区。复核 DRC 和叠图后再生成生产文件。旧工程没有自动刷新。

## 影响电气连接的变更

**SIM5320** 现用 `conn_sim_80p_p100_smd`。原封装 `conn_sim_83p_p100_smd` 保留用于历史识别，禁止新设计选用。Capture 的 longhorn1 库和 CIS 仍使用原料号。[80 脚回读表](../05_3d_step/p0_sim5320_pins.csv) 中 51 为 GPIO1，52 为 GPIO41，旧版名称相反。请逐网核对两脚用途。15、16 保留 NC，按 RESERVED 处理。81 至 83 无客户引脚，旧连接不得迁移。新增 80 脚版保留原 1 至 80 脚铜面，移除三个额外焊盘及其开窗。以旧 83 号区域为中心增加 6.6 mm 见方的顶层过孔禁区。该禁区仅覆盖工厂测试点附近，仍须检查模组底下无丝印及裸铜。见 [SIMCom V1.07 第 13 至 15、19、41、62 页](https://cdn-shop.adafruit.com/datasheets/SIM5320_Hardware%20Design_V1.07.pdf#page=13)。

**PMA2-183LN** 按 [MC1631-1 图](https://filur.net/userdata/modules/productFiles/file_Xkz7XBg.pdf#page=17) 修订 0.25×0.80 mm 外焊盘和 1.25×0.65 mm 中心盘。顶视左下角倒角 0.30 mm，依赖 `ep125x65_c30.ssm`。请核实 2 脚 RF IN、7 脚 RF OUT、5 脚 VDD。原厂说明 1、3、4、6、8 内部未连接，测试板上接地。保留 NC 引脚名称，EP 必须接地。

## 铜面、阻焊和钢网

- **AD9694BCPZ-500** 参考 [CP-72-10](https://www.analog.com/media/en/package-pcb-resources/package/pkg_pdf/lfcspcp/cp-72/CP_72_10.pdf) 和 [AN-772](https://www.analog.com/en/resources/app-notes/an-772.html)。以下是本库工程选值。0.50 mm 节距，各排中心离原点 4.96 mm，外围盘 0.25×0.80 mm，阻焊每边放大 0.06 mm。四角最小间距从 2.79 mil 增至约 10.31 mil，保留 5 mil 规则，最小阻焊桥约 0.092 mm。另外按 [AD9694 Rev C 第 14 页](https://www.analog.com/media/en/technical-documentation/data-sheets/ad9694.pdf#page=14) 将原理图 43 脚名称 DCM_CD/VREF 更正为 VCM_CD/VREF，编号不变。同步把符号及 CIS 中的 Value 占位文字改为 AD9694BCPZ-500。73 号地盘仍为 7.30 mm 方形，锡膏分 5×5 窗，单窗边长 1.15 mm、中心距 1.40 mm，覆盖率约 62.04%。按钢网工艺复核。
- **AXK580147YG、AXK680347YG、AXK5S30347YG** 按 [Panasonic P5K/P5KS 图第 11 和 12 页](https://mediap.industry.panasonic.eu/assets/imported/industrial.panasonic.com/ac/cdn/e/control/connector/base-base/catalog/con_eng_p5k.pdf#page=11) 重做 190 处开窗。采用 120 µm 钢网方案，普通开口宽 0.23 mm，端部宽 0.35 mm。开窗位于封装层，焊盘本身未重复开窗。若采用 150 µm 钢网须重新选择尺寸。两款 80 针保留铜面位置和尺寸。30 针排距改为 4.40 mm，端盘加宽并向外移。三者均保留原编号和原点，配合板需核对插合方向及叠高。
- **3362P 和 SMA** 保留原孔、铜面和引脚，按铜轮廓每边外扩 0.05 mm 补两面阻焊，共 16 处，位于 PACKAGE GEOMETRY。检查 CAM 时同时包含 PIN 和 PACKAGE GEOMETRY 对应层。

## 机械与模型复核

- 按 [Bourns 顶调版](https://www.bourns.com/data/global/PDFs/3362.pdf#page=1)、[onsemi CASE 523AN](https://www.onsemi.com/download/data-sheet/pdf/nlx2g86-d.pdf#page=5) 和 [Marki BALH](https://markimicrowave.com/assets/14806443-d397-4834-8adc-2ec74a9d2535/BALH-0006SMG-HIGH%20POWER%20SURFACE-MOUNT%20BALUN.pdf#page=9) 核对装配框。Marki 原厂模型仅供对照，库内继续使用已对齐的自建简模。
- [TS-1185E 2H 两脚和两柱的测量记录](../05_3d_step/p0_ts1185e_contacts.csv) 可用于核查名义余量。按键和 JPH 的尺寸与限制见 [FOC 器件说明](FOC-CIS.md)。DB25 采用原装配图的阶梯轮廓，DIN 母座按参考件视角修正安装孔轴线，均保留布局占位级别。KBU610 厂图单位标注有冲突，扩大边界但未以估计值改孔。
- 12 个 layout_ 文件中，TestPoint-DIP 表示裸焊盘，其余 11 个未确认实际壳体。另有 TF 卡座、USB Micro-B 和 KBU610 待实物确认。请在逐件清单按 Status 筛选。几何回读仅验证文件一致性，不能由占位图的包围盒判断净空。

## 回读表说明

几何范围按 X 最小、Y 最小、X 最大、Y 最大记录，单位 mm。BB 表示外接矩形，不能用于反推焊盘倒角。原生检验表列出 25 对 DRA/PSM、10 个新增焊盘和 1 对形状源图及 SSM。DRC 值取自 DRA 报告，空白代表该文件没有此类报告。装配回读表保留未改封装的上轮结果，并替换本轮 25 项的读回值。
