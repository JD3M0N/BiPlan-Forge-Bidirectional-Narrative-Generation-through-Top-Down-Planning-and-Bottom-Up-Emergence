# Construye defensa.pptx, defensa.pdf y vista-general.png con PowerPoint por COM.
# Uso: powershell -File construir-presentacion.ps1 y después construir-guia.ps1.
$ErrorActionPreference = 'Stop'
$OUT = Split-Path $PSScriptRoot -Parent
$SP  = $PSScriptRoot
$TMP = Join-Path $env:TEMP 'defensa-build'
New-Item -ItemType Directory -Force $OUT | Out-Null
New-Item -ItemType Directory -Force "$TMP\png" | Out-Null

# ---------- Paleta y tipografía ----------
$BG='#0B1220'; $SURF='#121B2E'; $SURF2='#1A2540'; $LINE='#33415C'; $TXT='#F1F5F9'; $BODY='#D6DEEA'
$MUTED='#A9B4C8'; $DIM='#8392AD'; $CYAN='#38BDF8'; $AMBER='#FBBF24'; $CORAL='#FB7185'; $GREEN='#34D399'
$VIOLET='#A78BFA'; $SLATE='#64748B'; $SKIN='#F2C9A0'; $LIGHT='#E2E8F0'
$F='Segoe UI'; $FS='Segoe UI Semibold'; $FL='Segoe UI Light'; $FM='Cambria Math'; $FC='Consolas'; $FY='Segoe UI Symbol'
$TOTAL = 19

function C([string]$h) { $h = $h.TrimStart('#'); [int]([Convert]::ToInt32($h.Substring(0,2),16) + 256*[Convert]::ToInt32($h.Substring(2,2),16) + 65536*[Convert]::ToInt32($h.Substring(4,2),16)) }

function Fmt($tr, $size, $color, $font, $bold) {
  $tr.Font.Name = $font; $tr.Font.Size = [single]$size; $tr.Font.Color.RGB = (C $color)
  if ($bold) { $tr.Font.Bold = -1 } else { $tr.Font.Bold = 0 }
}

# Marcado: {c:#hex|txt} color, {cb:#hex|txt} color+negrita, {b|txt}, {i|txt}, _{sub}, ^{sup}
function Rich($shape, [string]$markup, [double]$size, [string]$color, [string]$font, [bool]$bold, [int]$align) {
  $rx = [regex]'\{(cb|c|b|i)(?::(#[0-9A-Fa-f]{6}))?\|([^{}]*)\}|_\{([^{}]*)\}|\^\{([^{}]*)\}'
  $sb = New-Object Text.StringBuilder; $spans = @(); $pos = 0
  foreach ($m in $rx.Matches($markup)) {
    [void]$sb.Append($markup.Substring($pos, $m.Index - $pos)); $st = $sb.Length
    if ($m.Groups[3].Success) { $t = $m.Groups[3].Value; $k = $m.Groups[1].Value; $c = $m.Groups[2].Value }
    elseif ($m.Groups[4].Success) { $t = $m.Groups[4].Value; $k = 'sub'; $c = '' }
    else { $t = $m.Groups[5].Value; $k = 'sup'; $c = '' }
    [void]$sb.Append($t); $spans += ,@($st, $t.Length, $k, $c); $pos = $m.Index + $m.Length
  }
  [void]$sb.Append($markup.Substring($pos))
  $tr = $shape.TextFrame.TextRange
  $tr.Text = $sb.ToString()
  Fmt $tr $size $color $font $bold
  $tr.ParagraphFormat.Alignment = $align
  foreach ($s in $spans) {
    if ($s[1] -le 0) { continue }
    $r = $tr.Characters($s[0] + 1, $s[1])
    switch ($s[2]) {
      'c'   { $r.Font.Color.RGB = (C $s[3]) }
      'cb'  { $r.Font.Color.RGB = (C $s[3]); $r.Font.Bold = -1 }
      'b'   { $r.Font.Bold = -1; $r.Font.Color.RGB = (C $TXT) }
      'i'   { $r.Font.Italic = -1 }
      'sub' { $r.Font.Subscript = -1 }
      'sup' { $r.Font.Superscript = -1 }
    }
  }
}

function Txt($sl, $x, $y, $w, $h, [string]$markup, $size = 18, $color = $TXT, $font = $F, $bold = $false, $align = 1, $anchor = 1, $name = $null) {
  $s = $sl.Shapes.AddTextbox(1, $x, $y, $w, $h)
  $tf = $s.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0
  $tf.MarginLeft = 0; $tf.MarginRight = 0; $tf.MarginTop = 0; $tf.MarginBottom = 0; $tf.VerticalAnchor = $anchor
  Rich $s $markup $size $color $font $bold $align
  $s.TextFrame.TextRange.ParagraphFormat.SpaceWithin = 1.0
  $s.Height = $h
  if ($name) { $s.Name = $name }
  $s
}

function Box($sl, $x, $y, $w, $h, $fill = $SURF2, $line = $null, $radius = 0.12, $lw = 1.25, $name = $null, $type = 5) {
  $s = $sl.Shapes.AddShape($type, $x, $y, $w, $h)
  if ($fill) { $s.Fill.Visible = -1; $s.Fill.Solid(); $s.Fill.ForeColor.RGB = (C $fill) } else { $s.Fill.Visible = 0 }
  if ($line) { $s.Line.Visible = -1; $s.Line.ForeColor.RGB = (C $line); $s.Line.Weight = [single]$lw } else { $s.Line.Visible = 0 }
  if ($type -eq 5) { $s.Adjustments.Item(1) = $radius }
  $s.Shadow.Visible = 0
  if ($name) { $s.Name = $name }
  $s
}

# Forma con texto centrado (marcado).
function TBox($sl, $x, $y, $w, $h, [string]$markup, $size, $color, $fill, $line, $bold = $false, $font = $F, $radius = 0.12, $align = 2, $name = $null) {
  $b = Box $sl $x $y $w $h $fill $line $radius 1.25 $name
  $tf = $b.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0; $tf.VerticalAnchor = 3
  $tf.MarginLeft = 6; $tf.MarginRight = 6; $tf.MarginTop = 2; $tf.MarginBottom = 2
  if ($align -eq 1) { $tf.MarginLeft = 16; $tf.MarginRight = 16 }
  Rich $b $markup $size $color $font $bold $align
  $b
}

# Nodo de diagrama: título en semibold y subtítulo atenuado.
function Node($sl, $x, $y, $w, $h, [string]$title, [string]$sub, $border, $name = $null, $tsize = 14.5, $ssize = 11.5, $tfont = $FS, $tcolor = $TXT) {
  $b = Box $sl $x $y $w $h $SURF2 $border 0.14 1.5 $name
  $tf = $b.TextFrame; $tf.WordWrap = -1; $tf.AutoSize = 0; $tf.VerticalAnchor = 3
  $tf.MarginLeft = 6; $tf.MarginRight = 6; $tf.MarginTop = 2; $tf.MarginBottom = 2
  if ($sub) { $mk = "$title`r$sub" } else { $mk = $title }
  Rich $b $mk $tsize $tcolor $F $false 2
  $p1 = $b.TextFrame.TextRange.Paragraphs(1); $p1.Font.Name = $tfont
  if ($sub) { $p2 = $b.TextFrame.TextRange.Paragraphs(2); $p2.Font.Size = $ssize; $p2.Font.Color.RGB = (C $MUTED); $p2.Font.Name = $F }
  $b
}

function Label($sl, $x, $y, $w, [string]$text, $color, $size = 10.5, $align = 1) {
  $s = Txt $sl $x $y $w 16 $text $size $color $FS $false $align 1
  $s.TextFrame2.TextRange.Font.Spacing = 1.2
  $s
}

function Arrow($sl, $x1, $y1, $x2, $y2, $color = $MUTED, $w = 1.75, $dash = $false, $head = $true) {
  $s = $sl.Shapes.AddLine($x1, $y1, $x2, $y2)
  $s.Line.ForeColor.RGB = (C $color); $s.Line.Weight = [single]$w
  if ($dash) { $s.Line.DashStyle = 4 }
  if ($head) { $s.Line.EndArrowheadStyle = 2; $s.Line.EndArrowheadLength = 2; $s.Line.EndArrowheadWidth = 2 }
  $s
}

function Poly($sl, [double[]]$p, $color = $MUTED, $w = 1.75, $dash = $false, $head = $true) {
  $b = $sl.Shapes.BuildFreeform(0, [single]$p[0], [single]$p[1])
  for ($i = 2; $i -lt $p.Length; $i += 2) { $b.AddNodes(0, 0, [single]$p[$i], [single]$p[$i + 1]) }
  $s = $b.ConvertToShape(); $s.Fill.Visible = 0
  $s.Line.ForeColor.RGB = (C $color); $s.Line.Weight = [single]$w
  if ($dash) { $s.Line.DashStyle = 4 }
  if ($head) { $s.Line.EndArrowheadStyle = 2; $s.Line.EndArrowheadLength = 2; $s.Line.EndArrowheadWidth = 2 }
  $s
}

function Grp($sl, $shapes) {
  $names = @($shapes | ForEach-Object { $_.Name })
  $sl.Shapes.Range([object[]]$names).Group()
}

# Animaciones: trig 1 = clic, 2 = con la anterior, 3 = después de la anterior.
function Anim($sl, $shape, [int]$trig = 1, [double]$delay = 0, [int]$fx = 10, [double]$dur = 0.45, $dir = $null) {
  $e = $sl.TimeLine.MainSequence.AddEffect($shape, $fx, 0, $trig)
  $e.Timing.Duration = $dur
  if ($delay -gt 0) { $e.Timing.TriggerDelayTime = $delay }
  if ($dir) { $e.EffectParameters.Direction = $dir }
}
# Primer elemento al clic (o tras la anterior si -auto), el resto escalonado con la anterior.
function Seq($sl, $shapes, [double]$stagger = 0.12, [int]$fx = 10, $dir = $null, [switch]$auto) {
  $i = 0
  foreach ($s in $shapes) {
    if ($i -eq 0) { if ($auto) { Anim $sl $s 3 0.2 $fx 0.45 $dir } else { Anim $sl $s 1 0 $fx 0.45 $dir } }
    else { Anim $sl $s 2 ($i * $stagger) $fx 0.45 $dir }
    $i++
  }
}
function After($sl, $shapes, [double]$start, [double]$stagger, [int]$fx = 10, $dir = $null) {
  $i = 0
  foreach ($s in $shapes) { Anim $sl $s 2 ($start + $i * $stagger) $fx 0.45 $dir; $i++ }
}
$WIPE = 22; $FADE = 10; $LEFT = 4

# ---------- Ilustraciones ----------
function Person($sl, $x, $y, $s, $body, [string]$kind) {
  $p = @()
  $p += Box $sl ($x + 14*$s) ($y + 89*$s) (8*$s) (20*$s) '#CBD5E1' $null 0.3 0 $null 1
  $p += Box $sl ($x + 28*$s) ($y + 89*$s) (8*$s) (20*$s) '#CBD5E1' $null 0.3 0 $null 1
  if ($kind -eq 'iris') { $p += Box $sl ($x + 9*$s) ($y + 12*$s) (32*$s) (26*$s) '#5B3A8C' $null 0.45 }
  $p += Box $sl ($x + 6*$s) ($y + 43*$s) (38*$s) (46*$s) $body $null 0.35
  $p += Box $sl ($x + 12*$s) ($y + 15*$s) (26*$s) (26*$s) $SKIN $null 0 0 $null 9
  if ($kind -eq 'vera') {
    $p += Box $sl ($x + 12*$s) ($y + 0*$s) (26*$s) (15*$s) $LIGHT $null 0.15
    $p += Box $sl ($x + 3*$s) ($y + 12*$s) (44*$s) (5*$s) $LIGHT $null 0.5
  } elseif ($kind -eq 'leo') {
    $p += Box $sl ($x + 11*$s) ($y + 12*$s) (28*$s) (10*$s) '#8B5A2B' $null 0.5
  } else {
    $p += Box $sl ($x + 11*$s) ($y + 12*$s) (28*$s) (9*$s) '#5B3A8C' $null 0.5
  }
  $p += Box $sl ($x + 18*$s) ($y + 27*$s) (3.2*$s) (3.2*$s) '#1E293B' $null 0 0 $null 9
  $p += Box $sl ($x + 29*$s) ($y + 27*$s) (3.2*$s) (3.2*$s) '#1E293B' $null 0 0 $null 9
  if ($kind -eq 'vera') {
    $ring = Box $sl ($x + 37*$s) ($y + 50*$s) (16*$s) (16*$s) $null $LIGHT 0 ([Math]::Max(1.5, 2.4*$s)) $null 9
    $p += $ring
    $h = $sl.Shapes.AddLine(($x + 40*$s), ($y + 64*$s), ($x + 34*$s), ($y + 75*$s)); $h.Line.ForeColor.RGB = (C $LIGHT); $h.Line.Weight = [Math]::Max(2, 3.2*$s)
    $p += $h
  }
  Grp $sl $p
}

function KeyIcon($sl, $x, $y, $s, $col = $AMBER) {
  $p = @()
  $p += Box $sl $x $y (14*$s) (14*$s) $null $col 0 (3*$s) $null 9
  $p += Box $sl ($x + 13*$s) ($y + 5.5*$s) (24*$s) (3.5*$s) $col $null 0 0 $null 1
  $p += Box $sl ($x + 31*$s) ($y + 8*$s) (3.5*$s) (6*$s) $col $null 0 0 $null 1
  $p += Box $sl ($x + 25*$s) ($y + 8*$s) (3.5*$s) (4.5*$s) $col $null 0 0 $null 1
  Grp $sl $p
}

