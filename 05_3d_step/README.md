# Allegro 16.6 三维封装库

首次使用或移动库目录后，在仓库根目录运行以下命令，再重启 PCB Editor。

```powershell
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\01_rules\Update-CadenceLibraryPath.ps1
powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File .\01_rules\Test-StepLibrary.ps1
```

`STEPPATH` 包含本目录。项目本地目录仍优先，个人封装库排在 Cadence 示例库之前。同名的旧文件会遮挡库里的新映射。旧板已缓存封装定义，在板副本中刷新符号后检查焊盘和 3D 视图。旧工程的 PCB Footprint 字段若仍在使用旧名，按 [更名表](rename.csv) 更新。该表包含 278 个历史名称和 1 个只调整目录的封装。

## 模型与验证

[绑定清单](mapping.csv) 记录源模型、旧名、变换、实体边界、SHA256 和引脚数。变换依次为单位 MM、XYZ 平移和 XYZ 旋转角度。边界为原始 STEP 在变换前的毫米坐标。MaxPadCenterDelta_mm 为与参考焊盘中心进行匹配时的偏差指标，留空表示未计算。这个指标不能作为焊盘公差。RecoveredSource 标记经临时板从发布 PSM 恢复的源图。恢复时去掉了与已有引脚同名焊盘、同位置的重复 0 号引脚，保留正常引脚编号。

- 86 个封装使用 36 份 EasyEDA 模型。Model 列开头是嘉立创料号，本批新模型按文件内容去重。获取途径为 EasyEDA 器件数据和 easyeda2kicad 的 STEP 下载接口。保留原始文件，未确认再次公开分发的许可。
- 259 个封装使用本机 KiCad 10.0 官方库的 169 份模型。Model 列为原始相对路径。保留 STEP 内的作者、版权和许可声明，详见 [KiCad 库许可](https://www.kicad.org/libraries/license/)。
- 2026-12-26 的检查覆盖 Open CASCADE 实体读取、Allegro 16.6 编译、重新加载、引脚数及两个 STEP 属性回读。测试脚本默认检查文件、哈希、清单覆盖及二进制中的映射字符串。可选参数 Readback 接收 Allegro 导出的每行 `封装名 引脚数 "文件名" "变换"` 文本。
- 模型是封装级参考。通用阻容感高度、引脚标记、散热焊盘、外壳公差及连接器开口位置须以实际采购料图纸为准。未逐件做 3D Viewer 目视验收或整板干涉检查。

## 待处理

[未绑定清单](unmatched.csv) 与绑定清单合计覆盖 1,479 个发布封装。Deferred 表示 45 个封装暂缓绑定。NoConfirmedMatch 表示没有可靠匹配，Ambiguous 表示名称或尺寸冲突，SourceRecovered 表示已从临时板恢复源图，尚未绑定新模型，详见[复编记录](../05_cis_database/reports/recovered_dra_77.csv)。MissingMechanicalDrawing 表示缺外壳图纸。

ReviewCenterPad 的 10 个封装需核对中心焊盘或未编号焊盘。例如两份 dfn11_12p7x12p7_p050_ep 的 PAD11 外框达 12.7 mm。请先核实铜层、阻焊与钢网图形。dip8_p254 所缺的热焊盘已重绘并通过加载测试。

[FOC 入库](../01_rules/FOC-CIS.md)先为 12 个新封装绑定了库内已有的模型，又加入 6 份嘉立创和 2 份 KiCad STEP。27 条新增记录中 25 条已有绑定。

![FOC 八项模型与接触面核对](foc-models.png)

此前从基线 cc761f6 增加 24 个绑定，使用 17 个新增和 7 个已有的 KiCad STEP 文件。详见[封装优化与旧名迁移](../01_rules/Package-Quality.md)。

![新增模型与焊盘投影](added.png)

## 抽查图

下图按清单变换投影 STEP 实体，并叠加 Allegro 引脚的包围框。金色区域包含引脚外框，不能用来量测实际铜箔。图中灰蓝色为统一渲染材质。

![六种封装三维对位抽查](preview.png)
