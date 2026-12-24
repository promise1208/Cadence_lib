; =============================================================================
; New-FootprintTemplate.il
; Cadence Allegro PCB Editor 16.6 SKILL 参数化建封装与编译模板
; 调用方式（在临时工作目录执行，避免 .log/.jrl 污染库目录）：
;   allegro.exe -product Allegro_PCB_Design_GXL -nographic -s run.scr
;   run.scr 内容：
;     skill load("D:/path/to/your_footprint.il")
;     exit
; =============================================================================

procedure(CreateStdFootprint(draPath psmPath pkgName bodyW bodyH pinList silkOffset)
  let((res boundX boundY silkX silkY)
    ; 创建新封装（units: millimeters, accuracy: 2 -> 0.01mm）
    res = axlNewDesign(?design draPath ?type "package" ?units "millimeters" ?accuracy 2)
    unless(res
      printf("ERROR: Failed to create design %s\n" draPath)
      return(nil)
    )

    ; 1. 摆放焊盘引脚: pinList 元素格式 list("1" padName x y rotation)
    foreach(pin pinList
      let((pnum pad x y rot)
        pnum = nth(0 pin)
        pad  = nth(1 pin)
        x    = nth(2 pin)
        y    = nth(3 pin)
        rot  = if(length(pin) >= 5 then nth(4 pin) else 0.0)
        axlDBCreatePin(pad list(x y) pnum rot)
      )
    )

    boundX = bodyW / 2.0 + 0.25
    boundY = bodyH / 2.0 + 0.25
    silkX  = bodyW / 2.0 + silkOffset
    silkY  = bodyH / 2.0 + silkOffset

    ; 2. PLACE_BOUND_TOP 占位框
    axlDBCreateRectangle(
      list(list(-boundX -boundY) list(boundX boundY))
      t
      "PACKAGE GEOMETRY/PLACE_BOUND_TOP"
    )

    ; 3. ASSEMBLY_TOP 装配框
    axlDBCreateLine(
      list(list(-bodyW/2.0 -bodyH/2.0) list(bodyW/2.0 -bodyH/2.0)
           list(bodyW/2.0 bodyH/2.0) list(-bodyW/2.0 bodyH/2.0)
           list(-bodyW/2.0 -bodyH/2.0))
      0.10
      "PACKAGE GEOMETRY/ASSEMBLY_TOP"
    )

    ; 4. SILKSCREEN_TOP 丝印框与 Pin 1 圆点（请核对避免压焊盘）
    axlDBCreateLine(
      list(list(-silkX -silkY) list(silkX -silkY)
           list(silkX silkY) list(-silkX silkY)
           list(-silkX -silkY))
      0.15
      "PACKAGE GEOMETRY/SILKSCREEN_TOP"
    )
    axlDBCreateCircle(
      list(list(-silkX - 0.30 silkY + 0.30) 0.15)
      t
      "PACKAGE GEOMETRY/SILKSCREEN_TOP"
    )

    ; 5. REF DES 占位文本
    axlDBCreateText(
      "REF*"
      list(0.0 boundY + 0.6)
      make_axlTextOrientation(?textBlock "1" ?justify "center")
      "REF DES/SILKSCREEN_TOP"
    )
    axlDBCreateText(
      "REF*"
      list(0.0 0.0)
      make_axlTextOrientation(?textBlock "1" ?justify "center")
      "REF DES/ASSEMBLY_TOP"
    )

    ; 6. 编译原生 16.6 .psm 并保存 .dra（16.6 必须显式传 ?type "package"）
    unless(axlCompileSymbol(?symbol psmPath ?type "package" ?silent t)
      printf("ERROR: axlCompileSymbol failed for %s\n" psmPath)
      return(nil)
    )
    axlSaveDesign(?design draPath ?noConfirm t)
    printf("OK: Generated %s and %s (%s)\n" draPath psmPath pkgName)
    t
  )
)

; --- 示例调用（取消注释并填入数据手册真实尺寸后使用） ---
; CreateStdFootprint(
;   "D:/chr18/Documents/cadence/lib/03_footprint/ic/soic/soic8_demo.dra"
;   "D:/chr18/Documents/cadence/lib/03_footprint/ic/soic/soic8_demo.psm"
;   "soic8_demo"
;   3.90 4.90
;   list(
;     list("1" "smd_155x60" -2.70  1.905 0.0)
;     list("2" "smd_155x60" -2.70  0.635 0.0)
;     list("3" "smd_155x60" -2.70 -0.635 0.0)
;     list("4" "smd_155x60" -2.70 -1.905 0.0)
;     list("5" "smd_155x60"  2.70 -1.905 0.0)
;     list("6" "smd_155x60"  2.70 -0.635 0.0)
;     list("7" "smd_155x60"  2.70  0.635 0.0)
;     list("8" "smd_155x60"  2.70  1.905 0.0)
;   )
;   0.20
; )