function Book($sl, $x, $y) {
  $p = @()
  $p += Box $sl ($x + 4) ($y + 4) 64 50 $LIGHT $null 0.06
  $p += Box $sl $x $y 64 50 '#C2410C' $null 0.06
  $p += Box $sl $x $y 9 50 '#9A3412' $null 0 0 $null 1
  $p += Box $sl ($x + 20) ($y + 14) 34 4 '#FED7AA' $null 0 0 $null 1
  Grp $sl $p
}

function Door($sl, $x, $y, $w = 92, $h = 160) {
  $p = @()
  $p += Box $sl $x $y $w $h '#1E293B' $LIGHT 0 2.5 $null 1
  $p += Box $sl ($x + 14) ($y + 16) ($w - 28) ($h * 0.36) $null '#475569' 0 1.25 $null 1
  $p += Box $sl ($x + 14) ($y + 28 + $h * 0.36) ($w - 28) ($h * 0.4) $null '#475569' 0 1.25 $null 1
  $p += Box $sl ($x + $w - 18) ($y + $h * 0.52) 8 8 $AMBER $null 0 0 $null 9
  Grp $sl $p
}

# ---------- Diapositiva base ----------
$app = New-Object -ComObject PowerPoint.Application
foreach ($p in @($app.Presentations)) { if ($p.FullName -like "$OUT*") { $p.Close() } }
$pres = $app.Presentations.Add(0)
$pres.PageSetup.SlideWidth = 960; $pres.PageSetup.SlideHeight = 540
$script:meta = New-Object System.Collections.ArrayList

function NewSlide([string]$title, [string]$section, [string]$num, [bool]$example = $false, [bool]$cover = $false) {
  $sl = $pres.Slides.Add($pres.Slides.Count + 1, 12)
  $sl.FollowMasterBackground = 0; $sl.Background.Fill.Solid(); $sl.Background.Fill.ForeColor.RGB = (C $BG)
  if ($title) {
    $null = Box $sl 48 35 5 32 $CYAN $null 0.5 0 '!!bar' 1
    $null = Txt $sl 64 26 690 50 $title 32 $TXT $FS $false 1 3 '!!title'
  }
  if ($section) { $null = Label $sl 700 44 212 $section $MUTED 10 3 }
  if (-not $cover) {
    $null = Txt $sl 48 508 600 14 'J. R. Naranjo Sieiro · Generación narrativa bidireccional · MatCom, UH' 9.5 $DIM
    $null = Txt $sl 852 507 60 14 $num 10 $MUTED $FS $false 3
    $null = Box $sl 48 529 864 2 $LINE $null 0 0 $null 1
    $frac = 1.0
    if ($num -match '^(\d+) ') { $frac = [double]$Matches[1] / $TOTAL }
    $null = Box $sl 48 528.5 ([Math]::Max(6, 864 * $frac)) 3 $CYAN $null 0 0 '!!progress' 1
  }
  if ($example) { $null = TBox $sl 700 503 140 18 'EJEMPLO DIDÁCTICO' 8.5 $AMBER $null $AMBER $true $FS 0.5 }
  $sl.SlideShowTransition.EntryEffect = 3954  # Morph por objetos (3952 es Origami)
  $sl.SlideShowTransition.Duration = 0.8
  $sl.SlideShowTransition.AdvanceOnClick = -1
  $sl
}

function Notes($sl, [string]$time, [string]$voz, [string]$src, [string]$title) {
  $v = ($voz -replace "`r`n", "`n").Trim()
  $s = ($src -replace "`r`n", "`n").Trim()
  $full = "⏱ $time`n`nVOZ`n$v`n`nFUENTE`n$s"
  $sl.NotesPage.Shapes.Placeholders.Item(2).TextFrame.TextRange.Text = ($full -replace "`n", "`r")
  [void]$script:meta.Add([pscustomobject]@{ n = $sl.SlideIndex; title = $title; time = $time; voz = $v; src = $s })
}

# =====================================================================
# 1 · Portada
# =====================================================================
$sl = NewSlide '' '' '1 / 19' $false $true
$logo = $sl.Shapes.AddPicture("$SP\uhlogo-claro.svg", 0, -1, 64, 26, 47, 60)
$null = Label $sl 64 100 560 'TESIS DE LICENCIATURA · CIENCIA DE LA COMPUTACIÓN' $CYAN 11
$null = Txt $sl 64 124 560 112 'Generación narrativa bidireccional' 44 $TXT $FS
$null = Txt $sl 64 240 560 34 "Planificación {cb:$CYAN|Top-Down} y emergencia {cb:$AMBER|Bottom-Up}" 24 $BODY
$null = Box $sl 64 296 72 3 $CORAL $null 0 0 $null 1
$null = Txt $sl 64 316 560 30 'Josue Rolando Naranjo Sieiro' 22 $TXT $FS
$null = Txt $sl 64 350 560 24 'Tutor: Dr. Alejandro Piad Morffis' 16 $MUTED
$null = Txt $sl 64 392 560 20 'Facultad de Matemática y Computación · Universidad de La Habana' 13 $MUTED
$null = Txt $sl 64 414 560 20 'La Habana, 2026' 13 $MUTED
# Motivo: el plan baja, los personajes suben.
$cx = @(724, 794, 864)
$plan = TBox $sl 766 130 56 56 'Plan' 12 $TXT $SURF2 $CYAN $true $FS 0 2
$plan.AutoShapeType = 9
$ev = @(); foreach ($c in $cx) { $e = Box $sl ($c - 20) 250 40 40 $SURF2 $LIGHT 0 1.5 $null 9; $ev += $e }
$down = @(); foreach ($c in $cx) { $down += Arrow $sl 794 188 $c 248 $CYAN 2 }
$pp = @()
$pp += Person $sl ($cx[0] - 12.5) 372 0.5 $CYAN 'vera'
$pp += Person $sl ($cx[1] - 12.5) 372 0.5 $AMBER 'leo'
$pp += Person $sl ($cx[2] - 12.5) 372 0.5 $VIOLET 'iris'
$up = @(); foreach ($c in $cx) { $up += Arrow $sl $c 366 $c 293 $AMBER 2 }
$l1 = Label $sl 690 104 210 'TOP-DOWN · QUÉ PASA' $CYAN 10 2
$l2 = Label $sl 690 436 210 'BOTTOM-UP · CÓMO PASA' $AMBER 10 2
$evl = Txt $sl 892 262 60 16 'eventos' 10 $MUTED
Seq $sl (@($plan, $l1) + $down + $ev + @($evl) + $pp + $up + @($l2)) 0.09 $FADE $null -auto
Notes $sl '0:00–0:20 · 20 s' @'
Buenos días. Soy Josue Naranjo y presento la tesis «Generación narrativa bidireccional: planificación Top-Down y emergencia Bottom-Up», con la tutoría del doctor Alejandro Piad. Trata de dos problemas: generar historias con modelos de lenguaje y evaluarlas.
'@ 'Thesis.tex (título, autor, tutor).' 'Portada'

# =====================================================================
# 2 · Gancho
# =====================================================================
$sl = NewSlide 'El detective recibió la solución' 'INTRODUCCIÓN' '2 / 19' $true
$null = Arrow $sl 64 372 896 372 $LINE 1.5 $false $false
$vera = Person $sl 120 225 1.35 $CYAN 'vera'
$leo = Person $sl 300 225 1.35 $AMBER 'leo'
$book = Book $sl 506 318
$key = KeyIcon $sl 522 296 1.2
$door = Door $sl 740 212
$c1 = Txt $sl 79 384 150 40 "{cb:$CYAN|Vera} · detective`r{c:$MUTED|quiere salir}" 15 $TXT $F $false 2
$c2 = Txt $sl 259 384 150 40 "{cb:$AMBER|Leo} · archivero`r{c:$MUTED|oculta una carta}" 15 $TXT $F $false 2
$c3 = Txt $sl 448 384 190 40 "{cb:$AMBER|La llave}, en un libro`r{c:$MUTED|Leo lo sabe; Vera, no}" 15 $TXT $F $false 2
$c4 = Txt $sl 711 384 150 40 "La puerta`r{c:$MUTED|cerrada}" 15 $TXT $F $false 2
Seq $sl @($vera, $c1, $leo, $c2, $book, $key, $c3, $door, $c4) 0.15 $FADE $null -auto
$alert = TBox $sl 480 92 432 92 "{cb:$CORAL|Primera ejecución real del generador}`rEl detective recibió la solución desde el principio." 15 $TXT '#2B1622' $CORAL $false $F 0.12 1
$alert.TextFrame.MarginLeft = 16
$leak = Poly $sl @(516, 298, 430, 202, 200, 202, 172, 226) $CORAL 2 $true
$leakL = Txt $sl 236 180 180 18 "{c:$CORAL|✗} solución de partida" 12 $CORAL $FS
Seq $sl @($alert, $leak, $leakL) 0.25
$msg = Txt $sl 64 444 832 44 "Un LLM escribe con fluidez, pero {cb:$CORAL|no garantiza quién sabe qué} ni que la trama cumpla lo que promete." 20 $TXT $F $false 2 3
Anim $sl $msg 1
Notes $sl '0:20–1:10 · 50 s' @'
Empiezo con un ejemplo didáctico. Vera es detective y quiere salir de un archivo cerrado. Leo, el archivero, quiere ganar tiempo para esconder una carta. La llave está dentro de un libro: Leo lo sabe; Vera, todavía no. Esa diferencia de información es la historia.
[clic] En la primera ejecución real del generador pasó justo lo contrario: el detective recibió la solución desde el principio, y sin esa diferencia no hay misterio.
[clic] Un modelo de lenguaje escribe con fluidez, pero no garantiza quién sabe qué ni que la trama cumpla lo que promete. De ahí parte esta tesis.
'@ 'Vera y Leo: ejemplo didáctico (no son salida del corpus). Incidente real: Generator.tex §2.4.1 (compuertas de conocimiento): «La primera ejecución real le dio al detective la solución de partida».' 'El detective recibió la solución'

# =====================================================================
# 3 · Paradoja narrativa
# =====================================================================
$sl = NewSlide 'La paradoja narrativa' 'INTRODUCCIÓN' '3 / 19'
function SideCard($sl, $x, $col, $head, $sub, $plus, $minus, $mini) {
  $p = @()
  $p += Box $sl $x 100 404 262 $SURF $col 0.06 1.5
  $p += Txt $sl ($x + 24) 118 250 34 $head 26 $col $FS
  $p += Txt $sl ($x + 24) 154 250 20 $sub 13 $MUTED
  $p += Txt $sl ($x + 24) 240 360 104 "{cb:$GREEN|+}   $plus`r{cb:$CORAL|−}   $minus" 18 $BODY
  $p[-1].TextFrame.TextRange.ParagraphFormat.SpaceAfter = 10
  $p += & $mini $sl $x
  Grp $sl $p
}
$miniTD = { param($sl, $x)
  $q = @()
  $q += Box $sl ($x + 316) 124 26 26 $CYAN $null 0 0 $null 9
  foreach ($dx in @(286, 322, 358)) { $q += Arrow $sl ($x + 329) 150 ($x + $dx + 9) 190 $CYAN 1.5; $q += Box $sl ($x + $dx) 192 18 18 $SURF2 $LIGHT 0 1.25 $null 9 }
  $q }
$miniBU = { param($sl, $x)
  $q = @()
  $pts = @(@(322, 128), @(290, 192), @(354, 192))
  $q += Arrow $sl ($x + 331) 137 ($x + 299) 201 $AMBER 1.25 $false $false
  $q += Arrow $sl ($x + 331) 137 ($x + 363) 201 $AMBER 1.25 $false $false
  $q += Arrow $sl ($x + 299) 201 ($x + 363) 201 $AMBER 1.25 $false $false
  foreach ($pt in $pts) { $q += Box $sl ($x + $pt[0]) $pt[1] 18 18 $AMBER $null 0 0 $null 9 }
  $q }
$td = SideCard $sl 64 $CYAN 'Top-Down' 'Generación dirigida por la trama' 'Estructura y compromisos' 'Personajes que ejecutan el plan' $miniTD
$bu = SideCard $sl 492 $AMBER 'Bottom-Up' 'Simulación de personajes' 'Agencia y comportamiento creíble' 'Nadie vela por la estructura' $miniBU
$band = @()
$band += Box $sl 64 384 832 100 $SURF2 $null 0.1
$band += Label $sl 88 398 784 'LOUCHART Y AYLETT (2003) · RIEDL Y YOUNG (2010)' $MUTED 10
$band += Txt $sl 88 422 784 44 "Un híbrido: el plan {cb:$CYAN|baja ↓} y los personajes {cb:$AMBER|suben ↑}." 26 $TXT $FS $false 1 3
$bandG = Grp $sl $band
Anim $sl $td 1; Anim $sl $bu 1; Anim $sl $bandG 1
Notes $sl '1:10–1:55 · 45 s' @'
La literatura ordena los generadores según quién decide la trama.
[clic] En la generación dirigida por la trama, Top-Down, un componente con visión de autor decide los eventos: hay estructura y compromisos, pero los personajes se vuelven ejecutores del plan.
[clic] En la simulación de personajes, Bottom-Up, la trama emerge de agentes con objetivos y memoria: hay agencia, pero nadie vela por la estructura.
[clic] Es la paradoja narrativa: usar solo una renuncia a lo que aporta la otra. Esta tesis propone un híbrido: el plan baja y los personajes suben.
'@ 'Introduction.tex (problemas, paradoja); Background.tex §1.1–1.3. Citas: louchart2003, riedl2010.' 'La paradoja narrativa'

