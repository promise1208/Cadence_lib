# FOC 公共 CIS 器件

在 Capture CIS Explorer 按 Value 或 Description 搜索。相对 ee9c96d，本轮增加 27 条记录、18 个通用封装、14 个焊盘，另给 4 个已有封装补位号或调整丝印。[入库清单](../05_cis_database/reports/foc_public_import.csv) 提供型号、引脚表、封装和资料。旧的 275 条记录保持不变。没有把工程 DSN、PCB 或 BLDC.OLB 整库放入仓库。

## 选型提示

| 查询内容 | 公共库中的选择 |
|---|---|
| STM32G474RBT3 | soc 库的 STM32G474RBT3_LQFP64，LQFP64 10×10 mm，0.5 mm 间距，7 和 61 脚补全复用名称 |
| EG3112、FP5207 | ic_power 库。FP5207 选 FP5207XR-G1，9 号散热焊盘接地 |
| RT9013-33GB、TLV1117LV33DCYR、SY8120B1ABC | ic_power 库。RT9013-33GB 的符号名为 RT9013-33GB_SOT23_5，以区分旧缓存的 VCC 和新符号的 VIN 标签。TLV1117LV 的 4 号背片与 2 号输出同网，SY8120B1ABC 与 SY8120ABC 分条 |
| HB10N200S、4410_KUU | discrete 库。HB10N200S 的 2 号背片为漏极。KUU 4410 用 KUU_4410 作为符号名，避免与旧工程同名符号的引脚标签冲突 |
| 整流、开关、稳压、TVS 二极管 | 新增 1N4148W、FR107W、BZT52C5V1、SK106B、SMAJ14A/TR13、SMBJ48A，均为 1 阴极、2 阳极 |
| 电感、共模扼流圈 | XR1365-220M 搜 Description 或 L_1365_P1125。L_5020_P440 按旧板的端头尺寸选用。ACM12V-701-2PL-TL00 为 1–4 和 2–3 两组绕组 |
| 电阻、电容 | C0402_P082、C0805_P206、R0402_P102、R1206_P296 和两种极性电容按封装收录。阻容值及额定参数由工程指定 |
| 连接器和按键 | MX127 三位 5 mm、JPH_3P_P125_V、TS-1185E_2H。核对插合方向、机械脚和定位柱。MAX3485ESA、A2541HWV-2P 和 A2541HWV-8P 沿用已有记录 |
| 晶体 | XTAL_3225_4P_GND 限 1、3 脚接晶体、2、4 脚外壳接地的无源 3225。原工程的频率、外形字段存在冲突，不据此指定完整采购型号 |

## 公共封装与存量工程

8 种项目封装在副本中按标准名称重新编译，原来同名的基础封装未被覆盖。后缀 p 和 s 分别说明本组焊盘中心距和两排间距，采用 0.01 mm 作为单位，名称中的尺寸为近似值。4 种芯片封装为 soic8_p127_s560、sot23_5_s260、sot23_6_s260 和 sot223_s620。4 种阻容变体见上表。兼容变体保留既有铜面和开窗，C0805、R1206 的引脚与封装层锡膏图形需要在 CAM 合并后复核。

其余新增封装依据资料或经检查的板内尺寸绘制。旧板 D12 的 SMB 与 [SMAJ14A/TR13](https://yageogroup.com/content/datasheet/asset/file/SMAJ_1#page=3) 的 SMA 有差别。旧板 J15 的 1.25 mm FPC 与 A2541HWV-8P 直插封装也有差别。新设计按实物选型。旧板切勿按型号全局刷新封装。

[HB10N200S](https://atta.szlcsc.com/upload/public/pdf/source/20250624/1017E3C37F3065A479DC8FA0180C917D.pdf#page=5) 用 to252_3_tab2_p230，1 G、2 D、3 S。1、3 脚中心距 4.56 mm，2 号铜面 5.80 × 5.85 mm，锡膏采用 3 × 3 个 1.50 mm 方窗。新建普通焊盘采用矩形近似，阻焊单边放大 0.04 mm，锡膏长宽按铜面 95% 取值。这些为工程选值，按实际板厂、钢网厚度、散热和焊接方式复核。新公共封装未替换原板 Q1–Q7、C57 的无锡膏版本。

## 验收范围

用 Capture 16.6 在临时副本中将 27 个符号与旧工程 197 个器件一同放置，保存重开后逐脚核对 155 个新增引脚。重新生成 PST，Allegro 严格导入空白模板共 224 件。测试用的新增器件未连接，用于发现库引用、引脚定义及新旧缓存冲突。未将新增器件接入原电路，未改写原工程或进行实物验证。全库检查使用 01_rules/Test-CisFootprints.ps1 -Strict 和 05_cis_database/scripts/Test-LibraryHealth.ps1。

## 本轮 3D 对位

[查看八项新增模型的接触面和封装叠图](../05_3d_step/foc-models.png)。本批 27 条记录中的 25 条已绑定，覆盖 24 种封装。此前的 17 条关联保留。[映射清单](../05_3d_step/mapping.csv) 记录来源、实际变换、原始包围框和校验值。

- 两种极性电容使用 KiCad 的 CP_Elec_6.3x7.7 和 CP_Elec_10x10.5，1 脚为正极。
- [MX127](https://www.lcsc.com/product-detail/C5188441.html) 按三个焊针的底面中心对位，支承面位于板面。X、Y 平移 −7.5、−4.1 mm，焊针向下 3.5 mm。旧封装放置边界小于三维外壳，端子开口、板边和相邻器件净空须按实物检查。
- [FP5207XR-G1](https://www.lcsc.com/product-detail/C2897211.html) 绕 Z 轴转 270°，9 号散热盘位于中心。[ACM12V](https://www.lcsc.com/product-detail/C136497.html) 按 STEP 实体底面抬升 6 mm。[FR107W](https://www.lcsc.com/product-detail/C1884541.html) 使用嘉立创同封装参考模型，色带与 1 脚同侧。
- 两个电感为系列外形参考。[1365](https://www.lcsc.com/product-detail/C2847580.html) 使用 MDA1365 的 13.50 × 12.61 × 6.20 mm 模型。XR1365-220M 对应商城条目的三维模型高度仅 3.3 mm，未采用。[5020](https://www.lcsc.com/product-detail/C2042175.html) 使用 TDK VLCF5020T，绕 Z 轴转 90°，焊端实际接触面中心与原焊盘中心单侧相差约 0.475 mm。两者仅供外形参考，选型和焊盘尺寸仍须按实购物料复核。
- JPH_3P_P125_V 的两个固定片中心距约 6.24 mm，未找到能同时确认固定脚、插拔方向和脚序的模型。TS-1185E_2H 的定位孔距为 1.80 mm，候选模型为 1.70 mm。这两项保留未绑定。

本批仅添加模型属性，未改二维焊盘和几何。新增模型均已用 Open CASCADE 读取并检查实体，独立 Allegro 进程复核了编译前后的引脚及图形。未做整板干涉检查。
