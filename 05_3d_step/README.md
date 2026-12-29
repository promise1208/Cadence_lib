# Allegro 16.6 三维封装库

首次使用或移动库目录后，在仓库根目录运行以下命令，再重启 PCB Editor。

```powershell
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\01_rules\Update-CadenceLibraryPath.ps1
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\01_rules\Test-StepLibrary.ps1
```

`STEPPATH` 包含本目录。项目本地目录仍优先，个人封装库排在 Cadence 示例库之前。同名的旧文件会遮挡库里的新映射。旧板已缓存封装定义，在板副本中刷新符号后检查焊盘和 3D 视图。旧工程的 PCB Footprint 字段若仍在使用旧名，按 [更名表](rename.csv) 更新。该表包含 278 个历史名称和 1 个只调整目录的封装。

## 2026-12-29 适配记录

302 条活动 CIS 记录使用 202 个独立封装，全部已有 STEP 绑定。**其中 12 条仅供布局占位，不可用于净空、装配或投产判断。** 其余模型仍需按采购料号和实际公差核实。全库 1,483 个发布封装中有 470 个已绑定，1,013 个未绑定。309 份 STEP 有 308 个不同的哈希，保留一对同内容旧文件以兼容既有引用。

[P0 修订阶段新增的 122 个封装绑定](registration_20261229.csv) 覆盖 81 条此前缺少 STEP 的活动记录。其余 221 条沿用原有绑定。原 83 脚 SIM5320 仅为旧工程保留，活动记录已切换到 80 脚版。下表的分类只适用于本次新增的绑定。

| 模型用途 | 本次新增封装数 | 对应活动记录数 |
| --- | ---: | ---: |
| 料号参考 Part reference | 22 | 23 |
| 同类封装参考 Package proxy | 64 | 21 |
| 图纸简模 Drawing envelope | 24 | 25 |
| 仅布局占位 Layout only | 12 | 12 |

[P0 复核清单](cis_pending_20261229.csv) 保留全部 25 项记录和状态。10 项经图纸核对，1 项按裸测试点使用，14 项待实物确认。图纸核对只说明列明的尺寸和脚位，不代替装配验收。文件名前缀 layout_ 代表布局占位，包括表示裸焊盘的铜环。

[本次修订](../01_rules/P0-Review.md) 已处理 AD9694 四角间距和中心盘锡膏、三款 AXK 的放置边界和钢网、PMA2 的倒角中心盘、3362P 和 SMA 的双面阻焊。SIM5320 的旧 83 脚封装停用。引脚回读表和下方叠图记录 P0 修订前的 7e1637a 基线，当前 25 项数据以 [P0 几何回读](p0_geometry.csv) 和 [焊盘及开窗明细](p0_lands.csv) 为准。

BGA715 仅参考 L7，W29N02GV 的 63 球模型不能替代 Micron 所有后缀。A2541 及 PH2.0 的原点按实际引脚校准，固定片按几何位置核对。孔径、开口、公母和扣合方向仍以采购图纸为准。