# =====================================================================
# 4 · Tres problemas
# =====================================================================
$sl = NewSlide 'Tres problemas' 'INTRODUCCIÓN' '4 / 19'
$probs = @(
  @('01', $CYAN, 'Compromisos perdidos', 'Los LLMs dejan sin pagar muchas de sus prefiguraciones y se contradicen a lo largo de una historia larga.', 'Yun et al., 2026 · Li et al., 2026'),
  @('02', $AMBER, 'Saber lo que no se puede saber', 'Un personaje revela lo que aún no podía saber; razonar quién sabe qué les cuesta mucho más que a las personas.', 'Ahn et al., 2024 · Kim et al., 2023'),
  @('03', $VIOLET, 'Evaluación poco fiable', 'Escalas absolutas con poco acuerdo y jueces LLM que favorecen los textos de IA. En el antecedente directo, el 1–10 apenas distinguió dos sistemas.', 'Amidei et al., 2019 · Chiang y Lee, 2023 · Panickssery et al., 2024 · Fuentes, 2025')
)
$cards = @(); $i = 0
foreach ($pr in $probs) {
  $x = 64 + $i * 284; $p = @()
  $p += Box $sl $x 100 264 318 $SURF $LINE 0.05 1
  $p += Txt $sl ($x + 22) 116 120 44 $pr[0] 34 $pr[1] $FL
  $p += Box $sl ($x + 22) 164 36 3 $pr[1] $null 0 0 $null 1
  $p += Txt $sl ($x + 22) 176 222 60 $pr[2] 20 $TXT $FS
  $p += Txt $sl ($x + 22) 240 222 120 $pr[3] 14.5 $BODY
  $p += Txt $sl ($x + 22) 370 222 40 $pr[4] 10 $DIM
  $cards += Grp $sl $p; $i++
}
$m4 = Txt $sl 64 436 832 44 "Sin una evaluación fiable no se sabe si un mecanismo {cb:$CORAL|mejora} la historia o solo la {cb:$CORAL|cambia}." 19 $TXT $F $false 2 3
Anim $sl $cards[0] 1; Anim $sl $cards[1] 1; Anim $sl $cards[2] 1; Anim $sl $m4 2 0.6
Notes $sl '1:55–2:45 · 50 s' @'
La tesis parte de tres problemas.
[clic] Primero, los compromisos: los LLMs dejan sin pagar muchas de sus prefiguraciones y se contradicen en historias largas.
[clic] Segundo, el conocimiento: un personaje revela lo que aún no podía saber, y razonar quién sabe qué les resulta mucho más difícil que a las personas.
[clic] Tercero, la evaluación: las escalas absolutas tienen poco acuerdo y los jueces LLM favorecen los textos de IA; en la tesis de Fuentes Rodríguez, el uno a diez apenas distinguió dos sistemas. Sin una evaluación fiable no sabemos si un mecanismo mejora la historia o solo la cambia.
'@ 'Introduction.tex, lista de problemas. Citas: yun2026, li2026, ahn2024, kim2023, amidei2019, chiang2023, zheng2023, panickssery2024, tutone2026, fuentes2025.' 'Tres problemas'

# =====================================================================
# 5 · Diseño de la investigación
# =====================================================================
$sl = NewSlide 'Diseño de la investigación' 'DISEÑO' '5 / 19'
$pb = @()
$pb += Box $sl 64 92 832 96 $SURF $CYAN 0.08 1.25
$pb += Label $sl 84 102 400 'PROBLEMA CIENTÍFICO' $CYAN
$pb += Txt $sl 84 122 792 60 '¿Cómo generar historias con LLMs que conserven los compromisos de su trama sin reducir a los personajes a ejecutores del plan, y cómo evaluarlas de forma fiable sin pedir a un modelo que juzgue su calidad?' 16 $TXT
$null = Grp $sl $pb
$oc = @()
$oc += Box $sl 64 198 410 80 $SURF2 $null 0.1
$oc += Label $sl 82 208 380 'OBJETO DE ESTUDIO' $AMBER
$oc += Txt $sl 82 228 380 44 'La generación automática de historias con modelos de lenguaje.' 14.5 $TXT
$oc += Box $sl 486 198 410 80 $SURF2 $null 0.1
$oc += Label $sl 504 208 380 'CAMPO DE ACCIÓN' $AMBER
$oc += Txt $sl 504 228 380 44 'La generación híbrida en español e inglés y su evaluación con rasgos contables y pares humanos.' 14 $TXT
$ocG = Grp $sl $oc
$og = @()
$og += Box $sl 64 288 832 74 $SURF2 $null 0.1
$og += Label $sl 82 298 500 'OBJETIVO GENERAL' $GREEN
$og += Txt $sl 82 318 796 40 'Desarrollar un generador híbrido con un plan validado y personajes con memoria propia, y una metodología para evaluarlo con recuentos verificables y comparaciones humanas a ciegas.' 14 $TXT
$ogG = Grp $sl $og
$oeL = Label $sl 64 374 600 'OBJETIVOS ESPECÍFICOS · UNO POR CAPÍTULO' $VIOLET
$oes = @('Analizar el estado del arte', 'Diseñar el generador híbrido', 'Diseñar la metodología de evaluación', 'Implementar el sistema', 'Evaluar experimentalmente')
$chips = @($oeL); $i = 0
foreach ($o in $oes) {
  $x = 64 + $i * 169; $p = @()
  $p += Box $sl $x 394 156 92 $SURF $VIOLET 0.1 1
  $p += Label $sl ($x + 14) 404 130 ("CAP. " + ($i + 1)) $VIOLET 10
  $p += Txt $sl ($x + 14) 424 130 56 $o 14.5 $TXT $FS
  $chips += Grp $sl $p; $i++
}
Anim $sl $ocG 1; Anim $sl $ogG 1; Seq $sl $chips 0.15
Notes $sl '2:45–3:35 · 50 s' @'
De ahí el problema científico: cómo generar historias con LLMs que conserven los compromisos de su trama sin reducir a los personajes a ejecutores del plan, y cómo evaluarlas de forma fiable sin pedir a un modelo que juzgue su calidad.
[clic] El objeto de estudio es la generación automática de historias con modelos de lenguaje; el campo de acción, la generación híbrida en español e inglés y su evaluación con rasgos contables y comparaciones humanas.
[clic] El objetivo general es desarrollar ese generador y su metodología de evaluación,
[clic] en cinco objetivos específicos, uno por capítulo: estado del arte, generador, evaluación, implementación y experimentos.
'@ 'Introduction.tex: problema, objeto de estudio, campo de acción, objetivo general y objetivos específicos (correspondencia objetivo → capítulo en el comentario del archivo).' 'Diseño de la investigación'

# =====================================================================
# 6 · Hipótesis y novedad
# =====================================================================
$sl = NewSlide 'Hipótesis y novedad científica' 'DISEÑO' '6 / 19'
$hyp = @(
  @('H1', $CYAN, 'Con un mismo plan, la historia {b|narrada desde una función} difiere de la {b|escrita directamente} en rasgos de personajes y trama, y los lectores la prefieren en al menos un criterio.'),
  @('H2', $AMBER, 'Si cada personaje {b|solo recuerda lo que presenció}, hay menos menciones a hechos que no podía conocer, y los lectores prefieren esas escenas.'),
  @('H3', $CORAL, '{b|Más mecanismos no implican una historia mejor}: mejorar medidas de la prosa no basta para ganar la preferencia de los lectores.')
)
$hs = @(); $i = 0
foreach ($h in $hyp) {
  $y = 92 + $i * 98; $p = @()
  $p += Box $sl 64 $y 540 88 $SURF $LINE 0.08 1
  $p += TBox $sl 82 ($y + 21) 46 46 $h[0] 15 $BG $h[1] $null $true $FS 0
  $p[-1].AutoShapeType = 9
  $p += Txt $sl 144 ($y + 8) 444 72 $h[2] 14.5 $BODY $F $false 1 3
  $hs += Grp $sl $p; $i++
}
$hc = Txt $sl 64 392 540 50 'Se contrastan con {b|recuentos de rasgos} y con la {b|preferencia de lectores a ciegas} en creatividad, personajes y trama.' 13.5 $MUTED
$nv = @()
$nv += Box $sl 624 92 272 392 $SURF $GREEN 0.06 1.25
$nv += Label $sl 644 106 232 'NOVEDAD CIENTÍFICA' $GREEN
$nv += Txt $sl 644 134 232 56 "{c:$GREEN|①} Generador híbrido bidireccional" 17 $TXT $FS
$nv += Txt $sl 644 192 232 96 'Plan validado → función con personajes de memoria propia → narrador que cura sin inventar.' 14 $BODY
$nv += Box $sl 644 292 232 1 $LINE $null 0 0 $null 1
$nv += Txt $sl 644 306 232 56 "{c:$GREEN|②} Evaluación en la que el LLM no juzga" 17 $TXT $FS
$nv += Txt $sl 644 364 232 100 'El modelo cuenta y cita; los lectores deciden; un juez aprende de ellos.' 14 $BODY
$nvG = Grp $sl $nv
Anim $sl $hs[0] 1; Anim $sl $hs[1] 1; Anim $sl $hs[2] 1; Anim $sl $hc 2 0.4; Anim $sl $nvG 1
Notes $sl '3:35–4:20 · 45 s' @'
Planteamos tres hipótesis, que se contrastan con recuentos y con la preferencia de lectores a ciegas.
[clic] H1: con un mismo plan, la historia narrada desde una simulación difiere de la escrita directamente, y los lectores la prefieren en al menos un criterio.
[clic] H2: si cada personaje solo recuerda lo que presenció, habrá menos menciones a hechos que no podía conocer, y los lectores lo preferirán.
[clic] H3: más mecanismos no implican una historia mejor; mejorar medidas de la prosa no basta para ganar la preferencia.
[clic] La novedad está en dos aportaciones: el generador híbrido y una evaluación en la que el modelo cuenta y cita, pero no juzga.
'@ 'Introduction.tex: hipótesis H1–H3 y novedad científica. Las hipótesis no fijan umbrales de antemano.' 'Hipótesis y novedad científica'

# =====================================================================
# 7 · Posición en el estado del arte
# =====================================================================
$sl = NewSlide 'Qué faltaba en el estado del arte' 'ESTADO DEL ARTE' '7 / 19'
$cols = @(@(336, $CYAN, 'Plan validado por código'), @(528, $AMBER, 'Cada personaje solo sabe lo que presenció'), @(720, $CORAL, 'Narrador que cura la simulación sin inventar'))
foreach ($c in $cols) { $null = TBox $sl $c[0] 94 180 62 $c[2] 13 $TXT $SURF2 $c[1] $true $FS 0.12 }
$sym = @{ 'y' = @('✓', $GREEN); 'p' = @('◐', $AMBER); 'n' = @('✗', $CORAL); 'd' = @('—', $MUTED) }
$rows = @(
  @('DOC · Agents'' Room', 'Yang 2023 · Huot 2025', 'p', 'plan sin validar', 'n', 'el autor escribe a todos', 'n', ''),
  @('PLOTTER', 'Gu 2026', 'y', 'grafo causal', 'n', 'un solo generador', 'n', ''),
  @('StoryBox', 'Chen 2026', 'n', 'trama emergente', 'd', 'no consta', 'p', 'narrador separado'),
  @('Yu et al.', '2025 · vecino más cercano', 'p', 'plan sin validar', 'p', 'historial común', 'p', 'reescribe desde el plan'),
  @('Esta tesis', 'generador híbrido', 'y', 'plan + promesas', 'y', 'percepción por código', 'y', 'cura sin inventar')
)
$rowG = @(); $r = 0
foreach ($row in $rows) {
  $mine = ($r -eq 4)
  if ($mine) { $y = 398; $h = 56 } else { $y = 166 + $r * 56; $h = 50 }
  $p = @()
  if ($mine) { $p += Box $sl 64 $y 836 $h '#0C2A3D' $CYAN 0.15 1.5 } else { $p += Box $sl 64 $y 836 $h $SURF $null 0.15 }
  $nm = Txt $sl 84 $y 240 $h "$($row[0])`r$($row[1])" 15 $TXT $FS $false 1 3
  $q2 = $nm.TextFrame.TextRange.Paragraphs(2); $q2.Font.Size = 10.5; $q2.Font.Color.RGB = (C $MUTED); $q2.Font.Name = $F
  $p += $nm
  for ($k = 0; $k -lt 3; $k++) {
    $s = $sym[$row[2 + 2 * $k]]; $cx0 = $cols[$k][0]
    $p += Txt $sl ($cx0 + 12) $y 28 $h $s[0] 20 $s[1] $FY $false 2 3
    if ($row[3 + 2 * $k]) { $p += Txt $sl ($cx0 + 44) $y 136 $h $row[3 + 2 * $k] 12.5 $MUTED $F $false 1 3 }
  }
  $rowG += Grp $sl $p; $r++
}
$null = Txt $sl 64 466 836 18 "{c:$GREEN|✓} cumple    {c:$AMBER|◐} en parte    {c:$CORAL|✗} no    — no consta en la revisión    ·    revisión no exhaustiva (Cap. 1)" 11 $MUTED $FY
Seq $sl $rowG[0..3] 0.18
Anim $sl $rowG[4] 1
Notes $sl '4:20–5:00 · 40 s' @'
Busqué tres piezas a la vez: un plan validado por código, personajes que solo saben lo que presenciaron y un narrador que cura la simulación sin inventar.
[clic] DOC y Agents' Room planifican, pero no validan el plan. PLOTTER valida su grafo causal, pero escribe con un solo generador. StoryBox separa agentes y narrador, sin plan. Yu et al., el vecino más cercano, combina plan, personajes y reescritura, pero no valida el plan ni impone privacidad entre personajes.
[clic] En la literatura revisada, que no es exhaustiva, no encontramos un generador que reúna las tres piezas.
'@ 'Background.tex §1.6 «Posición de este trabajo» y §1.1, §1.3 (DOC, Agents'' Room, PLOTTER, StoryBox, Yu et al.). «No consta»: la revisión no describe la percepción en StoryBox.' 'Qué faltaba en el estado del arte'

# =====================================================================
# 8 · Arquitectura
# =====================================================================
$sl = NewSlide 'Tres decisiones separadas' 'GENERADOR' '8 / 19'
function Band($sl, $x, $y, $w, $h, $col, $text, $align = 1) {
  $b = Box $sl $x $y $w $h $null $col 0.06 1
  $b.Line.DashStyle = 4
  $l = Label $sl ($x + 12) ($y + 5) ($w - 24) $text $col 9.5 $align
  @($b, $l)
}
$xs = @(64, 239, 414, 589, 764)
$b1 = Band $sl 50 94 860 108 $CYAN 'TOP-DOWN · QUÉ PASA'
$r1 = @(
  (Node $sl $xs[0] 124 140 66 'Petición' 'texto libre o ficha' $CYAN),
  (Node $sl $xs[1] 124 140 66 'Análisis' 'perfil, mundo, personajes' $CYAN),
  (Node $sl $xs[2] 124 140 66 'Plan' 'grafo de eventos validado' $CYAN '!!plan'),
  (Node $sl $xs[3] 124 140 66 'Promesas' 'abrir · progresar · pagar' $CYAN),
  (Node $sl $xs[4] 124 140 66 'Guion' 'actos y escenas' $CYAN)
)
$a1 = @(); for ($k = 0; $k -lt 4; $k++) { $a1 += Arrow $sl ($xs[$k] + 142) 157 ($xs[$k + 1] - 2) 157 $MUTED 1.75 }
$b2 = Band $sl 50 260 518 108 $AMBER 'BOTTOM-UP · CÓMO PASA' 3
$b3 = Band $sl 578 260 332 108 $CORAL 'DISCURSO · CÓMO SE CUENTA'
$r2 = @(
  (Node $sl $xs[0] 290 140 66 'Reparto' 'compuertas de conocimiento' $AMBER),
  (Node $sl $xs[1] 290 140 66 'Función' 'director y actores' $AMBER '!!funcion'),
  (Node $sl $xs[2] 290 140 66 'Registro' 'lo que se dijo, hizo y pensó' $AMBER)
)
$r3 = @(
  (Node $sl $xs[3] 290 140 66 'Narrador' 'cura sin inventar' $CORAL),
  (Node $sl $xs[4] 290 140 66 'Historia' 'prosa final' $CORAL)
)
$a2 = @(); for ($k = 0; $k -lt 2; $k++) { $a2 += Arrow $sl ($xs[$k] + 142) 323 ($xs[$k + 1] - 2) 323 $MUTED 1.75 }
$a3 = @((Arrow $sl ($xs[2] + 142) 323 ($xs[3] - 2) 323 $MUTED 1.75), (Arrow $sl ($xs[3] + 142) 323 ($xs[4] - 2) 323 $MUTED 1.75))
$gr = Poly $sl @(834, 192, 834, 230, 134, 230, 134, 288) $MUTED 1.75
$nar = Poly $sl @(659, 122, 659, 84, 932, 84, 932, 323, 906, 323) $CORAL 1.75 $true
$narL = Txt $sl 668 66 240 16 'formato narrativo: escribir desde el plan' 10.5 $CORAL $F
$narL.TextFrame.TextRange.Font.Italic = -1
$pr = @()
$pr += Box $sl 64 392 832 88 $SURF2 $null 0.1
$pr += Txt $sl 84 402 792 34 "El modelo {cb:$CYAN|propone}; el código {cb:$GREEN|decide}." 24 $TXT $FS $false 2 3
$pr += Txt $sl 84 440 792 32 'Toda salida con estructura se valida contra invariantes; si falla, los errores vuelven al prompt. Quién vio qué, y en qué orden ocurre todo, lo calcula el código.' 12.5 $MUTED $F $false 2 1
$prG = Grp $sl $pr
Seq $sl (@($b1[0], $b1[1]) + @($r1[0], $a1[0], $r1[1], $a1[1], $r1[2], $a1[2], $r1[3], $a1[3], $r1[4])) 0.1
Seq $sl (@($gr, $b2[0], $b2[1]) + @($r2[0], $a2[0], $r2[1], $a2[1], $r2[2])) 0.1
Seq $sl (@($b3[0], $b3[1], $a3[0], $r3[0], $a3[1], $r3[1])) 0.1
Seq $sl @($nar, $narL, $prG) 0.3
Notes $sl '5:00–5:55 · 55 s' @'
La arquitectura separa tres decisiones.
[clic] Arriba, qué pasa: la petición se analiza, se construye un plan que el código valida como grafo, se traza un contrato de promesas y un dramaturgo lo convierte en guion de actos y escenas.
[clic] Abajo, cómo pasa: se reparte el conocimiento inicial y unos actores representan cada escena en una función, cuyo único producto es un registro.
[clic] Al final, cómo se cuenta: un narrador convierte ese registro en la historia.
[clic] La ruta punteada escribe directamente desde el plan; así se comparan ambas sobre la misma entrada, que es H1. Y un principio lo recorre todo: el modelo propone y el código decide.
'@ 'Generator.tex §2.1 y Figura fig:arquitectura (Graphics/arquitectura.tex). Formatos: narrativo, guion y simulado.' 'Tres decisiones separadas'

# =====================================================================
# 9 · El plan como grafo
# =====================================================================
$sl = NewSlide 'El plan es un grafo que el código valida' 'GENERADOR · PLAN' '9 / 19' $true
$null = Box $sl 48 92 640 400 $SURF $CYAN 0.03 1.25 '!!plan'
$null = Label $sl 64 100 300 'PLAN · GRAFO DE EVENTOS' $CYAN 10
$nodes = [ordered]@{
  e1 = @(64, 262, 'Leo cierra la puerta'); e2 = @(200, 150, 'Vera halla una nota'); e3 = @(346, 150, 'Vera descifra la nota')
  e5 = @(492, 150, 'Vera encuentra la llave'); e4 = @(316, 380, 'Leo esconde la carta'); e6 = @(556, 262, 'Vera abre la puerta')
}
$N = @{}
foreach ($k in $nodes.Keys) { $v = $nodes[$k]; $N[$k] = TBox $sl $v[0] $v[1] 118 54 $v[2] 12.5 $TXT $SURF2 '#CBD5E1' $false $F 0.2 }
$E = @{}
$E['12'] = Arrow $sl 150 262 228 206 '#CBD5E1' 1.5
$E['23'] = Arrow $sl 318 177 344 177 '#CBD5E1' 1.5
$E['35'] = Arrow $sl 464 177 490 177 '#CBD5E1' 1.5
$E['56'] = Arrow $sl 560 204 604 260 '#CBD5E1' 1.5
$E['14'] = Arrow $sl 182 304 330 378 '#CBD5E1' 1.5
$E['46'] = Arrow $sl 434 380 554 304 '#CBD5E1' 1.5
Seq $sl @($N.e1, $E['12'], $N.e2, $E['23'], $N.e3, $E['35'], $N.e5, $E['56'], $N.e6, $E['14'], $N.e4, $E['46']) 0.1
$sig = @(); $ord = @('e1', 'e2', 'e3', 'e4', 'e5', 'e6'); $i = 1
foreach ($k in $ord) { $v = $nodes[$k]; $b = TBox $sl ($v[0] - 9) ($v[1] - 9) 22 22 "$i" 10.5 $BG $CYAN $null $true $FS 0; $b.AutoShapeType = 9; $sig += $b; $i++ }
$ck = @(); $y = 132
$ckText = @('Grafo acíclico', 'Referencias que existen', '≥ 2 eventos por capítulo', 'Orden topológico σ', 'σ(a) < σ(g) < σ(r)', 'Pago principal en el último capítulo')
$null = Box $sl 704 92 208 400 $SURF2 $null 0.05
$null = Label $sl 720 104 180 'EL CÓDIGO COMPRUEBA' $CYAN 10
foreach ($t in $ckText) { $ck += Txt $sl 720 $y 180 40 "{c:$GREEN|✓}  $t" 13.5 $BODY $F $false 1 3; $y += 44 }
$rep = Txt $sl 720 404 180 64 "{c:$CORAL|✗}  Si falla: los errores vuelven al prompt de reparación." 13 $CORAL $F $false 1 3
Seq $sl ($sig + $ck[0..3]) 0.08
$rings = @()
foreach ($k in @('e1', 'e3', 'e6')) { $v = $nodes[$k]; $rings += Box $sl ($v[0] - 5) ($v[1] - 5) 128 64 $null $GREEN 0.25 2.25 }
$rl = @()
$rl += Txt $sl 64 322 118 16 'abre (a)' 11 $GREEN $FS $false 2
$rl += Txt $sl 372 127 118 14 'progresa (g)' 10.5 $GREEN $FS $false 2
$rl += Txt $sl 556 322 118 16 'paga (r)' 11 $GREEN $FS $false 2
$fx = TBox $sl 64 440 600 40 "Promesa «¿Saldrá Vera?»:   σ(a) = 1  <  σ(g) = 3  <  σ(r) = 6" 16 $TXT '#0C2A3D' $null $false $FM 0.2
Seq $sl ($rings + $rl + @($fx, $ck[4], $ck[5])) 0.1
$cyc = Poly $sl @(640, 262, 640, 122, 259, 122, 259, 148) $CORAL 2 $true
$cycL = Txt $sl 380 100 290 16 "{c:$CORAL|✗} ciclo: el código rechaza el plan" 11.5 $CORAL $FS $false 3
Seq $sl @($cyc, $cycL, $rep) 0.2
Notes $sl '5:55–6:50 · 55 s' @'
El plan es un grafo de eventos con dependencias causales o temporales.
[clic] En el ejemplo, Vera no puede encontrar la llave sin descifrar antes la nota.
[clic] El código acepta el plan solo si es acíclico y sus referencias existen, y calcula un orden topológico estable, sigma, el único orden en que confía el resto del sistema.
[clic] Sobre ese orden valida el contrato de promesas: cada promesa se abre, progresa y se paga, en ese orden. «¿Saldrá Vera?» se abre en el evento 1, progresa en el 3 y se paga en el 6.
[clic] Si el modelo propone un ciclo, el plan se rechaza y los errores vuelven al prompt para repararlo.
'@ 'Generator.tex §2.2 (plan validado; σ) y §2.2.1 (promesas, Piad Morffis 2026 a partir de Sanderson). Los eventos de Vera y Leo son didácticos.' 'El plan es un grafo que el código valida'

# =====================================================================
# 10 · La función: quién sabe qué
# =====================================================================
$sl = NewSlide 'La función: cada uno sabe lo que vio' 'GENERADOR · FUNCIÓN' '10 / 19' $true
$null = Box $sl 48 92 584 124 $SURF $AMBER 0.06 1.25 '!!funcion'
$null = Label $sl 60 98 400 'TRES TIPOS DE TURNO' $AMBER 9.5
function Turn($sl, $x, $col, $lab, $text) {
  $p = @()
  $p += Box $sl $x 116 180 90 $SURF2 $col 0.1 1.5
  $p += Label $sl ($x + 12) 124 156 $lab $col 9.5
  $p += Txt $sl ($x + 12) 142 156 58 $text 13 $TXT $F $false 1 3
  Grp $sl $p
}
$T1 = Turn $sl 60 $CYAN 'PÚBLICO' 'Vera: «¿Quién cerró la puerta?»'
$T2 = Turn $sl 252 $AMBER 'SUSURRO' 'Leo a Iris: «Distráela.»'
$T3 = Turn $sl 444 $VIOLET 'PENSAMIENTO' 'Leo: la llave está en el libro.'
$nbX = @(60, 252, 444); $who = @(@('Vera', $CYAN, 'vera'), @('Leo', $AMBER, 'leo'), @('Iris', $VIOLET, 'iris'))
for ($k = 0; $k -lt 3; $k++) {
  $x = $nbX[$k]
  $null = Box $sl $x 316 180 168 $SURF2 '#475569' 0.06 1
  $null = Person $sl ($x + 10) 322 0.36 $who[$k][1] $who[$k][2]
  $null = Txt $sl ($x + 38) 326 136 30 "Memoria de {cb:$($who[$k][1])|$($who[$k][0])}" 13 $BODY $F $false 1 3
}
function Entry($sl, $x, $row, $markup, $col = $BODY) { Txt $sl ($x + 8) (366 + $row * 38) 168 34 $markup 12 $col $F $false 1 3 }
$k1 = @(
  (Arrow $sl 150 208 110 314 $CYAN 1.75), (Arrow $sl 150 208 302 314 $CYAN 1.75), (Arrow $sl 150 208 494 314 $CYAN 1.75),
  (Entry $sl 60 0 "{c:$CYAN|●} «¿Quién cerró la puerta?»"), (Entry $sl 252 0 "{c:$CYAN|●} «¿Quién cerró la puerta?»"), (Entry $sl 444 0 "{c:$CYAN|●} «¿Quién cerró la puerta?»")
)
$k2 = @(
  (Arrow $sl 342 208 342 314 $AMBER 1.75), (Arrow $sl 342 208 534 314 $AMBER 1.75),
  (Entry $sl 60 1 "{c:$CORAL|✗} el susurro no le llega" $MUTED), (Entry $sl 252 1 "{c:$AMBER|●} susurró: «Distráela.»"), (Entry $sl 444 1 "{c:$AMBER|●} Leo: «Distráela.»")
)
$k3 = @(
  (Arrow $sl 534 208 382 314 $VIOLET 1.75),
  (Entry $sl 60 2 "{c:$CORAL|✗} el pensamiento no le llega" $MUTED), (Entry $sl 252 2 "{c:$VIOLET|●} la llave está en el libro"), (Entry $sl 444 2 "{c:$CORAL|✗} el pensamiento no le llega" $MUTED)
)
$null = Box $sl 648 92 264 392 $SURF $null 0.05
$null = Label $sl 664 104 236 'REGLAS DE LA FUNCIÓN' $AMBER 10
$null = Txt $sl 664 126 236 58 'Cada actor es una llamada al LLM por turno y {b|no ve el plan ni el guion}.' 13.5 $BODY
$rules = @(
  (Txt $sl 664 190 236 52 'La percepción la {b|calcula el código}: no hay almacén común que filtrar.' 13.5 $BODY),
  (Txt $sl 664 248 236 70 'El {b|director} sugiere, no dicta; si un beat se estanca, ocurre un {b|suceso del mundo}.' 13.5 $BODY),
  (Txt $sl 664 322 236 50 'El {b|narrador} cura el registro {b|sin inventar}.' 13.5 $BODY),
  (TBox $sl 664 384 232 84 "{cb:$GREEN|62 contextos auditados}`r0 pensamientos o susurros ajenos (v7.5)" 12.5 $TXT '#0E2B25' $GREEN $false $F 0.1)
)
Seq $sl (@($T1) + $k1) 0.1
Seq $sl (@($T2) + $k2) 0.1
Seq $sl (@($T3) + $k3) 0.1
Seq $sl $rules 0.15
Notes $sl '6:50–8:00 · 70 s' @'
La mitad Bottom-Up es la función. Cada personaje lo interpreta un actor, una llamada al modelo por turno, que nunca ve el plan ni el guion.
[clic] Quién percibe cada turno lo decide el código. Un turno público llega a la memoria de todos los presentes.
[clic] Un susurro, solo a quien habla y a su destinataria: Vera no recibe la orden de Leo.
[clic] Y un pensamiento, solo a quien lo piensa. No hay un almacén común que se filtre: lo que un personaje no presenció nunca se escribió en su memoria.
[clic] Un director ve el plan, sugiere sin dictar y, si un beat se estanca, introduce un suceso del mundo. El narrador cura el registro sin inventar. En una auditoría de 62 contextos reales no apareció ningún pensamiento ni susurro ajeno.
'@ 'Generator.tex §2.4 (reparto, memoria, director) y §2.5 (narrador). Auditoría de 62 contextos: Experiments.tex §5.2.1 (versión 7.5, resultado en docs/resumen.md; es evidencia indirecta para H2). Iris es un personaje didáctico.' 'La función: cada uno sabe lo que vio'