来源参考 [baotouyu/Library](https://github.com/baotouyu/Library/tree/1df5849715245a4f978b123912062e3a24c87964) 的立创编号、逐脚校准与图纸建模流程。直接按 C 编号取得 EasyEDA 原始焊盘和 STEP，校正模型自身坐标、旋转及板面高度。另用 KiCad 10.0 官方文件和厂家机械图交叉核对。未复制对方的整库或安装脚本。

[兼容性记录](step_compatibility_20261229.csv) 涵盖 86 份 EasyEDA 来源文件，其中 85 份把无效的外观样式引用改到实际实体并按需编码名称，1 份原样保留。逐项比较实体数、包围盒和有效性。按版本累计检查 [470 个绑定的分批导出与独立回读](assembly_readback_20261229.csv)，未发现空实体。模型变换与导出后包围盒的最大数值偏差为 0.000005 mm，该值仅表示软件回读的一致性。导出器仍有部分名称编码和 PRODUCT_TYPE 元数据警告。包络吻合不保证每个电极和材料正确，也不等同于量产验证。

[124 个变更封装的引脚回读](pin_readback_20261229.csv) 共比对 4,414 个引脚记录，焊盘位置、铜面和脚号均保持一致。变更包括 C0805 和 R1206 去重锡膏、MX127 去重阻焊与扩展装配边界、两款极性电容补位号及其中 10 mm 版补锡膏、两款 TO-252 补背片九窗及引脚锡膏。pkg_3p_6p6x12p1_smd 以无非法子类的图形为基础重建，背片仍为 2 号。to252_3_tab1 背片仍为 1 号。旧板要在副本刷新后检查丝印及钢网。未改原理图库、Access 表或用户工程。

![封装与实载焊盘投影](review_20261229.png)

## 采购料号变体

[三款独立封装](bom_variants.csv) 使用同料号 EasyEDA 参考模型，未关联活动 CIS。原始与现用文件的实体数和包围盒已核对。见 [原生文件验证](bom_variant_native.csv)、[逐焊盘模型切片](bom_variant_lands.csv) 及 [使用说明](../01_rules/FOC-CIS.md#按采购料号区分封装)。这三项单列，不计入上方 122 项。

## 模型与验证

[绑定清单](mapping.csv) 记录源模型、旧名、变换、实体边界、SHA256 和引脚数。变换依次为单位 MM、XYZ 平移和 XYZ 旋转角度。边界为原始 STEP 在变换前的毫米坐标。MaxPadCenterDelta_mm 为与参考焊盘中心进行匹配时的偏差指标，留空表示未计算。这个指标不能作为焊盘公差。RecoveredSource 标记经临时板从发布 PSM 恢复的源图。恢复时去掉了与已有引脚同名焊盘、同位置的重复 0 号引脚，保留正常引脚编号。

- 142 个封装使用 86 份 EasyEDA 模型。Model 列开头是嘉立创料号，本批新模型按文件内容去重。获取途径为 EasyEDA 器件数据和 easyeda2kicad 的 STEP 下载接口。原始文件的哈希记录见本次清单，部分样式引用已调整，未确认再次公开分发的许可。
- 290 个封装使用本机 KiCad 10.0 官方库的 186 份模型。Model 列为原始相对路径。保留 STEP 内的作者、版权和许可声明，详见 [KiCad 库许可](https://www.kicad.org/libraries/license/)。
- 26 个封装使用图纸或参考尺寸构建的模型，12 个使用布局占位。来源和限制见新增绑定表的 Reference 和 Checks 列。
- 2026-12-26 的检查覆盖 Open CASCADE 实体读取、Allegro 16.6 编译、重新加载、引脚数及两个 STEP 属性回读。测试脚本默认检查文件、哈希、清单覆盖及二进制中的映射字符串。可选参数 Readback 接收 Allegro 导出的每行 `封装名 引脚数 "文件名" "变换"` 文本。
- 模型是封装级参考。通用阻容感高度、引脚标记、散热焊盘、外壳公差及连接器开口位置须以实际采购料图纸为准。未逐件做 3D Viewer 目视验收或整板干涉检查。

## 待处理

[未绑定清单](unmatched.csv) 与绑定清单合计覆盖 1,483 个发布封装。Deferred 表示 1 个封装暂缓绑定。NoConfirmedMatch 表示没有可靠匹配，Ambiguous 表示名称或尺寸冲突，SourceRecovered 表示已从临时板恢复源图，尚未绑定新模型，详见[复编记录](../05_cis_database/reports/recovered_dra_77.csv)。MissingMechanicalDrawing 表示缺外壳图纸。

ReviewCenterPad 的 10 个封装需核对中心焊盘或未编号焊盘。例如两份 dfn11_12p7x12p7_p050_ep 的 PAD11 外框达 12.7 mm。请先核实铜层、阻焊与钢网图形。dip8_p254 所缺的热焊盘已重绘并通过加载测试。

[FOC 入库](../01_rules/FOC-CIS.md)先为 12 个新封装绑定了库内已有的模型，又加入 6 份嘉立创和 2 份 KiCad STEP。现有 27 条 FOC 记录均已绑定，JPH 仅作占位，TS-1185E 改用 BEST 1.80 mm 定位柱距图纸简模。

![FOC 八项模型与接触面核对](foc-models.png)

此前从基线 cc761f6 增加 24 个绑定，使用 17 个新增和 7 个已有的 KiCad STEP 文件。详见[封装优化与旧名迁移](../01_rules/Package-Quality.md)。

![新增模型与焊盘投影](added.png)

## 抽查图

下图按清单变换投影 STEP 实体，并叠加 Allegro 引脚的包围框。金色区域包含引脚外框，不能用来量测实际铜箔。图中灰蓝色为统一渲染材质。

![六种封装三维对位抽查](preview.png)