# =====================================================================
# 11 · Las tres evaluaciones
# =====================================================================
$sl = NewSlide 'Evaluar sin pedirle a un modelo que juzgue' 'EVALUACIÓN' '11 / 19'
$ex = @(64, 281, 498, 715)
$eb1 = Band $sl 50 94 860 108 $CYAN 'MECÁNICA · LA MÁQUINA CUENTA'
$er1 = @(
  (Node $sl $ex[0] 124 180 66 'Historia' 'solo el texto' $CYAN),
  (Node $sl $ex[1] 124 180 66 'Extractor (LLM)' 'recuentos con cita' $CYAN '!!extractor'),
  (Node $sl $ex[2] 124 180 66 'Código' '¿la cita está en el texto?' $CYAN),
  (Node $sl $ex[3] 124 180 66 'Tabla de rasgos' 'por historia' $CYAN)
)
$ea1 = @(); for ($k = 0; $k -lt 3; $k++) { $ea1 += Arrow $sl ($ex[$k] + 182) 157 ($ex[$k + 1] - 2) 157 $MUTED 1.75 }
$eb2 = Band $sl 50 266 432 108 $AMBER 'HUMANA · EL GUSTO'
$er2 = @((Node $sl $ex[0] 296 180 66 'Pares a ciegas' 'tres criterios' $AMBER), (Node $sl $ex[1] 296 180 66 'Orden humano' 'Bradley-Terry' $AMBER))
$ea2 = Arrow $sl ($ex[0] + 182) 329 ($ex[1] - 2) 329 $MUTED 1.75
$eb3 = Band $sl 488 266 422 108 $VIOLET 'INTERMEDIA · TRADUCE UNA A LA OTRA' 3
$er3 = @((Node $sl $ex[2] 296 180 66 'Juez aprendido' 'validado fuera de muestra' $VIOLET), (Node $sl $ex[3] 296 180 66 'Ranking del corpus' 'y las diez mejores' $VIOLET))
$ea3 = @((Arrow $sl ($ex[1] + 182) 329 ($ex[2] - 2) 329 $MUTED 1.75), (Arrow $sl ($ex[2] + 182) 329 ($ex[3] - 2) 329 $MUTED 1.75))
$tj = Poly $sl @(805, 192, 805, 232, 588, 232, 588, 294) $VIOLET 1.75
$tjL = Txt $sl 610 214 180 14 '24 rasgos núcleo' 10.5 $VIOLET $FS
$tr = Poly $sl @(897, 157, 930, 157, 930, 329, 899, 329) $MUTED 1.5 $true
$tr.Line.DashStyle = 4
$st = TBox $sl 64 398 832 76 "Ningún modelo juzga la calidad: {cb:$CYAN|el LLM cuenta y cita}, {cb:$AMBER|los lectores prefieren}, {cb:$VIOLET|el juez aprende de ellos}." 17 $TXT $SURF2 $null $false $F 0.1
Seq $sl (@($eb1[0], $eb1[1], $er1[0], $ea1[0], $er1[1], $ea1[1], $er1[2], $ea1[2], $er1[3])) 0.1
Seq $sl (@($eb2[0], $eb2[1], $er2[0], $ea2, $er2[1])) 0.1
Seq $sl (@($eb3[0], $eb3[1], $ea3[0], $er3[0], $tj, $tjL, $ea3[1], $er3[1], $tr)) 0.1
Anim $sl $st 1
Notes $sl '8:00–8:40 · 40 s' @'
Paso a la evaluación, la segunda aportación. Tiene tres partes.
[clic] La mecánica escala: un LLM cuenta rasgos de cada historia y el código verifica cada cita.
[clic] La humana decide la calidad: lectores que comparan pares a ciegas.
[clic] La intermedia es un juez aprendido de esas preferencias, que traduce rasgos en orden y debe validarse fuera de muestra.
[clic] Así, ninguna cifra automática sustituye a una persona que prefiere una historia a otra.
'@ 'Evaluation.tex §3.1 y Figura fig:evaluacion (Graphics/evaluacion.tex).' 'Evaluar sin pedirle a un modelo que juzgue'

# =====================================================================
# 12 · Rasgos con cita verificada
# =====================================================================
$sl = NewSlide 'Rasgos: el modelo cuenta y cita' 'EVALUACIÓN · RASGOS' '12 / 19' $true
$null = Box $sl 48 92 468 396 $SURF $CYAN 0.04 1.25 '!!extractor'
$null = Label $sl 64 102 430 'RASGO «MENTIRAS» · OCURRENCIAS' $CYAN 10
$null = Box $sl 64 124 436 90 '#0A1324' $LINE 0.08 1
$null = Txt $sl 80 132 406 76 "{c:$MUTED|¶ 14}   —{cb:$AMBER|No sé de qué llave me habla} —dijo Leo, y se guardó el libro bajo el brazo." 15 $TXT 'Georgia' $false 1 3
$ok = @()
$ok += Box $sl 64 226 436 120 $SURF2 $null 0.08
$ok += Txt $sl 80 236 404 58 "rasgo:   mentiras`rpárrafo: 14`rcita:    «No sé de qué llave me habla»" 12 $BODY $FC
$ok += Txt $sl 80 298 404 40 "{cb:$GREEN|✓}  El código encuentra la cita, carácter por carácter, en el ¶ 14." 13.5 $TXT $F $false 1 3
$okG = Grp $sl $ok
$ko = @()
$ko += Box $sl 64 356 436 122 $SURF2 $CORAL 0.08 1
$ko += Txt $sl 80 366 404 20 'párrafo: 9 · cita: «Nunca vi esa carta»' 12 $BODY $FC
$ko += Txt $sl 80 392 404 78 "{cb:$CORAL|✗}  No aparece en el ¶ 9 → una reparación → si vuelve a fallar, el rasgo queda {b|fallido}: un dato que falta, no un cero." 13.5 $BODY $F $false 1 3
$koG = Grp $sl $ko
$null = Label $sl 536 100 376 '24 RASGOS NÚCLEO · FIJADOS ANTES DE VER VOTOS' $VIOLET 10
$bars = @(@('Trama', 13, $CYAN), @('Personajes', 7, $AMBER), @('Creatividad', 3, $VIOLET), @('Longitud · covariable sin criterio', 1, $SLATE))
$bshapes = @(); $y = 128
foreach ($b in $bars) {
  $w = $b[1] * 20
  $lab = Txt $sl 536 $y 370 18 $b[0] 14 $TXT $FS
  $bar = Box $sl 536 ($y + 22) $w 20 $b[2] $null 0.3
  $val = Txt $sl (536 + $w + 10) ($y + 18) 50 26 "$($b[1])" 18 $b[2] $FS
  $bshapes += ,@($lab, $bar, $val); $y += 58
}
$split = @()
$split += Label $sl 536 364 376 'ORIGEN' $MUTED 10
$split += TBox $sl 536 384 279 24 '18 extraídos con cita' 11.5 $BG $CYAN $null $true $FS 0.3
$split += TBox $sl 818 384 93 24 '6 por código' 11 $BG $GREEN $null $true $FS 0.3
$split += Txt $sl 536 418 376 60 'De un catálogo de ~140 rasgos, solo los núcleo entran al juez: con pocas comparaciones, más variables sobreajustan.' 12 $MUTED
Anim $sl $okG 1
Anim $sl $koG 1
$i = 0
foreach ($bs in $bshapes) {
  if ($i -eq 0) { Anim $sl $bs[0] 1 } else { Anim $sl $bs[0] 2 ($i * 0.25) }
  Anim $sl $bs[1] 2 ($i * 0.25) $WIPE 0.5 $LEFT
  Anim $sl $bs[2] 2 ($i * 0.25 + 0.35)
  $i++
}
After $sl $split 1.3 0.12
Notes $sl '8:40–9:25 · 45 s' @'
Un rasgo es un recuento que cualquier lector podría comprobar.
[clic] Cada ocurrencia lleva una cita literal y su párrafo, y el código comprueba que aparece carácter por carácter.
[clic] Si no aparece, el extractor tiene una oportunidad de reparar; si vuelve a fallar, el rasgo queda fallido: un dato que falta, no un cero.
[clic] De un catálogo de unos 140 rasgos, 24 son núcleo, fijados antes de ver una sola preferencia: 13 de trama, 7 de personajes, 3 de creatividad y la longitud como covariable. 18 se extraen con cita y 6 se calculan por código.
'@ 'Evaluation.tex §3.2 (rasgos, catálogo, lista núcleo; Tabla tab:nucleo). Las citas de Leo son didácticas.' 'Rasgos: el modelo cuenta y cita'

# =====================================================================
# 13 · Pares a ciegas y juez
# =====================================================================
$sl = NewSlide 'Los lectores deciden; el juez aprende' 'EVALUACIÓN · LECTORES Y JUEZ' '13 / 19'
$lp = @()
$lp += Box $sl 48 92 420 396 $SURF $AMBER 0.04 1.25
$lp += Label $sl 64 102 380 'PARES A CIEGAS · TRES PREGUNTAS' $AMBER 10
foreach ($d in @(@(84, 'Historia A'), @(276, 'Historia B'))) {
  $lp += Box $sl $d[0] 126 156 92 $SURF2 '#CBD5E1' 0.06 1
  $lp += Txt $sl $d[0] 134 156 20 $d[1] 14 $TXT $FS $false 2
  for ($q = 0; $q -lt 3; $q++) { $lp += Box $sl ($d[0] + 18) (166 + $q * 14) (120 - $q * 22) 4 '#475569' $null 0.5 }
}
$lpG = Grp $sl $lp
$qs = @('¿Cuál tiene más {b|creatividad}?', '¿En cuál están mejor desarrollados los {b|personajes}?', '¿En cuál está la {b|trama} más interesante?')
$qsh = @(); $y = 232
foreach ($q in $qs) {
  $p = @()
  $p += Txt $sl 64 $y 388 20 $q 13.5 $BODY
  $p += TBox $sl 64 ($y + 22) 48 22 'A' 11 $TXT $SURF2 $LINE $true $FS 0.3
  $p += TBox $sl 118 ($y + 22) 48 22 'B' 11 $TXT $SURF2 $LINE $true $FS 0.3
  $p += TBox $sl 172 ($y + 22) 128 22 'No puedo decidir' 10.5 $TXT $SURF2 $LINE $false $F 0.3
  $qsh += Grp $sl $p; $y += 56
}
$lnote = Txt $sl 64 404 388 72 'Texto plano, sin títulos ni pistas del método. El protocolo incluye {b|líneas base de un solo prompt}. Sin escalas de 1 a 10.' 12.5 $MUTED
$bt = @()
$bt += Box $sl 484 92 428 186 $SURF $LINE 0.05 1
$bt += Label $sl 500 102 396 'AGREGACIÓN · BRADLEY-TERRY' $AMBER 10
$bt += Txt $sl 500 128 396 36 'P(i ≻ j) = exp(β_{i}) / (exp(β_{i}) + exp(β_{j}))' 18 $TXT $FM $false 2 3
$bt += Txt $sl 500 178 396 90 'Una fuerza β por historia, solo si el grafo de comparaciones es {b|conexo}. Intervalos por {b|bootstrap de lectores}, no de votos.' 13 $BODY
$gx = @(@(520, 236), @(566, 218), @(612, 240), @(658, 220), @(590, 262))
foreach ($ed in @(@(0, 1), @(1, 2), @(2, 3), @(0, 4), @(4, 2), @(1, 4))) { $a0 = $gx[$ed[0]]; $a1 = $gx[$ed[1]]; $bt += Arrow $sl ($a0[0] + 7) ($a0[1] + 7) ($a1[0] + 7) ($a1[1] + 7) $AMBER 1.25 $false $false }
foreach ($g in $gx) { $bt += Box $sl $g[0] $g[1] 14 14 $SURF2 $AMBER 0 1.5 $null 9 }
$bt += Txt $sl 690 232 200 30 "grafo {cb:$GREEN|conexo}: hay orden global" 11.5 $MUTED $F $false 1 3
$btG = Grp $sl $bt
$jz = @()
$jz += Box $sl 484 290 428 198 $SURF $VIOLET 0.05 1.25
$jz += Label $sl 500 300 396 'JUEZ APRENDIDO · UNO POR CRITERIO' $VIOLET 10
$jz += Txt $sl 500 324 396 36 'P(A ≻_{c} B) = σ( w_{c}^{⊤} (z_{A} − z_{B}) )' 19 $TXT $FM $false 2 3
$jz += Txt $sl 500 364 396 34 'z: los 24 rasgos núcleo estandarizados · regresión logística por pares con L2' 11.5 $MUTED
$jz += Txt $sl 500 402 396 76 "Validación {b|fuera de muestra} (deja fuera una historia o una familia):`rdebe superar al {b|azar (0,5)} y a un {b|juez que solo ve la longitud}." 12.5 $BODY
$jzG = Grp $sl $jz
Seq $sl (@($lpG) + $qsh + @($lnote)) 0.15
Anim $sl $btG 1
Anim $sl $jzG 1
Notes $sl '9:25–10:10 · 45 s' @'
La calidad la deciden los lectores, sin escalas.
[clic] Ante dos historias a ciegas responden tres preguntas por separado: creatividad, personajes y trama, con la opción «No puedo decidir». El protocolo incluye siempre líneas base de un solo prompt.
[clic] Los votos se agregan con Bradley-Terry, que da a cada historia una fuerza, siempre que el grafo de comparaciones sea conexo.
[clic] El juez hace esa fuerza función de los 24 rasgos: una regresión logística por pares. Con pocas historias cualquier modelo acierta dentro de la muestra; por eso se valida fuera de ella, frente al azar y frente a un juez que solo ve la longitud.
'@ 'Evaluation.tex §3.4 (pares, Tabla tab:criterios, agregación Bradley-Terry) y §3.5 (juez).' 'Los lectores deciden; el juez aprende'

# =====================================================================
# 14 · Implementación
# =====================================================================
$sl = NewSlide 'Un sistema reproducible' 'IMPLEMENTACIÓN' '14 / 19'
function Pkg($sl, $x, $y, $name, $desc) {
  $b = Box $sl $x $y 170 72 $SURF2 $CYAN 0.12 1.25
  $tf = $b.TextFrame; $tf.WordWrap = -1; $tf.VerticalAnchor = 3; $tf.MarginLeft = 6; $tf.MarginRight = 6
  Rich $b "$name`r$desc" 11.5 $MUTED $F $false 2
  $p1 = $b.TextFrame.TextRange.Paragraphs(1); $p1.Font.Name = $FC; $p1.Font.Size = 14; $p1.Font.Color.RGB = (C $CYAN); $p1.Font.Bold = -1
  $b
}
$pk = @(
  (Pkg $sl 64 108 'asg-telegram' 'bot y estudio a ciegas'),
  (Pkg $sl 64 198 'asg-studio' 'StageCraft y lectura ciega'),
  (Pkg $sl 284 153 'asg-stagecraft' 'generador, proveedores, cuota'),
  (Pkg $sl 504 153 'asg-evaluation' 'rasgos, estudio, juez, ranking'),
  (Pkg $sl 724 153 'asg-core' 'escritura atómica, medidas')
)
$pa = @((Arrow $sl 236 144 282 182 $MUTED 1.75), (Arrow $sl 236 234 282 206 $MUTED 1.75), (Arrow $sl 456 189 502 189 $MUTED 1.75), (Arrow $sl 676 189 722 189 $MUTED 1.75))
Seq $sl @($pk[0], $pk[1], $pa[0], $pa[1], $pk[2], $pa[2], $pk[3], $pa[3], $pk[4]) 0.1 $FADE $null -auto
$disk = TBox $sl 340 270 304 46 'Artefactos en disco · JSON, Markdown, SQLite' 12.5 $TXT $null $MUTED $false $F 0.15
$disk.Line.DashStyle = 4
$w1 = Arrow $sl 369 227 369 268 $MUTED 1.5 $true
$w2 = Arrow $sl 589 268 589 227 $MUTED 1.5 $true
$w1l = Txt $sl 376 238 60 14 'escribe' 10.5 $MUTED; $w1l.TextFrame.TextRange.Font.Italic = -1
$w2l = Txt $sl 548 238 36 14 'lee' 10.5 $MUTED $F $false 3; $w2l.TextFrame.TextRange.Font.Italic = -1
$cap = Txt $sl 64 330 832 22 'Dependencias en un solo sentido: la evaluación {b|nunca importa} el generador; mide igual cualquier historia guardada.' 14 $BODY $F $false 2
Seq $sl @($disk, $w1, $w1l, $w2, $w2l, $cap) 0.12
$tiles = @(@('5', $CYAN, 'paquetes de Python con dependencias en un solo sentido'), @('907', $GREEN, 'pruebas en verde (1 nov 2026)'), @('✓', $AMBER, 'ningún actor ve el plan: prueba sobre una ejecución completa'), @('2', $VIOLET, 'interfaces: bot de Telegram y lectura a ciegas'))
$ts = @(); $i = 0
foreach ($t in $tiles) {
  $x = 64 + $i * 212; $p = @()
  $p += Box $sl $x 372 196 108 $SURF $LINE 0.08 1
  $fnt = $FS; if ($t[0] -eq '✓') { $fnt = $FY }
  $p += Txt $sl ($x + 16) 380 164 44 $t[0] 30 $t[1] $fnt
  $p += Txt $sl ($x + 16) 428 164 46 $t[2] 11.5 $BODY
  $ts += Grp $sl $p; $i++
}
Seq $sl $ts 0.12
Notes $sl '10:10–10:45 · 35 s' @'
La implementación son cinco paquetes de Python con dependencias en un solo sentido.
[clic] La evaluación nunca importa el generador: lee del disco lo que este escribe, así que mide igual cualquier historia guardada, incluso de otro generador.
[clic] La suite pasó 907 pruebas; entre ellas, que ningún actor ve el plan y que un mecanismo apagado deja el generador intacto.
'@ 'Implementation.tex §4.1 (paquetes; Graphics/paquetes.tex) y §4.6 (pruebas: 907 pasan y 2 se omiten, 2026-11-01). Conclusions.tex.' 'Un sistema reproducible'

# =====================================================================
# 15 · Experimentos: qué se ejecutó
# =====================================================================
$sl = NewSlide 'Experimentos: qué se ejecutó' 'EXPERIMENTOS' '15 / 19'
$null = Txt $sl 64 76 832 16 'API de Gemini con cuota diaria · gemini-3.5-flash-lite (principal y extractor) · gemini-3.1-flash-lite (turnos de los actores)' 11 $MUTED
function Panel($sl, $x, $col, $lab, $big, $sub) {
  $p = @()
  $p += Box $sl $x 100 264 386 $SURF $LINE 0.04 1
  $p += Label $sl ($x + 16) 112 236 $lab $col 9.5
  $p += Txt $sl ($x + 16) 130 232 44 $big 34 $TXT $FS
  $p += Txt $sl ($x + 16) 176 232 18 $sub 12 $MUTED
  Grp $sl $p
}
# Panel 1: corpus
$P1 = Panel $sl 64 $CYAN 'CORPUS · 28 OCT 2026' '331' 'ejecuciones inventariadas'
$cr = @(@('Elegibles', 116, $CYAN), @('Generador anterior a Stagecraft 7', 135, $SLATE), @('Sin terminar', 72, $SLATE), @('Formato fuera del estudio', 8, $SLATE))
$c1s = @(); $y = 204
foreach ($c in $cr) {
  $w = [Math]::Max(4, $c[1] * 232 / 135)
  $l = Txt $sl 80 $y 232 16 "$($c[0]) · {b|$($c[1])}" 11.5 $BODY
  $b = Box $sl 80 ($y + 18) $w 12 $c[2] $null 0.3
  $c1s += ,@($l, $b); $y += 40
}
$c1n = Txt $sl 80 372 232 104 "1 nov: 346 → {b|130 elegibles}`r70 simuladas · 48 narrativas · 12 líneas base`rNinguna se borró ni editó a mano." 12 $BODY
# Panel 2: configuración de referencia
$P2 = Panel $sl 348 $AMBER 'CONFIGURACIÓN DE REFERENCIA · v7.22' '236' 'llamadas de la ejecución simulada'
$base = 352; $u = 140 / 236
$vb = @()
$vb += Box $sl 378 ($base - 22 * $u) 52 (22 * $u) $AMBER $null 0 0 $null 1
$vb += Box $sl 452 ($base - 18 * $u) 52 (18 * $u) $AMBER $null 0 0 $null 1
$vb += Box $sl 526 ($base - 133 * $u) 52 (133 * $u) $AMBER $null 0 0 $null 1
$vb += Box $sl 526 ($base - 236 * $u) 52 (103 * $u) '#B45309' $null 0 0 $null 1
$vl = @()
$vl += Txt $sl 368 ($base - 22 * $u - 22) 72 18 '22' 14 $TXT $FS $false 2
$vl += Txt $sl 442 ($base - 18 * $u - 22) 72 18 '18' 14 $TXT $FS $false 2
$vl += Txt $sl 516 ($base - 236 * $u - 22) 72 18 '236' 14 $TXT $FS $false 2
$vl += Txt $sl 362 ($base + 4) 84 16 'Narrativa' 11 $MUTED $F $false 2
$vl += Txt $sl 436 ($base + 4) 84 16 'Guion' 11 $MUTED $F $false 2
$vl += Txt $sl 510 ($base + 4) 84 16 'Simulada' 11 $MUTED $F $false 2
$vl += Txt $sl 372 226 140 36 "{c:#B45309|■} 103 modelo de la función`r{c:$AMBER|■} 133 modelo principal" 11 $MUTED
$null = Arrow $sl 364 $base 600 $base $LINE 1 $false $false
$c2n = Txt $sl 364 380 232 100 "{c:$GREEN|✓} Todas las comprobaciones fijadas`r{c:$AMBER|△} 3 de 6 beats forzados (una ejecución)`r≈570.000 tokens · obra 03, el faro" 12.5 $BODY
$c2n.TextFrame.TextRange.ParagraphFormat.SpaceAfter = 4
# Panel 3: análisis horizontal
$P3 = Panel $sl 632 $VIOLET 'ANÁLISIS HORIZONTAL' '24' 'ejecuciones completadas'
function Stack($sl, $x, $y, $w, $h, $parts, $total) {
  $out = @(); $cx0 = $x
  foreach ($pp in $parts) {
    $ww = $pp[0] * $w / $total
    if ($pp[1]) { $b = Box $sl $cx0 $y $ww $h $pp[1] $BG 0 1 $null 1 } else { $b = Box $sl $cx0 $y $ww $h '#1E293B' $CORAL 0 1 $null 1 }
    $out += $b; $cx0 += $ww
  }
  $out
}
$s3l1 = Txt $sl 648 202 232 16 'Composición' 11 $MUTED $FS
$s3a = Stack $sl 648 220 232 18 @(@(5, $AMBER), @(9, $SLATE), @(2, $CYAN), @(8, $CORAL)) 24
$s3g1 = Txt $sl 648 244 232 46 "{c:$AMBER|■} 5 bases simuladas   {c:$SLATE|■} 9 líneas base`r{c:$CYAN|■} 2 narrativas del plan   {c:$CORAL|■} 8 renarraciones" 11.5 $BODY
$s3l2 = Txt $sl 648 300 232 16 'Extracción núcleo localizada' 11 $MUTED $FS
$s3b = Stack $sl 648 318 232 18 @(@(8, $GREEN), @(4, $AMBER), @(6, $SLATE), @(6, $null)) 24
$s3g2 = Txt $sl 648 342 232 46 "{c:$GREEN|■} 8 completas   {c:$AMBER|■} 4 incompletas`r{c:$SLATE|■} 6 otro protocolo   {c:$CORAL|□} 6 sin archivo" 11.5 $BODY
$c3n = Txt $sl 648 404 232 72 'Se separa la {b|generación terminada} de la {b|extracción compatible}: solo esta reproduce las medidas.' 12.5 $BODY
Anim $sl $P1 1
$i = 0; foreach ($c in $c1s) { Anim $sl $c[0] 2 (0.2 + $i * 0.2); Anim $sl $c[1] 2 (0.2 + $i * 0.2) $WIPE 0.5 $LEFT; $i++ }
Anim $sl $c1n 2 1.1
Anim $sl $P2 1
$i = 0; foreach ($b in $vb) { Anim $sl $b 2 (0.2 + $i * 0.2) $WIPE 0.5; $i++ }
After $sl ($vl + @($c2n)) 1.0 0.08
Anim $sl $P3 1
After $sl @($s3l1) 0.2 0
After $sl $s3a 0.35 0.12 $WIPE $LEFT
After $sl @($s3g1, $s3l2) 0.9 0.12
After $sl $s3b 1.15 0.12 $WIPE $LEFT
After $sl @($s3g2, $c3n) 1.7 0.15
Notes $sl '10:45–11:40 · 55 s' @'
Todas las historias se generaron con Gemini, bajo cuota diaria.
[clic] El inventario del 28 de octubre contó 331 ejecuciones; 116 eran elegibles. Las demás eran de un generador anterior, no terminaron o estaban fuera del formato en prosa. Ninguna se borró.
[clic] La configuración de referencia, la versión 7.22, se validó con el misterio del faro: la narrativa usó 22 llamadas y la simulada, 236. Cumplió todas las comprobaciones fijadas; su límite: forzó 3 de 6 beats, en una sola ejecución.
[clic] El análisis horizontal reúne 24 ejecuciones. De ellas, 8 tienen la extracción núcleo completa y compatible; el resto está incompleta, es de otro protocolo o no tiene archivo localizado.
'@ 'Experiments.tex §5.1 (corpus: 331 → 116 el 28 oct; 346 → 130 el 1 nov), §5.2.3 (configuración de referencia 7.22) y §5.4 (Tabla tab:horizontal-conjunto; Figura fig:horizontal: 8/4/6/6).' 'Experimentos: qué se ejecutó'

# =====================================================================
# 16 · Estudio humano, H3 y juez
# =====================================================================
$sl = NewSlide 'Lectores, mecanismos y juez' 'EXPERIMENTOS' '16 / 19'
$null = Box $sl 48 92 300 396 $SURF $LINE 0.04 1
$null = Label $sl 64 102 268 'ESTUDIO HUMANO' $AMBER 10
$null = Txt $sl 64 122 268 44 '8 × 5 × 3 = 120' 32 $TXT $FS $false 2 3
$null = Txt $sl 64 166 268 16 'lectores · pares · preguntas · respuestas' 10.5 $MUTED $F $false 2
$null = Txt $sl 64 190 268 60 'Graduados de Ciencia de la Computación, {b|autor incluido} · lectura alta 3, media 3, baja 2 · vía Telegram' 12 $BODY
$gL = Label $sl 64 262 268 'GRAFO DE COMPARACIONES' $MUTED 9.5
$gp = @($gL)
foreach ($k in 0..4) {
  $x = 84 + $k * 52
  $gp += Arrow $sl ($x + 10) 302 ($x + 10) 344 $AMBER 2 $false $false
  $gp += Box $sl $x 284 20 20 $SURF2 $AMBER 0 1.75 $null 9
  $gp += Box $sl $x 342 20 20 $SURF2 $AMBER 0 1.75 $null 9
}
$gcap = Txt $sl 64 380 268 98 "5 pares disjuntos = {b|5 componentes}: preferencias dentro de cada par, pero {cb:$CORAL|no un orden global} con Bradley-Terry." 12.5 $BODY
$gp += $gcap
Seq $sl $gp 0.06
$h3 = @()
$h3 += Box $sl 364 92 548 316 $SURF $LINE 0.04 1
$h3 += Label $sl 380 102 516 'H3 · SESIONES A CIEGAS · UN LECTOR (EL AUTOR) · 27 OCT 2026' $CORAL 9.5
$h3 += Txt $sl 380 126 516 18 '{b|Narración} de la misma función · 5 pares' 14 $BODY
$h3 += Txt $sl 380 184 516 18 'B redujo párrafos tipo acta y verbos de habla repetidos.' 11.5 $MUTED
$h3 += Txt $sl 380 222 516 18 '{b|Escritura} desde el plan · 4 pares' 14 $BODY
$h3 += Txt $sl 380 280 516 18 'Párrafos marcados por el código: 0,25–0,68 (A) → 0,00–0,10 (B).' 11.5 $MUTED
$h3 += Txt $sl 380 314 516 18 'A = sin los mecanismos opcionales · B = con ellos' 12 $BODY
$h3G = Grp $sl $h3
$sb1 = @((TBox $sl 380 150 160 28 'A · 2' 12.5 $TXT $SLATE $BG $true $FS 0), (TBox $sl 540 150 160 28 'B · 2' 12.5 $BG $CYAN $BG $true $FS 0), (TBox $sl 700 150 80 28 '— · 1' 12.5 $TXT '#334155' $BG $true $FS 0))
$sb2 = @((TBox $sl 380 246 240 28 'A · 3' 12.5 $TXT $SLATE $BG $true $FS 0), (TBox $sl 620 246 80 28 'B · 1' 12.5 $BG $CYAN $BG $true $FS 0))
$verd = Txt $sl 380 342 516 50 "B corrigió los defectos medidos {cb:$CORAL|y no ganó}." 19 $TXT $FS $false 1 3
Anim $sl $h3G 1
$i = 0; foreach ($b in ($sb1 + $sb2)) { Anim $sl $b 2 (0.3 + $i * 0.25) $WIPE 0.4 $LEFT; $i++ }
Anim $sl $verd 2 1.8
$jz2 = TBox $sl 364 420 548 68 "{cb:$CORAL|Juez:} rango de acierto comunicado {b|0,50–0,65}. Sin desglose por criterio ni partición, {b|no se presenta como validado fuera de muestra}." 13 $BODY '#2B1622' $CORAL $false $F 0.1 1
$jz2.TextFrame.MarginLeft = 16; $jz2.TextFrame.MarginRight = 16
Anim $sl $jz2 1
Notes $sl '11:40–12:35 · 55 s' @'
En el estudio participaron ocho lectores, graduados de Ciencia de la Computación, incluido yo. Cada uno comparó cinco pares con tres preguntas: 120 respuestas.
[clic] Esos cinco pares son disjuntos: forman cinco componentes, así que permiten preferencias dentro de cada par, pero no un orden global con Bradley-Terry.
[clic] Para H3 se conservan dos sesiones a ciegas. El brazo B corrigió los defectos medidos de la prosa y no ganó: empató en narración y perdió tres de cuatro pares en escritura. Las leí yo, así que es una observación, no una prueba.
[clic] Para el juez se comunicó un acierto de 0,50 a 0,65; sin su desglose y su partición no lo presento como validado fuera de muestra.
'@ 'Experiments.tex §5.5 (estudio: 8 lectores, 10 textos, 5 pares, 120 respuestas; pares disjuntos), §5.2.2 (Tabla tab:lecturas, 2026-10-27, lector: el autor) y §5.6 (juez, Tabla tab:juez-actual). No hay porcentajes de preferencia: el registro individual no se ha localizado.' 'Lectores, mecanismos y juez'

# =====================================================================
# 17 · Respuesta a las hipótesis
# =====================================================================
$sl = NewSlide 'Respuesta a las hipótesis' 'RESULTADOS' '17 / 19'
$ans = @(
  @('H1', $CYAN, 'Simulación frente a escritura directa', 'Se conserva el contraste mecánico (2 narrativas desde el plan; obra 03). La preferencia exige vincular los 10 textos del estudio y ampliar la muestra.', 'ABIERTA', $AMBER),
  @('H2', $AMBER, 'Memoria propia frente a compartida', 'Se comunicó un resultado favorable. La auditoría de 62 contextos muestra aislamiento, pero faltan los pares y los recuentos de menciones para medir el contraste.', 'SIN VERIFICAR', $AMBER),
  @('H3', $CORAL, 'Más mecanismos no implican mejor historia', 'Mejoras mecánicas sin victoria: empate en narración y 3 de 4 pares para el brazo sin mecanismos en escritura. Evidencia descriptiva de un lector.', 'COMPATIBLE', $GREEN)
)
$ag = @(); $i = 0
foreach ($a in $ans) {
  $y = 94 + $i * 124; $p = @()
  $p += Box $sl 64 $y 832 112 $SURF $LINE 0.06 1
  $bb = TBox $sl 84 ($y + 28) 56 56 $a[0] 17 $BG $a[1] $null $true $FS 0; $bb.AutoShapeType = 9; $p += $bb
  $p += Txt $sl 160 ($y + 14) 530 26 $a[2] 18.5 $TXT $FS
  $p += Txt $sl 160 ($y + 44) 536 62 $a[3] 13 $BODY
  $p += TBox $sl 716 ($y + 39) 160 34 $a[4] 12 $a[5] $null $a[5] $true $FS 0.5
  $ag += Grp $sl $p; $i++
}
$an = Txt $sl 64 468 832 18 'Las hipótesis no fijan umbrales de antemano; un empate o una diferencia no significativa no demuestran equivalencia.' 11 $MUTED
Anim $sl $ag[0] 1; Anim $sl $ag[1] 1; Anim $sl $ag[2] 1; Anim $sl $an 2 0.4
Notes $sl '12:35–13:15 · 40 s' @'
Respondo las hipótesis con lo que los datos permiten.
[clic] H1 sigue abierta: se conserva el contraste mecánico, pero falta vincular los diez textos del estudio para medir la preferencia.
[clic] H2: se comunicó un resultado favorable a la memoria propia y la auditoría muestra aislamiento, pero faltan los pares y los recuentos para medirlo.
[clic] H3: la evidencia es compatible: reducir defectos medidos no aseguró la preferencia.
'@ 'Experiments.tex §5.8 «Respuesta a las hipótesis».' 'Respuesta a las hipótesis'

# =====================================================================
# 18 · Conclusiones
# =====================================================================
$sl = NewSlide 'Conclusiones' 'CONCLUSIONES' '18 / 19'
$null = Txt $sl 64 78 832 18 'Se abordaron los cinco objetivos específicos, uno por capítulo.' 13 $MUTED
$colsC = @(
  @('Aportaciones', $GREEN, @('{b|Generador híbrido}: plan validado, función con memoria propia y narrador que cura, con comprobaciones en cada interfaz.', '{b|Metodología}: recuentos con cita verificada, pares humanos a ciegas y un juez aprendido de ellos.', '{b|Sistema reproducible}: 5 paquetes, 907 pruebas y artefactos versionados en disco.')),
  @('Limitaciones', $AMBER, @('{b|8 lectores} de formación común, con el autor entre ellos.', '{b|Registros por completar}: respuestas individuales y desglose del juez.', 'La {b|cuota diaria} de la API limitó ejecuciones y extracciones.')),
  @('Recomendaciones', $CYAN, @('{b|Ampliar y conectar} los pares para estimar un ranking humano global.', '{b|Reproducir la validación del juez} frente a la longitud sola.', 'Usar el juez como {b|función objetivo} y buscar configuraciones con un {b|algoritmo genético}.'))
)
$cg = @(); $i = 0
foreach ($c in $colsC) {
  $x = 64 + $i * 284; $p = @()
  $p += Box $sl $x 104 264 380 $SURF $c[1] 0.04 1.25
  $p += Txt $sl ($x + 18) 118 228 28 $c[0] 20 $c[1] $FS
  $yy = 160
  foreach ($it in $c[2]) { $p += Box $sl ($x + 18) ($yy + 6) 6 6 $c[1] $null 0 0 $null 9; $p += Txt $sl ($x + 32) $yy 214 96 $it 13.5 $BODY; $yy += 104 }
  $cg += Grp $sl $p; $i++
}
Anim $sl $cg[0] 1; Anim $sl $cg[1] 1; Anim $sl $cg[2] 1
Notes $sl '13:15–14:05 · 50 s' @'
En conclusión, se abordaron los cinco objetivos específicos.
[clic] Las aportaciones son un generador híbrido con comprobaciones explícitas en sus interfaces y una metodología que articula recuentos citados, preferencias humanas por pares y un juez aprendido, en un sistema reproducible.
[clic] Las limitaciones son de escala y de documentación: ocho lectores de formación común, el autor entre ellos, y registros por completar.
[clic] Y recomiendo ampliar y conectar las comparaciones, reproducir la validación del juez y, cuando se demuestre que generaliza, usarlo como función objetivo con un algoritmo genético.
'@ 'Conclusions.tex (aportaciones, limitaciones) y Recomendations.tex.' 'Conclusiones'

# =====================================================================
# 19 · Cierre
# =====================================================================
$sl = NewSlide '' '' '19 / 19' $true
$null = Arrow $sl 64 414 440 414 $LINE 1.5 $false $false
$null = Box $sl 300 252 96 162 '#FDE68A' $LIGHT 0 2.5 $null 1
$null = Box $sl 260 258 40 154 '#334155' $LIGHT 0 1.5 $null 2
$null = Person $sl 128 250 1.5 $CYAN 'vera'
$null = KeyIcon $sl 222 396 0.9
$null = Txt $sl 500 160 412 80 'Gracias' 60 $TXT $FL
$null = Txt $sl 500 244 412 40 '¿Preguntas?' 28 $CYAN $FS
$null = Txt $sl 500 304 412 90 "El plan decide {cb:$CYAN|qué pasa}; los personajes, {cb:$AMBER|cómo pasa}; los lectores, {cb:$CORAL|si vale la pena}." 18 $BODY
$null = Txt $sl 500 416 412 40 "Josue Rolando Naranjo Sieiro`rTutor: Dr. Alejandro Piad Morffis" 12 $MUTED
Notes $sl '14:05–14:20 · 15 s' @'
Vera ya puede abrir la puerta. El plan decide qué pasa, los personajes cómo pasa, y los lectores, si vale la pena. Muchas gracias; quedo atento a sus preguntas.
'@ 'Cierre. Detener aquí el avance: las diapositivas siguientes son de respaldo para preguntas.' 'Gracias'

# =====================================================================
# Respaldo
# =====================================================================
function Table($sl, $rows, $x, $y, $widths, $rowH, $size = 12, $centerFrom = 0) {
  $nR = $rows.Count; $nC = $widths.Count
  $tot = 0; foreach ($w in $widths) { $tot += $w }
  $sh = $sl.Shapes.AddTable($nR, $nC, $x, $y, $tot, $nR * $rowH)
  $tb = $sh.Table
  $tb.ApplyStyle('{2D5ABB26-0587-4C30-8999-92F81FD0307C}')
  for ($c = 1; $c -le $nC; $c++) { $tb.Columns.Item($c).Width = $widths[$c - 1] }
  for ($r = 1; $r -le $nR; $r++) {
    $tb.Rows.Item($r).Height = $rowH
    for ($c = 1; $c -le $nC; $c++) {
      $cell = $tb.Cell($r, $c)
      $cell.Shape.Fill.Visible = -1; $cell.Shape.Fill.Solid()
      if ($r -eq 1) { $cell.Shape.Fill.ForeColor.RGB = (C $SURF2) } elseif ($r % 2 -eq 0) { $cell.Shape.Fill.ForeColor.RGB = (C $SURF) } else { $cell.Shape.Fill.ForeColor.RGB = (C $BG) }
      $tf = $cell.Shape.TextFrame; $tf.MarginLeft = 8; $tf.MarginRight = 8; $tf.MarginTop = 2; $tf.MarginBottom = 2; $tf.VerticalAnchor = 3
      $tr = $tf.TextRange; $tr.Text = [string]$rows[$r - 1][$c - 1]
      if ($r -eq 1) { Fmt $tr ($size - 0.5) $CYAN $FS $true } else { Fmt $tr $size $BODY $F $false }
      if ($centerFrom -gt 0 -and $c -ge $centerFrom) { $tr.ParagraphFormat.Alignment = 2 }
      $bd = $cell.Borders.Item(3); $bd.Visible = -1; $bd.ForeColor.RGB = (C $LINE); $bd.Weight = 0.75
    }
  }
  $sh
}

# R1 · Memoria
$sl = NewSlide 'Respaldo · Recuperación de la memoria' 'RESPALDO' 'R1'
$null = TBox $sl 64 96 832 64 's(m) = 1,0·rel(m) + 0,6·1 / (1 + 0,25 (k − k_{m})) + 0,5·imp(m) + 0,3·comp(m)' 21 $TXT $SURF2 $null $false $FM 0.1
$defs = @(
  'rel(m) ∈ [0,1]: solapamiento léxico entre el registro y la escena; pesa más una palabra rara en el pasado del personaje.',
  'k − k_{m}: escenas transcurridas desde que se formó el registro (recencia).',
  'imp(m) ∈ [0,1]: importancia fijada por reglas para los turnos y propuesta por el modelo para las reflexiones.',
  'comp(m): fracción de los personajes presentes que intervinieron en el registro.'
)
$y = 178; foreach ($d in $defs) { $null = Txt $sl 84 $y 792 40 "{c:$AMBER|●}  $d" 15 $BODY $F $false 1 3; $y += 46 }
$null = TBox $sl 64 376 832 104 "Al actor llegan los {b|6 registros} mejor puntuados y sus {b|2 reflexiones} más recientes. Sin embeddings ni llamadas al modelo: la misma ejecución puntúa igual en cualquier máquina. Tras cada escena, el estado del actor {b|se sustituye}, no se acumula." 14.5 $BODY $SURF $LINE $false $F 0.08 1
Notes $sl 'Respaldo' 'Usar si preguntan cómo se recupera la memoria o por qué no hay embeddings.' 'Generator.tex §2.4.2, ecuación de s(m); Park et al. (2023).' 'Respaldo · Recuperación de la memoria'

# R2 · Lista núcleo
$sl = NewSlide 'Respaldo · Los 24 rasgos núcleo' 'RESPALDO' 'R2'
$rows = @(
  @('Criterio', 'Rasgos'),
  @('Personajes (7)', 'proporción de diálogo · proactividad del protagonista · decisiones con coste · cuota del personaje más presente · reparto de la participación entre escenas · mentiras · reparto del diálogo entre hablantes'),
  @('Trama (13)', 'promesas de apertura · señales de progreso · preparación del pago final · ciclos «sí, pero» · ciclos «no, y además» · soluciones preparadas · escenas con cambio · escenas con conflicto · secretos revelados · complicaciones · sucesos azarosos o externos · usos de objetos · contradicciones'),
  @('Creatividad (3)', 'repetición de trigramas · límites del mundo · giros'),
  @('Sin criterio (1)', 'palabras, como covariable de la longitud')
)
$t = Table $sl $rows 64 96 @(160, 672) 40 13
$t.Table.Rows.Item(2).Height = 76; $t.Table.Rows.Item(3).Height = 96
$null = Txt $sl 64 410 832 70 "{b|Por código (6):} palabras, proporción de diálogo y repetición de trigramas (del texto); cuota del personaje más presente y reparto de la participación (de la partición en escenas); reparto del diálogo (de las réplicas). Los repartos son entropía normalizada: 1 si todos participan por igual. Lista provisional de 28 (28 oct) → 24 tras validar el extractor (30 oct)." 12 $MUTED
Notes $sl 'Respaldo' 'Usar si preguntan qué rasgos entran al juez y por qué esos.' 'Evaluation.tex §3.2.2, Tabla tab:nucleo; Anexo de la lista núcleo.' 'Respaldo · Los 24 rasgos núcleo'

# R3 · Validación del extractor
$sl = NewSlide 'Respaldo · Validación del extractor' 'RESPALDO' 'R3'
$th = @(@('Precisión', '≥ 80 %', 'de las citas, juzgadas una a una, muestran lo que dicen'), @('Cobertura', '≥ 70 %', 'de lo que una persona encuentra está entre lo contado'), @('Estabilidad', '≤ 0,25', 'diferencia relativa media al repetir en 6 historias'), @('Techo del registro', '≤ 10 % o 1', 'el texto no supera al registro de la función'))
$i = 0
foreach ($t in $th) {
  $x = 64 + $i * 212
  $null = Box $sl $x 96 196 124 $SURF $LINE 0.08 1
  $null = Label $sl ($x + 14) 108 170 $t[0].ToUpper() $CYAN 9.5
  $null = Txt $sl ($x + 14) 126 170 36 $t[1] 26 $TXT $FS
  $null = Txt $sl ($x + 14) 166 170 48 $t[2] 11.5 $BODY
  $i++
}
$null = Txt $sl 64 236 832 20 'Umbrales fijados antes de extraer; con menos de 5 citas juzgadas: «sin evidencia suficiente».' 12.5 $MUTED
$r3 = TBox $sl 64 266 832 190 ("{cb:$AMBER|Lo registrado (2026-10-29)}`r" + '12 historias (5 simuladas, 4 narrativas, 3 líneas base; versiones 7.8–7.22; 21.471 palabras); extracción repetida en 6.' + "`r" + 'Precisión 1,00 sobre las citas resueltas en los 17 rasgos con citas juzgadas; «mentiras» no tuvo ninguna.' + "`r" + 'Con menos de 5 citas: preparación del pago final (1), contradicciones (1) y secretos revelados (3).' + "`r" + 'Los campos de omisiones están vacíos: {b|la cobertura no se puede calcular}. Los registros son del catálogo anterior a la lista vigente.') 13.5 $BODY $SURF $LINE $false $F 0.05 1
$r3.TextFrame.TextRange.ParagraphFormat.SpaceAfter = 6
Notes $sl 'Respaldo' 'Usar si preguntan si el extractor es fiable. Clave: precisión 1,00 describe citas resueltas, no garantiza cobertura.' 'Evaluation.tex §3.2.3 (umbrales); Experiments.tex §5.3 y Tabla tab:extractor (tablas/extractor_revision.tex).' 'Respaldo · Validación del extractor'

# R4 · Coste
$sl = NewSlide 'Respaldo · Coste por unidad de la matriz' 'RESPALDO' 'R4'
$rows = @(
  @('Unidad', 'Ejecuciones', 'Modelo principal', 'Modelo de la función', 'Tokens (miles)'),
  @('Base simulada', '5', '49–133', '49–115', '299–570'),
  @('Narrativa desde el plan de la base', '2', '11–14', '0', '49–74'),
  @('Renarración con otro tono o visión', '8', '13–16', '0', '49–75'),
  @('Base fallida (obra 04, repetición 2)', '1', '0', '198', '320')
)
$null = Table $sl $rows 64 100 @(296, 120, 136, 160, 120) 46 13.5 2
$null = Txt $sl 64 350 832 60 'Llamadas = intentos por modelo, incluidos los fallidos (2026-10-28 y 2026-10-30). Las 9 líneas base usaron una llamada cada una, salvo un reintento tras un fallo del proveedor. La configuración de referencia simulada hizo 236 llamadas (133 + 103) y ≈570.000 tokens.' 13 $MUTED
Notes $sl 'Respaldo' 'Usar si preguntan por el coste o por la cuota.' 'Experiments.tex §5.4, Tabla tab:coste; §5.2.3.' 'Respaldo · Coste por unidad de la matriz'

# R5 · Mecanismos opcionales
$sl = NewSlide 'Respaldo · Mecanismos y su estado' 'RESPALDO' 'R5'
$rows = @(
  @('Mecanismo', 'Etapa', 'Referencia', 'Alternativa'),
  @('Guía de esqueletos de trama', 'Plan', 'encendida', 'apagada o compositiva'),
  @('Contrato de promesas', 'Plan', 'encendido', 'apagado (control)'),
  @('Método del guion', 'Guion', 'nativo', 'adaptado de la prosa'),
  @('Memoria de los actores', 'Función', 'propia', 'compartida'),
  @('Modo de la función', 'Función', 'fijo', 'adaptativo'),
  @('Cláusulas por tipo', 'Función', 'apagadas', 'encendidas'),
  @('Inventario de objetos', 'Función', 'apagado', 'encendido'),
  @('Método de narración', 'Narración', 'resumida', 'por selección'),
  @('Visión', 'Narración', 'omnisciente', 'limitada o primera persona'),
  @('Fichas de escena y crítico con cita', 'Escritura narrativa', 'apagados', 'encendidos'),
  @('Editor por fragmentos y ejemplos de estilo', 'Escritura y narración', 'apagados', 'encendidos')
)
$null = Table $sl $rows 64 90 @(330, 180, 130, 192) 29 12
$null = Txt $sl 64 456 832 40 'Apagado, cada mecanismo deja el generador como estaba (una prueba lo comprueba en el inventario). Su estado por defecto cambia solo por una lectura humana a ciegas, no por una medida automática.' 11.5 $MUTED
Notes $sl 'Respaldo' 'Usar si preguntan qué mecanismos existen y cómo se decidió la configuración de referencia.' 'Generator.tex §2.6, Tabla tab:mecanismos.' 'Respaldo · Mecanismos y su estado'

# ---------- Guardar, exportar y verificar ----------
$pptx = "$OUT\defensa.pptx"; $pdf = "$OUT\defensa.pdf"
$pres.SaveAs($pptx)
$pres.SaveAs($pdf, 32)
$pres.SaveAs($pptx)
Get-ChildItem "$TMP\png" -Filter *.png | Remove-Item
foreach ($s in $pres.Slides) { $s.Export(("$TMP\png\s{0:D2}.png" -f $s.SlideIndex), 'PNG', 1600, 900) }

$report = foreach ($s in $pres.Slides) {
  $seq = $s.TimeLine.MainSequence; $clicks = 0
  for ($i = 1; $i -le $seq.Count; $i++) { if ($seq.Item($i).Timing.TriggerType -eq 1) { $clicks++ } }
  $m = $script:meta | Where-Object { $_.n -eq $s.SlideIndex }
  $marks = ([regex]::Matches($m.voz, '\[clic\]')).Count
  $words = ([regex]::Matches(($m.voz -replace '\[clic\]', ''), '\S+')).Count
  [pscustomobject]@{ n = $s.SlideIndex; efectos = $seq.Count; clics = $clicks; marcas = $marks; palabras = $words; morph = $s.SlideShowTransition.EntryEffect; ok = ($clicks -eq $marks) }
}
$report | Format-Table -AutoSize | Out-String -Width 200
"Palabras habladas (1-19): " + (($report | Where-Object { $_.n -le 19 } | Measure-Object palabras -Sum).Sum)
foreach ($m in $script:meta) { $m | Add-Member -NotePropertyName clics -NotePropertyValue (($report | Where-Object { $_.n -eq $m.n }).clics) }
$json = $script:meta | ConvertTo-Json -Depth 4
[IO.File]::WriteAllText("$TMP\meta.json", $json, (New-Object Text.UTF8Encoding $false))
$pres.Close()

# ---------- Hoja de contacto ----------
Add-Type -AssemblyName System.Drawing
$files = Get-ChildItem "$TMP\png" -Filter *.png | Sort-Object Name
$cols = 4; $tw = 480; $th = 270; $pad = 16; $lab = 26
$rowsN = [Math]::Ceiling($files.Count / $cols)
$bmp = New-Object Drawing.Bitmap ($cols * $tw + ($cols + 1) * $pad), ($rowsN * ($th + $lab) + ($rowsN + 1) * $pad)
$g = [Drawing.Graphics]::FromImage($bmp); $g.InterpolationMode = 'HighQualityBicubic'; $g.Clear([Drawing.Color]::FromArgb(230, 232, 236))
$font = New-Object Drawing.Font 'Segoe UI', 12, ([Drawing.FontStyle]::Bold)
for ($i = 0; $i -lt $files.Count; $i++) {
  $x = $pad + ($i % $cols) * ($tw + $pad); $y = $pad + [Math]::Floor($i / $cols) * ($th + $lab + $pad)
  $n = $i + 1; if ($n -le 19) { $t = "$n" } else { $t = "R$($n - 19) · respaldo" }
  $g.DrawString($t, $font, [Drawing.Brushes]::Black, $x, $y)
  $img = [Drawing.Image]::FromFile($files[$i].FullName); $g.DrawImage($img, $x, $y + $lab, $tw, $th); $img.Dispose()
}
$bmp.Save("$OUT\vista-general.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
'OK'
