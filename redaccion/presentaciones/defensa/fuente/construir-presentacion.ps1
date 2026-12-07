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
  if ($sub) { $p2 = $b.TextFrame.TextRange.Paragraphs(2); $p2.Font.Size = [single]$ssize; $p2.Font.Color.RGB = (C $MUTED); $p2.Font.Name = $F }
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
  # Personajes del caso Holmes: reutilizan las tres figuras (sombrero y lupa, pelo corto, pelo largo).
  switch ($kind) { 'holmes' { $kind = 'vera' } 'mayordomo' { $kind = 'leo' } 'doncella' { $kind = 'iris' } }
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

# Sobre cerrado con sello (la carta robada).
function Letter($sl, $x, $y, $w = 96, $h = 64) {
  $p = @()
  $p += Box $sl $x $y $w $h $LIGHT $null 0.06
  $p += Poly $sl @($x, $y, ($x + $w / 2), ($y + $h * 0.55), ($x + $w), $y) '#94A3B8' 1.5 $false $false
  $p += Box $sl ($x + $w / 2 - 9) ($y + $h * 0.55 - 9) 18 18 $CORAL $null 0 0 $null 9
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

# Cofre cerrado (ancho 200*s, alto 150*s).
function Chest($sl, $x, $y, $s = 1.0) {
  $p = @()
  $p += Box $sl $x ($y + 56*$s) (200*$s) (94*$s) '#7C4A1E' $AMBER 0.06 (2*$s)
  $p += Box $sl ($x - 6*$s) $y (212*$s) (60*$s) '#9A5B26' $AMBER 0.3 (2*$s)
  foreach ($dx in @(30, 158)) { $p += Box $sl ($x + $dx*$s) ($y + 2*$s) (14*$s) (146*$s) '#B45309' $null 0 0 $null 1 }
  $p += Box $sl ($x + 82*$s) ($y + 44*$s) (36*$s) (44*$s) $AMBER $null 0.2
  $p += Box $sl ($x + 95*$s) ($y + 58*$s) (10*$s) (10*$s) '#1E293B' $null 0 0 $null 9
  $p += Box $sl ($x + 98.5*$s) ($y + 66*$s) (3*$s) (12*$s) '#1E293B' $null 0 0 $null 1
  Grp $sl $p
}

# ---------- Diapositiva base ----------
$app = New-Object -ComObject PowerPoint.Application
foreach ($p in @($app.Presentations)) { if ($p.FullName -like "$OUT*") { $p.Close() } }
$pres = $app.Presentations.Add(0)
$pres.PageSetup.SlideWidth = 960; $pres.PageSetup.SlideHeight = 540
$script:meta = New-Object System.Collections.ArrayList
$script:kind = @{}

# El número («n / total» o «Rk») y la barra de progreso se rellenan al final, con el orden definitivo.
# $tag: 'ejemplo' (caso Holmes), 'real' (salida del corpus) o ''.
# $kind: 'main' (charla), 'opp' (preguntas de la oponencia, «Pk») o 'backup' (respaldo, «Rk»).
function NewSlide([string]$title, [string]$section, [string]$tag = '', [bool]$cover = $false, [string]$kind = 'main') {
  $sl = $pres.Slides.Add($pres.Slides.Count + 1, 12)
  $sl.FollowMasterBackground = 0; $sl.Background.Fill.Solid(); $sl.Background.Fill.ForeColor.RGB = (C $BG)
  if ($title) {
    $null = Box $sl 48 35 5 32 $CYAN $null 0.5 0 '!!bar' 1
    $null = Txt $sl 64 26 690 50 $title 32 $TXT $FS $false 1 3 '!!title'
  }
  if ($section) { $null = Label $sl 700 44 212 $section $MUTED 10 3 }
  if (-not $cover) {
    $null = Txt $sl 48 508 600 14 'J. R. Naranjo Sieiro · Generación narrativa bidireccional · MatCom, UH' 9.5 $DIM
    $null = Txt $sl 852 507 60 14 '0' 10 $MUTED $FS $false 3 1 'pgnum'
    $null = Box $sl 48 529 864 2 $LINE $null 0 0 $null 1
    $null = Box $sl 48 528.5 864 3 $CYAN $null 0 0 '!!progress' 1
  }
  if ($tag -eq 'ejemplo') { $null = TBox $sl 700 503 140 18 'EJEMPLO DIDÁCTICO' 8.5 $AMBER $null $AMBER $true $FS 0.5 }
  if ($tag -eq 'real') { $null = TBox $sl 700 503 140 18 'EJECUCIÓN REAL' 8.5 $GREEN $null $GREEN $true $FS 0.5 }
  $script:kind[$sl.SlideID] = $kind
  $sl.SlideShowTransition.EntryEffect = 3954  # Morph por objetos (3952 es Origami)
  $sl.SlideShowTransition.Duration = 0.8
  $sl.SlideShowTransition.AdvanceOnClick = -1
  $sl
}

# Las notas se escriben al final, cuando ya se conoce el orden: la ventana de tiempo de cada diapositiva
# principal se calcula con las palabras de su VOZ (2,1 palabras por segundo y 3 s por cada «(Pausa»).
function Notes($sl, [string]$voz, [string]$src, [string]$title) {
  $v = ($voz -replace "`r`n", "`n").Trim()
  $s = ($src -replace "`r`n", "`n").Trim()
  [void]$script:meta.Add([pscustomobject]@{ n = $sl.SlideIndex; title = $title; time = ''; voz = $v; src = $s; backup = ($script:kind[$sl.SlideID] -eq 'backup'); opp = ($script:kind[$sl.SlideID] -eq 'opp') })
}

# Regla de la presentación: título, etiquetas cortas, números y dibujos. Toda explicación va en la VOZ.
# Hilo conductor: el caso de Holmes y la carta robada (ejemplo didáctico, no es una trama de Doyle).

# =====================================================================
# Turing · la frase de la dedicatoria
# =====================================================================
$sl = NewSlide '' '' '' $true
$q = Txt $sl 110 150 740 170 '«Solo podemos ver un poco hacia adelante, pero lo suficiente para saber que queda mucho por hacer».' 34 $TXT $FL $false 2 3
$qb = Box $sl 450 342 60 3 $CYAN $null 0 0 $null 1
$qa = Txt $sl 110 362 740 26 'Alan Turing' 17 $BODY $FS $false 2
$qr = Txt $sl 110 390 740 20 '{i|Computing Machinery and Intelligence} · 1950' 13 $MUTED $F $false 2
Anim $sl $q 3 0.3 $FADE 1.2
After $sl @($qb, $qa, $qr) 0.6 0.25
Notes $sl @'
Buenos días. (Pausa: dejar que lean.) «Solo podemos ver un poco hacia adelante, pero lo suficiente para saber que queda mucho por hacer». Alan Turing, 1950. (Pausa.)
'@ 'FrontMatter/Dedication.tex (epígrafe de la tesis).' 'Frase de Turing'

# =====================================================================
# Holmes · la pregunta
# =====================================================================
$sl = NewSlide '' '' '' $true
$hq = Txt $sl 64 120 560 180 "¿Y si Sherlock Holmes supiera {cb:$AMBER|quién es el culpable} desde la primera página?" 36 $TXT $FS $false 1 3
$hg = Arrow $sl 660 352 900 352 $LINE 1.5 $false $false
$hh = Person $sl 700 178 1.6 $CYAN 'holmes'
$hm = Txt $sl 806 92 90 90 '?' 80 $AMBER $FL $false 2 3
Anim $sl $hq 3 0.2
After $sl @($hg, $hh, $hm) 0.6 0.3
$hB = @()
$hB += Box $sl 64 384 832 100 $SURF2 $null 0.1
$hB += Txt $sl 88 396 784 76 "{cb:$CYAN|Quién sabe qué}  ·  {cb:$AMBER|cuándo lo descubre}" 30 $TXT $FS $false 2 3
$hBG = Grp $sl $hB
Anim $sl $hBG 1
Notes $sl @'
Antes de empezar, una pregunta. ¿Y si Sherlock Holmes supiera quién es el culpable desde la primera página? (Pausa.) No habría deducción, ni un Watson asombrado, ni novela: solo un señor con lupa diciendo un nombre.
[clic] Porque una historia no es solo lo que pasa: es quién sabe qué, y cuándo lo descubre. Esa idea es el corazón de esta tesis.
'@ 'Gancho de apertura; no procede de la tesis. Introduce la asimetría de información que retoma la diapositiva «Cada uno sabe lo que vio».' '¿Y si Holmes supiera quién es el culpable?'

# =====================================================================
# Portada
# =====================================================================
$sl = NewSlide '' '' '' $true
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
Notes $sl @'
Soy Josue Naranjo y presento la tesis «Generación narrativa bidireccional: planificación Top-Down y emergencia Bottom-Up», con la tutoría del doctor Alejandro Piad. Trata de cómo generar historias en las que cada personaje sabe solo lo que debe saber, sin perder la trama.
'@ 'Thesis.tex (título, autor, tutor).' 'Portada'

# =====================================================================
# Diseño de la investigación
# =====================================================================
$sl = NewSlide 'Diseño de la investigación' 'DISEÑO'
$pb = @()
$pb += Box $sl 64 92 832 96 $SURF $CYAN 0.08 1.25
$pb += Label $sl 86 104 400 'PROBLEMA CIENTÍFICO' $CYAN
$pb += Txt $sl 86 124 788 56 'Generar historias que cumplan su trama sin anular a los personajes, y evaluarlas sin un juez LLM.' 19 $TXT $F $false 1 3
$null = Grp $sl $pb
$null = TBox $sl 64 200 410 42 "{cb:$AMBER|OBJETO}    Generación de historias con LLMs" 14 $BODY $SURF2 $null $false $F 0.2 1
$null = TBox $sl 486 200 410 42 "{cb:$AMBER|CAMPO}    Generación híbrida y su evaluación" 14 $BODY $SURF2 $null $false $F 0.2 1
$og = @()
$og += Box $sl 64 256 832 72 $SURF2 $null 0.1
$og += Label $sl 86 266 500 'OBJETIVO GENERAL' $GREEN
$og += Txt $sl 86 286 788 34 'Un generador híbrido y una metodología para evaluarlo' 20 $TXT $FS $false 1 3
$ogG = Grp $sl $og
$oeL = Label $sl 64 344 600 'OBJETIVOS ESPECÍFICOS' $VIOLET
$oes = @('Estado del arte', 'Generador híbrido', 'Evaluación', 'Implementación', 'Experimentos')
$chips = @($oeL); $i = 0
foreach ($o in $oes) {
  $x = 64 + $i * 169; $p = @()
  $p += Box $sl $x 366 156 96 $SURF $VIOLET 0.1 1
  $p += Label $sl ($x + 14) 378 130 ("CAP. " + ($i + 1)) $VIOLET 10
  $p += Txt $sl ($x + 14) 400 130 54 $o 16 $TXT $FS $false 1 3
  $chips += Grp $sl $p; $i++
}
Anim $sl $ogG 1; Seq $sl $chips 0.15
Notes $sl @'
El problema científico: cómo generar historias con LLMs que conserven los compromisos de su trama sin reducir a los personajes a ejecutores del plan, y cómo evaluarlas sin pedir a un modelo que juzgue su calidad. El objeto es la generación de historias con LLMs; el campo, la generación híbrida y su evaluación.
[clic] El objetivo general: un generador híbrido y una metodología para evaluarlo.
[clic] Se desglosa en cinco objetivos específicos, uno por capítulo.
'@ 'Introduction.tex: problema, objeto de estudio, campo de acción, objetivo general y objetivos específicos (correspondencia objetivo → capítulo en el comentario del archivo).' 'Diseño de la investigación'

# =====================================================================
# El caso de la carta robada (introduce los tres problemas)
# =====================================================================
$sl = NewSlide 'El caso de la carta robada' 'INTRODUCCIÓN' 'ejemplo'
$null = Arrow $sl 64 372 896 372 $LINE 1.5 $false $false
$ho = Person $sl 110 225 1.35 $CYAN 'holmes'
$ma = Person $sl 300 225 1.35 $AMBER 'mayordomo'
$dn = Person $sl 490 225 1.35 $VIOLET 'doncella'
$le = Letter $sl 690 306 96 64
$c1 = Txt $sl 69 384 150 44 "{cb:$CYAN|Holmes}`r{c:$MUTED|detective}" 17 $TXT $F $false 2
$c2 = Txt $sl 249 384 170 44 "{cb:$AMBER|El mayordomo}`r{c:$MUTED|la escondió}" 17 $TXT $F $false 2
$c3 = Txt $sl 439 384 170 44 "{cb:$VIOLET|La doncella}`r{c:$MUTED|lo vio}" 17 $TXT $F $false 2
$c4 = Txt $sl 663 384 150 44 "{cb:$CORAL|La carta}`r{c:$MUTED|en el reloj}" 17 $TXT $F $false 2
Seq $sl @($ho, $c1, $ma, $c2, $dn, $c3, $le, $c4) 0.15 $FADE $null -auto
function Fail($sl, $x, $col, $num, [string]$text) { TBox $sl $x 92 264 80 "{cb:$col|$num}   $text" 16 $TXT $SURF2 $col $false $F 0.12 1 }
$f1 = Fail $sl 64 $CYAN '01' 'Doyle lo dicta todo: Holmes solo recita'
$f2 = Fail $sl 348 $AMBER '02' "Holmes ya sabía al culpable`r{c:$CORAL|primera ejecución real}"
$f2.TextFrame.TextRange.Paragraphs(2).Font.Size = 11.5
$f3 = Fail $sl 632 $VIOLET '03' '¿Quién decide si el caso es bueno?'
$leak = Poly $sl @(738, 304, 738, 196, 160, 196, 160, 222) $CORAL 2 $true
Anim $sl $f1 1
Seq $sl @($f2, $leak) 0.25
Anim $sl $f3 1
Notes $sl @'
Un ejemplo. Holmes investiga el robo de una carta durante una cena. El mayordomo la escondió en el reloj y la doncella lo vio. Holmes no sabe nada: tendrá que descubrirlo. Esa diferencia es la historia.
[clic] Si un autor dicta cada paso, Holmes solo recita; si lo dejamos improvisar, quizá nunca cierre el caso.
[clic] Y a los modelos se les escapa quién sabe qué. En la primera ejecución real de este generador, el detective recibió la solución desde el principio. Eficiencia, excelente; misterio, ninguno. (Pausa.)
[clic] Y aunque saliera bien, ¿quién decide si el caso es bueno? Si se lo preguntamos a otro modelo, tiende a preferir el texto de una IA.
'@ 'Holmes, el mayordomo, la doncella y la carta: ejemplo didáctico (no es salida del corpus ni una trama de Doyle). Incidente real: Generator.tex §2.4.1 (compuertas de conocimiento): «La primera ejecución real le dio al detective la solución de partida». Jueces LLM: Introduction.tex (zheng2023, panickssery2024, tutone2026).' 'El caso de la carta robada'

# =====================================================================
# Problemas, propuestas e hipótesis (vista general)
# =====================================================================
$sl = NewSlide 'Problemas, propuestas e hipótesis' 'INTRODUCCIÓN'
$colsR = @(
  @('PROBLEMAS', $CORAL, @('Paradoja narrativa', 'Compromisos y fugas', 'Evaluación poco fiable')),
  @('PROPUESTAS', $CYAN, @('Generador híbrido', 'Plan validado y memoria propia', 'El LLM cuenta; los lectores juzgan')),
  @('HIPÓTESIS', $VIOLET, @('{b|H1} · Función frente a escritura directa', '{b|H2} · Memoria propia frente a compartida', '{b|H3} · Más mecanismos no es mejor'))
)
$rg = @(); $i = 0
foreach ($c in $colsR) {
  $x = 64 + $i * 284; $p = @()
  $p += Label $sl ($x + 4) 98 256 $c[0] $c[1] 11
  $y = 126
  foreach ($it in $c[2]) {
    $p += TBox $sl $x $y 264 104 $it 18 $TXT $SURF $c[1] $false $FS 0.1 1
    if ($i -gt 0) { $p += Arrow $sl ($x - 18) ($y + 52) ($x - 3) ($y + 52) $MUTED 1.75 }
    $y += 120
  }
  $rg += Grp $sl $p; $i++
}
Anim $sl $rg[0] 3 0.2; Anim $sl $rg[1] 1; Anim $sl $rg[2] 1
Notes $sl @'
Así queda la tesis en una imagen. Tres problemas: la paradoja narrativa, los compromisos que se pierden y la evaluación poco fiable.
[clic] Tres propuestas: un generador híbrido; un plan validado y una memoria propia para cada personaje; y una evaluación en la que el modelo cuenta y los lectores juzgan.
[clic] Y tres hipótesis que las ponen a prueba. Al final diré qué permiten responder los datos.
'@ 'Introduction.tex: problemas, novedad científica e hipótesis H1–H3.' 'Problemas, propuestas e hipótesis'

# =====================================================================
# Top-Down y Bottom-Up
# =====================================================================
$sl = NewSlide 'Top-Down y Bottom-Up' 'ANTECEDENTES'
function SideCard($sl, $x, $col, $head, $sub, $mini) {
  $p = @()
  $p += Box $sl $x 96 404 272 $SURF $col 0.06 1.5
  $p += Txt $sl ($x + 28) 114 348 40 $head 30 $col $FS
  $p += Txt $sl ($x + 28) 156 348 22 $sub 15 $MUTED
  $p += & $mini $sl ($x + 202)
  Grp $sl $p
}
$miniTD = { param($sl, $cx)
  $q = @()
  foreach ($dx in @(-90, 0, 90)) { $q += Arrow $sl $cx 240 ($cx + $dx) 298 $CYAN 2 }
  $q += Box $sl ($cx - 22) 198 44 44 $CYAN $null 0 0 $null 9
  foreach ($dx in @(-90, 0, 90)) { $q += Box $sl ($cx + $dx - 17) 300 34 34 $SURF2 $LIGHT 0 1.5 $null 9 }
  $q }
$miniBU = { param($sl, $cx)
  $q = @()
  $pts = @(@($cx, 216), @(($cx - 80), 316), @(($cx + 80), 316))
  foreach ($ed in @(@(0, 1), @(0, 2), @(1, 2))) { $a = $pts[$ed[0]]; $b = $pts[$ed[1]]; $q += Arrow $sl $a[0] $a[1] $b[0] $b[1] $AMBER 1.75 $false $false }
  foreach ($pt in $pts) { $q += Box $sl ($pt[0] - 17) ($pt[1] - 17) 34 34 $AMBER $null 0 0 $null 9 }
  $q }
$td = SideCard $sl 64 $CYAN 'Top-Down' 'la trama manda' $miniTD
$bu = SideCard $sl 492 $AMBER 'Bottom-Up' 'los personajes mandan' $miniBU
$band = @()
$band += Box $sl 64 388 832 96 $SURF2 $null 0.1
$band += Txt $sl 88 396 784 80 "Híbrido: el plan {cb:$CYAN|baja ↓}, los personajes {cb:$AMBER|suben ↑}" 28 $TXT $FS $false 2 3
$bandG = Grp $sl $band
Anim $sl $td 3 0.2; Anim $sl $bu 1; Anim $sl $bandG 1
Notes $sl @'
Para entender el primer problema hace falta una distinción. En la generación Top-Down, un autor decide los eventos: hay estructura, pero los personajes ejecutan el plan.
[clic] En la simulación Bottom-Up, la trama emerge de agentes con objetivos y memoria: hay agencia, pero nadie vela por la estructura.
[clic] Esta tesis propone un híbrido: el plan baja y los personajes suben.
'@ 'Introduction.tex (problemas, paradoja); Background.tex §1.1–1.3. Citas: louchart2003, riedl2010.' 'Top-Down y Bottom-Up'

# =====================================================================
# Tres problemas (a fondo, como en Introduction.tex)
# =====================================================================
$sl = NewSlide 'Tres problemas' 'PROBLEMA'
$probs = @(
  @('01', $CYAN, 'Paradoja narrativa', @('Plan: estructura sin agencia', 'Simulación: agencia sin estructura'), 'Louchart y Aylett 2003 · Riedl 2010'),
  @('02', $AMBER, 'Compromisos y fugas', @('Prefiguraciones sin pagar', 'Personajes que saben de más'), 'Yun 2026 · Ahn 2024 · Kim 2023'),
  @('03', $VIOLET, 'Evaluación poco fiable', @('Escalas con poco acuerdo', 'Jueces LLM sesgados'), 'Chiang 2023 · Panickssery 2024')
)
$cards = @(); $i = 0
foreach ($pr in $probs) {
  $x = 64 + $i * 284; $p = @()
  $p += Box $sl $x 98 264 386 $SURF $pr[1] 0.05 1.5
  $p += Txt $sl ($x + 24) 112 200 56 $pr[0] 44 $pr[1] $FL
  $p += Box $sl ($x + 24) 176 48 4 $pr[1] $null 0 0 $null 1
  $p += Txt $sl ($x + 24) 192 216 64 $pr[2] 24 $TXT $FS $false 1 1
  $yy = 276
  foreach ($b in $pr[3]) { $p += Txt $sl ($x + 24) $yy 216 46 "{c:$($pr[1])|●}  $b" 15 $BODY $F $false 1 1; $yy += 54 }
  $p += Txt $sl ($x + 24) 436 216 34 $pr[4] 11.5 $MUTED $F $false 1 3
  $cards += Grp $sl $p; $i++
}
Anim $sl $cards[0] 1; Anim $sl $cards[1] 1; Anim $sl $cards[2] 1
Notes $sl @'
Ahora, los problemas a fondo.
[clic] Primero, la paradoja narrativa: la planificación da estructura pero apaga a los personajes; la simulación les da agencia, pero nadie cuida la trama.
[clic] Segundo, los compromisos: aun con el contexto delante, los LLMs dejan sin pagar sus prefiguraciones y hacen que un personaje revele lo que no podía saber. Razonar quién sabe qué les cuesta mucho más que a las personas.
[clic] Tercero, la medida: con escalas de 1 a 10 ni los expertos coinciden, y los jueces LLM favorecen los textos de IA. Sin una medida fiable no se sabe si un mecanismo mejora la historia o solo la cambia.
'@ 'Introduction.tex, lista de problemas. Citas: louchart2003, riedl2010 (paradoja); yun2026, li2026, ahn2024, kim2023 (compromisos y conocimiento); amidei2019, chiang2023, zheng2023, panickssery2024, tutone2026 (evaluación).' 'Tres problemas'

# =====================================================================
# Propuestas: cada problema con su respuesta
# =====================================================================
$sl = NewSlide 'Propuestas' 'PROPUESTA'
$rowsP = @(
  @($CYAN, 'Paradoja', "Plan que {cb:$CYAN|baja}  ·  personajes que {cb:$AMBER|suben}"),
  @($AMBER, 'Compromisos', 'Plan validado por código  ·  contrato de promesas'),
  @($AMBER, 'Fugas', 'Memoria propia: cada uno sabe lo que vio'),
  @($VIOLET, 'Evaluación', 'Rasgos con cita  ·  lectores a ciegas  ·  juez aprendido')
)
$pg = @(); $i = 0
foreach ($r in $rowsP) {
  $y = 92 + $i * 78; $p = @()
  $p += TBox $sl 64 $y 220 64 $r[1] 19 $r[0] $SURF $r[0] $true $FS 0.15
  $p += Arrow $sl 292 ($y + 32) 340 ($y + 32) $MUTED 2
  $p += TBox $sl 348 $y 548 64 $r[2] 18 $TXT $SURF2 $null $false $F 0.15 1
  $pg += Grp $sl $p; $i++
}
$pr = @()
$pr += Box $sl 64 408 832 76 $SURF2 $null 0.1
$pr += Txt $sl 84 412 792 68 "El modelo {cb:$CYAN|propone}; el código {cb:$GREEN|decide}." 28 $TXT $FS $false 2 3
$prG = Grp $sl $pr
foreach ($g in $pg) { Anim $sl $g 1 }
Anim $sl $prG 1
Notes $sl @'
Las propuestas responden a esos problemas uno a uno.
[clic] A la paradoja, un generador híbrido: el plan decide qué pasa y los personajes, cómo pasa.
[clic] A los compromisos, un plan que el código valida y un contrato de promesas que se abren, progresan y se pagan.
[clic] A las fugas, una memoria propia: cada personaje solo sabe lo que presenció.
[clic] Y a la evaluación, un modelo que cuenta rasgos con cita, lectores que comparan a ciegas y un juez aprendido de ellos.
[clic] Un principio lo une todo: el modelo propone; el código decide.
'@ 'Introduction.tex (novedad científica: generador híbrido y metodología de evaluación); Generator.tex §2.1 (principio «el modelo propone y el código decide»).' 'Propuestas'

# =====================================================================
# Stagecraft: el modelo, pieza a pieza (un clic por componente)
# =====================================================================
$sl = NewSlide 'Stagecraft: el modelo' 'GENERADOR'
function Band($sl, $x, $y, $w, $h, $col, $text, $align = 1) {
  $b = Box $sl $x $y $w $h $null $col 0.06 1
  $b.Line.DashStyle = 4
  $l = Label $sl ($x + 12) ($y + 5) ($w - 24) $text $col 9.5 $align
  @($b, $l)
}
$xs = @(64, 239, 414, 589, 764)
$b1 = Band $sl 50 94 860 108 $CYAN 'TOP-DOWN · QUÉ PASA'
$r1 = @(
  (Node $sl $xs[0] 124 140 66 'Petición' '' $CYAN $null 17),
  (Node $sl $xs[1] 124 140 66 'Análisis' '' $CYAN $null 17),
  (Node $sl $xs[2] 124 140 66 'Plan' '' $CYAN '!!plan' 17),
  (Node $sl $xs[3] 124 140 66 'Promesas' '' $CYAN $null 17),
  (Node $sl $xs[4] 124 140 66 'Guion' '' $CYAN $null 17)
)
$a1 = @(); for ($k = 0; $k -lt 4; $k++) { $a1 += Arrow $sl ($xs[$k] + 142) 157 ($xs[$k + 1] - 2) 157 $MUTED 1.75 }
# Fila inferior: 7 piezas de 100 de ancho entre 64 y 904.
$xb = @(); for ($k = 0; $k -lt 7; $k++) { $xb += 64 + $k * 123.33 }
$b2 = Band $sl 56 260 363 108 $AMBER 'BOTTOM-UP · CÓMO PASA' 3
$b3 = Band $sl 426 260 486 108 $CORAL 'DISCURSO · CÓMO SE CUENTA'
$r2 = @(
  (Node $sl $xb[0] 290 100 66 'Reparto' '' $AMBER $null 15),
  (Node $sl $xb[1] 290 100 66 'Función' '' $AMBER '!!funcion' 15),
  (Node $sl $xb[2] 290 100 66 'Registro' '' $AMBER $null 15)
)
$r3 = @(
  (Node $sl $xb[3] 290 100 66 'Narrador' '' $CORAL $null 15),
  (Node $sl $xb[4] 290 100 66 'Crítico' '' $CORAL $null 15),
  (Node $sl $xb[5] 290 100 66 'Reescritor' '' $CORAL $null 15),
  (Node $sl $xb[6] 290 100 66 'Historia' '' $CORAL $null 15)
)
$a2 = @(); for ($k = 0; $k -lt 2; $k++) { $a2 += Arrow $sl ($xb[$k] + 102) 323 ($xb[$k + 1] - 2) 323 $MUTED 1.75 }
$a3 = @(); for ($k = 2; $k -lt 6; $k++) { $a3 += Arrow $sl ($xb[$k] + 102) 323 ($xb[$k + 1] - 2) 323 $MUTED 1.75 }
$gr = Poly $sl @(834, 192, 834, 230, 114, 230, 114, 288) $MUTED 1.75
$nar = Poly $sl @(659, 122, 659, 84, 932, 84, 932, 323, 906, 323) $CORAL 1.75 $true
$narL = Txt $sl 668 66 240 16 'escritura directa' 11 $CORAL $FS
$pa = @()
$pa += Box $sl 64 398 832 82 $SURF2 $null 0.1
$pa += Txt $sl 84 404 792 70 "{cb:$CYAN|Plan validado}  ·  {cb:$AMBER|cada uno sabe lo que vio}  ·  {cb:$CORAL|narrador que no inventa}" 20 $TXT $FS $false 2 3
$paG = Grp $sl $pa
# Un clic por componente; la banda aparece con su primera pieza.
Seq $sl @($b1[0], $b1[1], $r1[0]) 0.1
for ($k = 0; $k -lt 4; $k++) { Seq $sl @($a1[$k], $r1[$k + 1]) 0.15 }
Seq $sl @($gr, $b2[0], $b2[1], $r2[0]) 0.1
for ($k = 0; $k -lt 2; $k++) { Seq $sl @($a2[$k], $r2[$k + 1]) 0.15 }
Seq $sl @($b3[0], $b3[1], $a3[0], $r3[0]) 0.1
for ($k = 1; $k -lt 4; $k++) { Seq $sl @($a3[$k], $r3[$k]) 0.15 }
Seq $sl @($nar, $narL) 0.2
Anim $sl $paG 1
Notes $sl @'
Este es el modelo, Stagecraft, pieza a pieza.
[clic] Todo empieza con una petición: un texto libre o una ficha.
[clic] Un análisis extrae el mundo y los personajes.
[clic] Con eso se construye el plan, un grafo de eventos que el código valida.
[clic] Sobre el plan, un contrato de promesas.
[clic] Y un dramaturgo lo convierte en un guion de escenas. Hasta aquí, qué pasa.
[clic] Ahora, cómo pasa. Se reparte qué sabe cada personaje al empezar.
[clic] Unos actores representan cada escena, guiados por un director.
[clic] Y queda un registro de lo que se dijo, se hizo y se pensó.
[clic] Por último, cómo se cuenta. Un narrador convierte el registro en prosa.
[clic] Un crítico compara cada capítulo con el registro y cita el turno de cada hallazgo.
[clic] Con esas notas, el capítulo se reescribe, dos veces como máximo.
[clic] Y sale la historia.
[clic] Hay también una ruta directa, escribir desde el plan, para comparar las dos sobre la misma entrada.
[clic] En la literatura revisada, ningún generador reúne estas tres piezas. Esa es la aportación principal.
'@ 'Generator.tex §2.1 y Figura fig:arquitectura (Graphics/arquitectura.tex); formatos narrativo (ruta directa: redactor, crítico y escritor), guion y simulado. Crítico y reescritura del simulado: Generator.tex §2.5 (el revisor contrasta con el registro, bloquea solo hallazgos graves y descarta el que no cita su turno) y código stage/narration_stage.py (agent.review; NARRATION_ATTEMPTS = 2). El editor por fragmentos es opcional y está apagado (respaldo R9). Novedad: Introduction.tex y Background.tex §1.6 (respaldo R1).' 'Stagecraft: el modelo'

# =====================================================================
# El plan es un grafo (validación contada sin ecuaciones)
# =====================================================================
$sl = NewSlide 'El plan es un grafo' 'GENERADOR · PLAN' 'ejemplo'
$O = 112  # desplazamiento horizontal: el grafo va centrado
$null = Box $sl (48 + $O) 92 640 400 $SURF $CYAN 0.03 1.25 '!!plan'
$null = Label $sl (64 + $O) 100 300 'PLAN · GRAFO DE EVENTOS' $CYAN 10
$nodes = [ordered]@{
  e1 = @(64, 262, 'La carta desaparece'); e2 = @(200, 150, 'Holmes halla ceniza'); e3 = @(346, 150, 'Holmes interroga al mayordomo')
  e5 = @(492, 150, 'Holmes deduce el escondite'); e4 = @(316, 380, 'El mayordomo esconde la carta'); e6 = @(556, 262, 'Holmes revela al culpable')
}
$N = @{}
foreach ($k in $nodes.Keys) { $v = $nodes[$k]; $N[$k] = TBox $sl ($v[0] + $O) $v[1] 118 54 $v[2] 12.5 $TXT $SURF2 '#CBD5E1' $false $F 0.2 }
$E = @{}
$E['12'] = Arrow $sl (150 + $O) 262 (228 + $O) 206 '#CBD5E1' 1.5
$E['23'] = Arrow $sl (318 + $O) 177 (344 + $O) 177 '#CBD5E1' 1.5
$E['35'] = Arrow $sl (464 + $O) 177 (490 + $O) 177 '#CBD5E1' 1.5
$E['56'] = Arrow $sl (560 + $O) 204 (604 + $O) 260 '#CBD5E1' 1.5
$E['14'] = Arrow $sl (182 + $O) 304 (330 + $O) 378 '#CBD5E1' 1.5
$E['46'] = Arrow $sl (434 + $O) 380 (554 + $O) 304 '#CBD5E1' 1.5
Seq $sl @($N.e1, $E['12'], $N.e2, $E['23'], $N.e3, $E['35'], $N.e5, $E['56'], $N.e6, $E['14'], $N.e4, $E['46']) 0.1 $FADE $null -auto
$sig = @(); $ord = @('e1', 'e2', 'e3', 'e4', 'e5', 'e6'); $i = 1
foreach ($k in $ord) { $v = $nodes[$k]; $b = TBox $sl ($v[0] + $O - 9) ($v[1] - 9) 22 22 "$i" 10.5 $BG $CYAN $null $true $FS 0; $b.AutoShapeType = 9; $sig += $b; $i++ }
Seq $sl $sig 0.08
$rings = @()
foreach ($k in @('e1', 'e3', 'e6')) { $v = $nodes[$k]; $rings += Box $sl ($v[0] + $O - 5) ($v[1] - 5) 128 64 $null $GREEN 0.25 2.25 }
$rl = @()
$rl += Txt $sl (64 + $O) 322 118 16 'abre' 12 $GREEN $FS $false 2
$rl += Txt $sl (372 + $O) 127 118 14 'progresa' 11.5 $GREEN $FS $false 2
$rl += Txt $sl (556 + $O) 322 118 16 'paga' 12 $GREEN $FS $false 2
$rules = @()
$ri = 0
foreach ($t in @('sin ciclos', 'referencias que existen', 'preparar antes de pagar')) {
  $rules += TBox $sl (176 + $ri * 208) 444 196 34 "{c:$GREEN|✓}  $t" 13.5 $TXT '#0C2A3D' $null $false $F 0.3
  $ri++
}
Seq $sl ($rings + $rl + $rules) 0.1
$cyc = Poly $sl @((640 + $O), 262, (640 + $O), 122, (259 + $O), 122, (259 + $O), 148) $CORAL 2 $true
$cycL = Txt $sl (380 + $O) 100 290 16 "{c:$CORAL|✗} ciclo: rechazado" 12 $CORAL $FS $false 3
Seq $sl @($cyc, $cycL) 0.2
Notes $sl @'
Empiezo por qué pasa. Holmes no puede deducir el escondite sin interrogar antes al mayordomo, ni revelar al culpable sin esa deducción. Por eso el plan es un grafo de dependencias.
[clic] El código calcula un orden estable para los eventos, el único en que confía el resto del sistema.
[clic] Y acepta el plan solo si no tiene ciclos, si todo lo que nombra existe y si cada promesa se prepara antes de pagarse: «¿quién robó la carta?» se abre en el evento 1, progresa en el 3 y se paga en el 6.
[clic] Si el modelo propone un ciclo, el plan se rechaza y los errores vuelven al modelo para que lo repare.
'@ 'Generator.tex §2.2 (plan validado: acíclico, identificadores únicos, referencias existentes, al menos dos eventos por capítulo, orden topológico estable σ y preparación antes del pago) y §2.2.1 (promesas, Piad Morffis 2026 a partir de Sanderson). Los eventos del caso Holmes son didácticos.' 'El plan es un grafo'

# =====================================================================
# La función: cada uno sabe lo que vio
# =====================================================================
$sl = NewSlide 'Cada uno sabe lo que vio' 'GENERADOR · FUNCIÓN' 'ejemplo'
$op = @(
  (TBox $sl 64 86 268 42 "{cb:$CYAN|Doyle} → plan y director" 15 $BODY $SURF2 $null $false $F 0.2),
  (TBox $sl 346 86 268 42 "{cb:$AMBER|Holmes} → actores" 15 $BODY $SURF2 $null $false $F 0.2),
  (TBox $sl 628 86 268 42 "{cb:$CORAL|Watson} → narrador" 15 $BODY $SURF2 $null $false $F 0.2)
)
$null = Box $sl 48 140 864 112 $SURF $AMBER 0.06 1.25 '!!funcion'
function Turn($sl, $x, $col, $lab, $text) {
  $p = @()
  $p += Box $sl $x 154 268 86 $SURF2 $col 0.1 1.5
  $p += Label $sl ($x + 14) 162 240 $lab $col 10
  $p += Txt $sl ($x + 14) 182 240 50 $text 16 $TXT $F $false 1 3
  Grp $sl $p
}
$nbX = @(64, 346, 628)
$T1 = Turn $sl $nbX[0] $CYAN 'PÚBLICO' 'Holmes: «¿Quién entró anoche?»'
$T2 = Turn $sl $nbX[1] $AMBER 'SUSURRO' "Mayordomo a la doncella:`r«Ni una palabra.»"
$T3 = Turn $sl $nbX[2] $VIOLET 'PENSAMIENTO' 'Mayordomo: la carta está en el reloj.'
$who = @(@("de {cb:$CYAN|Holmes}", $CYAN, 'holmes'), @("del {cb:$AMBER|mayordomo}", $AMBER, 'mayordomo'), @("de la {cb:$VIOLET|doncella}", $VIOLET, 'doncella'))
for ($k = 0; $k -lt 3; $k++) {
  $x = $nbX[$k]
  $null = Box $sl $x 304 268 182 $SURF2 '#475569' 0.06 1
  $null = Person $sl ($x + 12) 310 0.36 $who[$k][1] $who[$k][2]
  $null = Txt $sl ($x + 46) 314 210 30 "Memoria $($who[$k][0])" 15 $BODY $F $false 1 3
}
function Entry($sl, $x, $row, [bool]$got, [string]$word) {
  if ($got) { $mk = "{c:$GREEN|✓}  $word"; $col = $TXT } else { $mk = "{c:$CORAL|✗}  $word"; $col = $DIM }
  Txt $sl ($x + 46) (356 + $row * 42) 210 36 $mk 17 $col $F $false 1 3
}
$k1 = @(
  (Arrow $sl 198 242 148 302 $CYAN 1.75), (Arrow $sl 198 242 430 302 $CYAN 1.75), (Arrow $sl 198 242 712 302 $CYAN 1.75),
  (Entry $sl $nbX[0] 0 $true 'público'), (Entry $sl $nbX[1] 0 $true 'público'), (Entry $sl $nbX[2] 0 $true 'público')
)
$k2 = @(
  (Arrow $sl 480 242 480 302 $AMBER 1.75), (Arrow $sl 480 242 762 302 $AMBER 1.75),
  (Entry $sl $nbX[0] 1 $false 'susurro'), (Entry $sl $nbX[1] 1 $true 'susurro'), (Entry $sl $nbX[2] 1 $true 'susurro')
)
$k3 = @(
  (Arrow $sl 762 242 530 302 $VIOLET 1.75),
  (Entry $sl $nbX[0] 2 $false 'pensamiento'), (Entry $sl $nbX[1] 2 $true 'pensamiento'), (Entry $sl $nbX[2] 2 $false 'pensamiento')
)
Seq $sl $op 0.25
Seq $sl (@($T1) + $k1) 0.1
Seq $sl (@($T2) + $k2) 0.1
Seq $sl (@($T3) + $k3) 0.1
Notes $sl @'
Ahora, cómo pasa. Y aquí vuelve Holmes.
[clic] Doyle conoce el final; Holmes solo sabe lo que ha visto; Watson cuenta lo que pasó. En el generador es igual: el director ve el plan, cada actor solo sabe lo que presenció y el narrador decide qué se cuenta.
[clic] Quién percibe cada turno lo decide el código. Un turno público llega a la memoria de todos los presentes.
[clic] Un susurro, solo a quien habla y a su destinataria: Holmes no se entera.
[clic] Y un pensamiento, solo a quien lo piensa. Lo que un personaje no presenció nunca se escribió en su memoria: si Holmes nombra el reloj, tendrá que haberlo deducido.
'@ 'Generator.tex §2.4 (reparto y compuertas de conocimiento, memoria propia, el actor no ve el plan). Doyle, Holmes y Watson son una analogía de la exposición; el mayordomo y la doncella son didácticos.' 'Cada uno sabe lo que vio'

# =====================================================================
# El director y el narrador
# =====================================================================
$sl = NewSlide 'El director y el narrador' 'GENERADOR · FUNCIÓN Y DISCURSO'
function RolePanel($sl, $x, $col, $lab, $lines) {
  $p = @()
  $p += Box $sl $x 96 424 296 $SURF $col 0.05 1.25
  $p += Label $sl ($x + 24) 114 380 $lab $col 11
  $y = 152
  foreach ($l in $lines) { $p += Txt $sl ($x + 24) $y 376 44 "{c:$col|●}  $l" 22 $TXT $FS $false 1 3; $y += 66 }
  Grp $sl $p
}
$dP = RolePanel $sl 48 $AMBER 'DIRECTOR · VE EL PLAN' @('Sugiere, no dicta', 'Provoca sucesos del mundo')
$nP = RolePanel $sl 488 $CORAL 'NARRADOR · VE EL REGISTRO' @('Corta, funde, reordena', 'No inventa: manda el registro', 'Un crítico cita cada hallazgo')
$aud = TBox $sl 48 410 864 68 "{cb:$GREEN|62 contextos auditados}  ·  ningún secreto ajeno" 22 $TXT '#0E2B25' $GREEN $false $F 0.1
Anim $sl $dP 3 0.2; Anim $sl $nP 1; Anim $sl $aud 1
Notes $sl @'
Quedan dos papeles que no actúan. El director ve el plan, pero no escribe diálogos: sugiere y, si una escena se estanca, provoca un suceso del mundo. Es su forma elegante de decir «llevamos ocho turnos discutiendo con la misma puerta».
[clic] El narrador corta, funde y reordena, pero no añade nada que no ocurrió; si plan y registro discrepan, manda el registro. Y el crítico descarta el hallazgo que no puede citar su turno.
[clic] En una auditoría de 62 contextos reales, ningún actor recibió un pensamiento o un susurro ajeno.
'@ 'Generator.tex §2.4 (director, sucesos del mundo; presupuesto de ocho turnos por defecto) y §2.5 (narrador: «cura sin inventar», «manda el registro»; revisor que descarta el hallazgo sin cita). Auditoría de 62 contextos: Experiments.tex §5.2.1 (v7.5; evidencia indirecta para H2).' 'El director y el narrador'

# =====================================================================
# Implementación: los paquetes de Python
# =====================================================================
$sl = NewSlide 'Un sistema reproducible' 'IMPLEMENTACIÓN'
function Pkg($sl, $x, $y, $name, $role) {
  $b = Box $sl $x $y 170 66 $SURF2 $CYAN 0.12 1.25
  $tf = $b.TextFrame; $tf.WordWrap = -1; $tf.VerticalAnchor = 3; $tf.MarginLeft = 6; $tf.MarginRight = 6
  Rich $b "$name`r$role" 15 $CYAN $FC $true 2
  $p2 = $b.TextFrame.TextRange.Paragraphs(2); $p2.Font.Name = $F; $p2.Font.Size = 11; $p2.Font.Bold = 0; $p2.Font.Color.RGB = (C $MUTED)
  $b
}
$pk = @(
  (Pkg $sl 64 108 'asg-telegram' 'bot y estudio a ciegas'),
  (Pkg $sl 64 194 'asg-studio' 'lectura a ciegas'),
  (Pkg $sl 284 151 'asg-stagecraft' 'el generador'),
  (Pkg $sl 504 151 'asg-evaluation' 'rasgos, pares y juez'),
  (Pkg $sl 724 151 'asg-core' 'escritura y medidas')
)
$pa = @((Arrow $sl 236 141 282 175 $MUTED 1.75), (Arrow $sl 236 227 282 193 $MUTED 1.75), (Arrow $sl 456 184 502 184 $MUTED 1.75), (Arrow $sl 676 184 722 184 $MUTED 1.75))
$disk = TBox $sl 340 266 304 44 'Artefactos en disco' 15 $TXT $null $MUTED $false $F 0.15
$disk.Line.DashStyle = 4
$w1 = Arrow $sl 369 219 369 264 $MUTED 1.5 $true
$w2 = Arrow $sl 589 264 589 219 $MUTED 1.5 $true
$w1l = Txt $sl 376 232 60 14 'escribe' 11 $MUTED; $w1l.TextFrame.TextRange.Font.Italic = -1
$w2l = Txt $sl 548 232 36 14 'lee' 11 $MUTED $F $false 3; $w2l.TextFrame.TextRange.Font.Italic = -1
Seq $sl @($pk[0], $pk[1], $pa[0], $pa[1], $pk[2], $pa[2], $pk[3], $pa[3], $pk[4], $disk, $w1, $w1l, $w2, $w2l) 0.1 $FADE $null -auto
$ts = @(); $i = 0
foreach ($t in @(@('5', $CYAN, 'paquetes de Python'), @('907', $GREEN, 'pruebas en verde'))) {
  $x = 196 + $i * 296; $p = @()
  $p += Box $sl $x 340 272 128 $SURF $LINE 0.08 1
  $p += Txt $sl $x 352 272 60 $t[0] 44 $t[1] $FS $false 2 3
  $p += Txt $sl $x 418 272 30 $t[2] 17 $BODY $F $false 2
  $ts += Grp $sl $p; $i++
}
Seq $sl $ts 0.15
Notes $sl @'
El modelo no es solo un diagrama: son cinco paquetes de Python con dependencias en un solo sentido. Stagecraft es el generador; evaluation, los rasgos, el estudio y el juez; core, lo común; y un bot de Telegram y una interfaz local sirven para leer a ciegas. La evaluación nunca importa el generador: lee del disco lo que este escribe, así que mide igual cualquier historia guardada.
[clic] La suite pasó 907 pruebas; entre ellas, que ningún actor ve el plan y que un mecanismo apagado deja el generador intacto.
'@ 'Implementation.tex §4.1 (Tabla tab:paquetes y Graphics/paquetes.tex) y §4.6 (pruebas: 907 pasan y 2 se omiten, 2026-11-01).' 'Un sistema reproducible'

# =====================================================================
# Evaluación: tres pasos y el juez
# =====================================================================
$sl = NewSlide '¿Cómo sabemos si funciona?' 'EVALUACIÓN'
$steps = @(@('MECÁNICA', $CYAN, 'El LLM cuenta', 'con cita verificada'), @('HUMANA', $AMBER, 'Los lectores eligen', 'pares a ciegas'), @('INTERMEDIA', $VIOLET, 'Un juez aprende', 'de los lectores'))
$sg = @(); $i = 0
foreach ($s in $steps) {
  $x = 64 + $i * 284; $p = @()
  $p += Box $sl $x 92 264 150 $SURF $s[1] 0.06 1.5
  $p += Label $sl ($x + 24) 106 220 $s[0] $s[1] 10.5
  $p += Txt $sl ($x + 24) 128 216 56 $s[2] 24 $TXT $FS $false 1 3
  $p += Txt $sl ($x + 24) 196 216 24 $s[3] 15 $MUTED
  $sg += Grp $sl $p; $i++
}
$sa = @((Arrow $sl 330 167 346 167 $MUTED 2), (Arrow $sl 614 167 630 167 $MUTED 2))
$jb = @()
$jb += Box $sl 64 258 832 226 $SURF $VIOLET 0.05 1.25
$jb += Label $sl 88 272 500 'EL JUEZ · BRADLEY-TERRY SOBRE LOS RASGOS' $VIOLET 10.5
$jb += Txt $sl 88 296 784 44 'P(A ≻ B) = σ( w^{⊤} (z_{A} − z_{B}) )' 24 $TXT $FM $false 2 3
$jb += Txt $sl 88 348 784 26 '24 rasgos núcleo  ·  regularización L2  ·  validación {b|fuera de muestra}' 16 $BODY $F $false 2
$jbG = Grp $sl $jb
$libs = @(); $li = 0
foreach ($l in @(@('scikit-learn', 'juez'), @('SciPy', 'Bradley-Terry'), @('SQLite', 'votos'))) {
  $libs += TBox $sl (126 + $li * 244) 390 220 38 "{cb:$CYAN|$($l[0])}  ·  $($l[1])" 14 $TXT $SURF2 $LINE $false $F 0.3
  $li++
}
$nj = Txt $sl 64 444 832 30 'Ningún modelo juzga la calidad' 20 $GREEN $FS $false 2 3
Anim $sl $sg[0] 1
Seq $sl @($sa[0], $sg[1]) 0.15
Seq $sl @($sa[1], $sg[2]) 0.15
Anim $sl $jbG 1
Seq $sl ($libs + @($nj)) 0.12
Notes $sl @'
¿Y cómo sabemos si una historia es buena? Sin pedírselo a un modelo.
[clic] Un LLM cuenta rasgos de cada historia, cada uno con su cita literal, y el código comprueba que la cita está en el texto.
[clic] La calidad la deciden lectores que comparan pares de historias a ciegas en creatividad, personajes y trama.
[clic] Y un juez aprendido de esas preferencias ordena las historias.
[clic] El juez es un modelo de Bradley-Terry: la probabilidad de preferir A a B es una logística de la diferencia entre sus 24 rasgos. Se entrena por criterio, con regularización L2, y para creerle debe acertar fuera de muestra, dejando fuera una historia o una familia, mejor que el azar y que un juez que solo ve la longitud.
[clic] Usa scikit-learn para el juez y SciPy para las fuerzas humanas, y el estudio vive en SQLite. Ningún modelo juzga la calidad.
'@ 'Evaluation.tex §3.1 (tres evaluaciones), §3.4.3 (Bradley-Terry con regularización de cresta) y §3.5 (juez: regresión logística por pares sobre z_A − z_B, L2, sin término independiente; validación dejando fuera una historia o una familia, frente al azar y a la longitud). Implementation.tex: preferences.py (SciPy L-BFGS, bootstrap de lectores), judge.py (scikit-learn, C = 1), study.py (SQLite).' '¿Cómo sabemos si funciona?'

# =====================================================================
# Experimentos: tres gráficas
# =====================================================================
$sl = NewSlide 'Experimentos' 'EXPERIMENTOS'
function Panel($sl, $x, $col, $lab, $big, $sub, $bs = 52) {
  $p = @()
  $p += Box $sl $x 96 264 388 $SURF $LINE 0.05 1
  $p += Label $sl ($x + 24) 112 220 $lab $col 10
  $p += Txt $sl ($x + 24) 136 216 70 $big $bs $TXT $FS $false 1 3
  $p += Txt $sl ($x + 24) 208 216 24 $sub 16 $BODY
  Grp $sl $p
}
# Corpus: 130 elegibles, apilados por formato.
$e1 = Panel $sl 64 $CYAN 'CORPUS · 1 NOV 2026' '130' 'elegibles de 346'
$segs = @(@(70, $CYAN, 'simuladas'), @(48, $AMBER, 'narrativas'), @(12, $SLATE, 'líneas base'))
$bx = 88; $bars1 = @(); $leg1 = @(); $ly = 300
foreach ($s in $segs) {
  $w = 216 * $s[0] / 130
  $bars1 += Box $sl $bx 256 $w 24 $s[1] $null 0 0 $null 1; $bx += $w
  $leg1 += Txt $sl 88 $ly 216 24 "{c:$($s[1])|●}  {b|$($s[0])}  $($s[2])" 15 $BODY
  $ly += 32
}
# Coste: validación de la configuración de referencia (obra 03): una ejecución de cada formato.
$e2 = Panel $sl 348 $AMBER 'CONFIGURACIÓN DE REFERENCIA' '236' 'llamadas · obra 03'
$c2 = @()
$c2 += Txt $sl 372 256 216 18 'Simulada' 14 $BODY
$c2b1 = Box $sl 372 278 180 22 $AMBER $null 0 0 $null 1
$c2 += Txt $sl 560 276 40 24 '236' 15 $AMBER $FS
$c2 += Txt $sl 372 318 216 18 'Narrativa' 14 $BODY
$c2b2 = Box $sl 372 340 (180 * 22 / 236) 22 $SLATE $null 0 0 $null 1
$c2 += Txt $sl 396 338 40 24 '22' 15 $MUTED $FS
$c2 += Txt $sl 372 392 216 20 '≈570.000 tokens' 13 $MUTED
# Juez: rango de acierto sobre la línea del azar (eje de 0,4 a 0,8).
$e3 = Panel $sl 632 $VIOLET 'JUEZ APRENDIDO' '0,50–0,65' 'acierto comunicado' 38
$ax0 = 656; $ppu = 540
$c3 = @()
$c3 += Arrow $sl $ax0 306 ($ax0 + 216) 306 $LINE 1.25 $false $false
foreach ($v in @(0.4, 0.5, 0.6, 0.7, 0.8)) {
  $tx = $ax0 + ($v - 0.4) * $ppu
  $c3 += Txt $sl ($tx - 16) 312 32 16 ($v.ToString('0.0').Replace('.', ',')) 11 $MUTED $F $false 2
}
$c3b = Box $sl ($ax0 + 0.1 * $ppu) 272 (0.15 * $ppu) 24 $VIOLET $null 0 0 $null 1
$c3 += Arrow $sl ($ax0 + 0.1 * $ppu) 256 ($ax0 + 0.1 * $ppu) 304 $CORAL 1.75 $true $false
$c3 += Txt $sl ($ax0 + 0.1 * $ppu - 30) 238 60 16 'azar' 11 $CORAL $FS $false 2
$c3 += Txt $sl $ax0 356 216 44 "{cb:$CORAL|no validado}`rfuera de muestra" 14 $BODY
Anim $sl $e1 1
$i = 0; foreach ($b in $bars1) { Anim $sl $b 2 (0.3 + $i * 0.3) $WIPE 0.4 $LEFT; $i++ }
After $sl $leg1 0.6 0.15
Anim $sl $e2 1
Anim $sl $c2b1 2 0.3 $WIPE 0.5 $LEFT
Anim $sl $c2b2 2 0.6 $WIPE 0.3 $LEFT
After $sl $c2 0.4 0.1
Anim $sl $e3 1
After $sl $c3 0.2 0.05
Anim $sl $c3b 2 0.6 $WIPE 0.4 $LEFT
Notes $sl @'
Todas las historias se generaron con Gemini, bajo cuota diaria.
[clic] El corpus del 1 de noviembre tiene 346 ejecuciones y 130 elegibles: 70 simuladas, 48 narrativas y 12 líneas base. Ninguna se borró ni se editó a mano.
[clic] Simular cuesta: la configuración de referencia hizo 236 llamadas al modelo, frente a 22 de la narrativa, ambas sobre la misma petición. Es una ejecución de cada una, no una media.
[clic] Y para el juez se comunicó un acierto de 0,50 a 0,65: en el mejor caso, poco por encima del azar, y sin validar fuera de muestra.
'@ 'Experiments.tex §5.1 (corpus: 346 → 130 el 1 nov: 70 simuladas, 48 narrativas, 12 líneas base), §5.2.3 y Tabla tab:coste (236 = 133 + 103; 22 de la narrativa; ≈570.000 tokens) y §5.6 (juez, Tabla tab:juez-actual: 0,50–0,65 comunicado, sin desglose ni partición). Modelos: gemini-3.5-flash-lite (principal y extractor), gemini-3.1-flash-lite (turnos de los actores).' 'Experimentos'

# =====================================================================
# Hipótesis: lo que los datos permiten responder, con el alcance en pantalla
# =====================================================================
$sl = NewSlide 'Hipótesis' 'RESULTADOS'
$ans = @(
  @('H1', $CYAN, 'La función narrada supera a la escritura directa', 'ABIERTA', $AMBER),
  @('H2', $AMBER, 'Memoria propia: menos fugas, más preferencia', 'SIN VERIFICAR', $AMBER),
  @('H3', $CORAL, 'Más mecanismos no implican una historia mejor', 'COMPATIBLE', $GREEN)
)
$ag = @(); $i = 0
foreach ($a in $ans) {
  $y = 94 + $i * 98; $p = @()
  $p += Box $sl 64 $y 832 86 $SURF $LINE 0.06 1
  $bb = TBox $sl 84 ($y + 17) 52 52 $a[0] 17 $BG $a[1] $null $true $FS 0; $bb.AutoShapeType = 9; $p += $bb
  $p += Txt $sl 158 $y 540 86 $a[2] 21 $TXT $FS $false 1 3
  $p += TBox $sl 716 ($y + 26) 160 34 $a[3] 12 $a[4] $null $a[4] $true $FS 0.5
  $ag += Grp $sl $p; $i++
}
$an = TBox $sl 64 398 832 76 "{cb:$CORAL|Alcance:}  8 lectores (autor incluido)  ·  5 pares disjuntos  ·  juez sin validar" 18 $TXT '#2B1622' $CORAL $false $F 0.1
Anim $sl $ag[0] 1; Anim $sl $ag[1] 1; Anim $sl $ag[2] 1; Anim $sl $an 1
Notes $sl @'
Con todo eso, las hipótesis.
[clic] H1: con un mismo plan, la historia narrada desde una función difiere de la escrita directamente y se prefiere en algún criterio. Sigue abierta: falta vincular los textos del estudio y ampliar la muestra.
[clic] H2: con memoria propia hay menos menciones a lo que un personaje no podía saber, y se prefiere. La auditoría muestra el aislamiento, pero faltan los pares y los recuentos: sin verificar.
[clic] H3: más mecanismos no implican una historia mejor. Es compatible: el brazo con mecanismos corrigió los defectos medidos y no ganó; empató en narración y perdió tres de cuatro pares en escritura. Lo leí yo, así que es una observación, no una prueba.
[clic] Y el alcance: ocho lectores, yo entre ellos; cinco pares disjuntos, sin orden global; y un juez sin validar fuera de muestra.
'@ 'Introduction.tex (hipótesis H1–H3); Experiments.tex §5.8 «Respuesta a las hipótesis», §5.2.2 (Tabla tab:lecturas: narración A 2 · B 2 · empate 1; escritura A 3 · B 1; lector: el autor, 2026-10-27), §5.5 (8 lectores, 5 pares disjuntos) y §5.6 (juez). Detalle en el respaldo «Estudio humano y H3».' 'Hipótesis'

# =====================================================================
# Conclusiones
# =====================================================================
$sl = NewSlide 'Conclusiones' 'CONCLUSIONES'
$colsC = @(
  @('Aportaciones', $GREEN, @('Motor híbrido Stagecraft', 'Evaluación sin juez LLM', 'Sistema reproducible')),
  @('Limitaciones', $AMBER, @('8 lectores, autor incluido', 'Registros por completar', 'Cuota diaria de la API')),
  @('Recomendaciones', $CYAN, @('Conectar los pares', 'Validar el juez', 'Juez como función objetivo'))
)
$cg = @(); $i = 0
foreach ($c in $colsC) {
  $x = 64 + $i * 284; $p = @()
  $p += Box $sl $x 100 264 380 $SURF $c[1] 0.04 1.25
  $p += Txt $sl ($x + 24) 120 220 34 $c[0] 24 $c[1] $FS
  $yy = 184
  foreach ($it in $c[2]) { $p += Box $sl ($x + 24) ($yy + 14) 8 8 $c[1] $null 0 0 $null 9; $p += Txt $sl ($x + 42) $yy 200 70 $it 19 $TXT $FS $false 1 1; $yy += 92 }
  $cg += Grp $sl $p; $i++
}
Anim $sl $cg[0] 1; Anim $sl $cg[1] 1; Anim $sl $cg[2] 1
Notes $sl @'
En conclusión, se cumplieron los cinco objetivos específicos.
[clic] La aportación principal es el motor híbrido Stagecraft, con una evaluación en la que el modelo cuenta y no juzga, en un sistema reproducible.
[clic] Las limitaciones son de escala y de documentación: ocho lectores, yo entre ellos; registros por completar, como las respuestas individuales; y la cuota diaria de la API.
[clic] Y, como decía Turing, queda mucho por hacer: conectar las comparaciones, validar el juez frente a la longitud y, cuando generalice, usarlo como función objetivo.
'@ 'Conclusions.tex (aportaciones, limitaciones) y Recomendations.tex.' 'Conclusiones'

# =====================================================================
# Cierre
# =====================================================================
$sl = NewSlide '' ''
$null = Arrow $sl 64 414 470 414 $LINE 1.5 $false $false
$null = Person $sl 128 250 1.5 $CYAN 'holmes'
$null = Letter $sl 290 350 96 64
$null = Txt $sl 500 180 412 80 'Gracias' 64 $TXT $FL
$null = Txt $sl 500 268 412 40 '¿Preguntas?' 30 $CYAN $FS
$null = Txt $sl 500 400 412 40 "Josue Rolando Naranjo Sieiro`rTutor: Dr. Alejandro Piad Morffis" 12 $MUTED
Notes $sl @'
Holmes ya puede abrir la carta. El plan decide qué pasa; los personajes, cómo pasa; y los lectores, si vale la pena. Elemental… o casi. Muchas gracias; quedo atento a sus preguntas.
'@ 'Cierre. Detener aquí el avance: las diapositivas siguientes son las preguntas de la oponencia (P1–P4) y el respaldo (R1–R10).' 'Gracias'

# =====================================================================
# Oponencia: una diapositiva por pregunta, para completar
# =====================================================================
$opQs = @(
  @('¿Por qué la combinación de plan, percepción y memoria es una aportación científica, y qué experimento probaría que supera a los antecedentes?',
    'La novedad que reivindica la tesis se encuentra en la combinación de estos componentes y en la forma de controlar el plan, la percepción y la memoria de los personajes. Analice por qué esta combinación constituye una aportación científica y qué evidencia experimental permitiría demostrar que su integración ofrece ventajas frente a los sistemas antecedentes.'),
  @('¿Por qué un plan que supera todas las validaciones estructurales podría dar una historia incoherente, y cómo se detectaría?',
    'El código comprueba que el grafo de eventos sea acíclico y que las promesas respeten el orden. Estas comprobaciones verifican propiedades de la estructura y del orden de los eventos, pero no establecen por sí solas que las relaciones causales o la resolución de las promesas resulten satisfactorias en el texto final. Analice por qué un plan que supera todas las validaciones estructurales podría producir una historia narrativamente incoherente y explique cómo detectaría ese tipo de fallo.'),
  @('¿Por qué aislar la memoria no basta para descartar filtraciones, y cómo distinguir una revelación indebida de una deducción legítima?',
    'Cada actor recibe los registros de lo que presenció, pero también las circunstancias de la escena, su objetivo y las notas de un director que conoce el plan, de forma que la memoria individual no es la única fuente de información que llega al contexto del actor. Analice por qué verificar el aislamiento de la memoria no basta para descartar todas las posibles filtraciones de información y explique cómo auditaría las instrucciones, distinguiendo una revelación indebida de una deducción legítima del personaje.'),
  @('¿Justifica la simulación su coste (236 frente a 22 llamadas), y qué experimento lo decidiría?',
    'En la validación de la configuración de referencia, la ejecución simulada requirió 236 llamadas, frente a 22 de la narrativa. La preferencia humana específica por la simulación frente a la escritura desde el mismo plan permanece pendiente de establecer. En esa prueba se documentó un mayor coste computacional de la simulación, mientras que su beneficio en términos de preferencia humana todavía no está demostrado. Analice por qué ese incremento de complejidad podría estar justificado y proponga un experimento que permita determinar si la mejora obtenida compensa los recursos adicionales.')
)
for ($k = 0; $k -lt $opQs.Count; $k++) {
  $sl = NewSlide ("Oponencia · " + ($k + 1)) 'OPONENCIA' '' $false 'opp'
  $null = TBox $sl 64 92 832 96 $opQs[$k][0] 18 $TXT $SURF $AMBER $false $F 0.1 1
  Notes $sl ("(Respuesta pendiente: completar.)`n`nPregunta completa: " + $opQs[$k][1]) "Oponencia.md, pregunta $($k + 1)." ("Oponencia · " + ($k + 1))
}

# =====================================================================
# Respaldo (detener el avance en «Gracias»): mismo criterio, la explicación va en la voz
# =====================================================================

# R1 · Posición en el estado del arte
$sl = NewSlide 'Respaldo · Estado del arte' 'RESPALDO' '' $false 'backup'
$cols = @(@(336, $CYAN, 'Plan validado por código'), @(528, $AMBER, 'Cada personaje solo sabe lo que vio'), @(720, $CORAL, 'Narrador que no inventa'))
foreach ($c in $cols) { $null = TBox $sl $c[0] 94 180 62 $c[2] 13.5 $TXT $SURF2 $c[1] $true $FS 0.12 }
$sym = @{ 'y' = @('✓', $GREEN); 'p' = @('◐', $AMBER); 'n' = @('✗', $CORAL); 'd' = @('—', $MUTED) }
$rows = @(
  @('DOC · Agents'' Room', 'Yang 2023 · Huot 2025', 'p', 'n', 'n'),
  @('PLOTTER', 'Gu 2026', 'y', 'n', 'n'),
  @('StoryBox', 'Chen 2026', 'n', 'd', 'p'),
  @('Yu et al.', '2025', 'p', 'p', 'p'),
  @('Esta tesis', 'Stagecraft', 'y', 'y', 'y')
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
  for ($k = 0; $k -lt 3; $k++) { $s = $sym[$row[2 + $k]]; $p += Txt $sl $cols[$k][0] $y 180 $h $s[0] 24 $s[1] $FY $false 2 3 }
  $rowG += Grp $sl $p; $r++
}
$null = Txt $sl 64 466 836 18 "{c:$GREEN|✓} cumple    {c:$AMBER|◐} en parte    {c:$CORAL|✗} no    — no consta" 11 $MUTED $FY
Seq $sl $rowG[0..3] 0.18
Anim $sl $rowG[4] 1
Notes $sl @'
(Usar si preguntan qué aporta frente a otros generadores.) Busqué tres piezas a la vez: un plan validado por código, personajes que solo saben lo que presenciaron y un narrador que cura la simulación sin inventar.
[clic] DOC y Agents' Room planifican, pero no validan el plan, y el autor escribe a todos los personajes. PLOTTER valida su grafo causal, pero escribe con un solo generador. StoryBox tiene una trama emergente y separa el narrador, sin plan; la revisión no describe su percepción. Yu et al., el vecino más cercano, combina plan, personajes y reescritura desde el plan, pero no valida el plan y usa un historial común.
[clic] En la literatura revisada, que no es exhaustiva, no encontramos un generador que reúna las tres piezas.
'@ 'Background.tex §1.6 «Posición de este trabajo» y §1.1, §1.3 (DOC, Agents'' Room, PLOTTER, StoryBox, Yu et al.). «No consta»: la revisión no describe la percepción en StoryBox.' 'Respaldo · Estado del arte'

# R2 · Rasgos con cita verificada
$sl = NewSlide 'Respaldo · Rasgos con cita' 'RESPALDO' 'ejemplo' $false 'backup'
$null = Box $sl 48 92 468 396 $SURF $CYAN 0.04 1.25 '!!extractor'
$null = Label $sl 64 102 430 'RASGO «MENTIRAS»' $CYAN 10
$null = Box $sl 64 124 436 90 '#0A1324' $LINE 0.08 1
$null = Txt $sl 80 132 406 76 "{c:$MUTED|¶ 14}   —{cb:$AMBER|No sé de qué carta me habla} —dijo el mayordomo, sin mirar el reloj." 15 $TXT 'Georgia' $false 1 3
$ok = @()
$ok += Box $sl 64 226 436 120 $SURF2 $null 0.08
$ok += Txt $sl 80 236 404 58 "rasgo:   mentiras`rpárrafo: 14`rcita:    «No sé de qué carta me habla»" 12 $BODY $FC
$ok += Txt $sl 80 298 404 40 "{cb:$GREEN|✓}  cita encontrada en el ¶ 14" 16 $TXT $FS $false 1 3
$okG = Grp $sl $ok
$ko = @()
$ko += Box $sl 64 356 436 122 $SURF2 $CORAL 0.08 1
$ko += Txt $sl 80 366 404 20 'párrafo: 9 · cita: «Nunca vi esa carta»' 12 $BODY $FC
$ko += Txt $sl 80 396 404 70 "{cb:$CORAL|✗}  no está → rasgo {b|fallido}, no cero" 16 $TXT $FS $false 1 3
$koG = Grp $sl $ko
$null = Label $sl 536 100 376 '24 RASGOS NÚCLEO' $VIOLET 10
$bars = @(@('Trama', 13, $CYAN), @('Personajes', 7, $AMBER), @('Creatividad', 3, $VIOLET), @('Longitud (covariable)', 1, $SLATE))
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
$split += TBox $sl 536 384 279 26 '18 con cita' 12 $BG $CYAN $null $true $FS 0.3
$split += TBox $sl 818 384 93 26 '6 por código' 11 $BG $GREEN $null $true $FS 0.3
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
Notes $sl @'
(Usar si preguntan cómo se extraen y verifican los rasgos.) Un rasgo es un recuento que cualquier lector podría comprobar.
[clic] Cada ocurrencia lleva una cita literal y su párrafo, y el código comprueba que aparece carácter por carácter.
[clic] Si no aparece, el extractor tiene una oportunidad de reparar; si vuelve a fallar, el rasgo queda fallido: un dato que falta, no un cero.
[clic] De un catálogo de unos 140 rasgos, 24 son núcleo, fijados antes de ver una sola preferencia: 13 de trama, 7 de personajes, 3 de creatividad y la longitud como covariable. 18 se extraen con cita y 6 se calculan por código. Solo los núcleo entran al juez: con pocas comparaciones, más variables sobreajustan.
'@ 'Evaluation.tex §3.2 (rasgos, catálogo, lista núcleo; Tabla tab:nucleo). Las citas del mayordomo son didácticas.' 'Respaldo · Rasgos con cita'

# R3 · Pares a ciegas y juez
$sl = NewSlide 'Respaldo · Lectores y juez' 'RESPALDO' '' $false 'backup'
$lp = @()
$lp += Box $sl 48 92 420 396 $SURF $AMBER 0.04 1.25
$lp += Label $sl 64 102 380 'PARES A CIEGAS' $AMBER 10
foreach ($d in @(@(84, 'Historia A'), @(276, 'Historia B'))) {
  $lp += Box $sl $d[0] 126 156 92 $SURF2 '#CBD5E1' 0.06 1
  $lp += Txt $sl $d[0] 134 156 20 $d[1] 14 $TXT $FS $false 2
  for ($q = 0; $q -lt 3; $q++) { $lp += Box $sl ($d[0] + 18) (166 + $q * 14) (120 - $q * 22) 4 '#475569' $null 0.5 }
}
$lpG = Grp $sl $lp
$qs = @('¿Más {b|creatividad}?', '¿Mejores {b|personajes}?', '¿{b|Trama} más interesante?')
$qsh = @(); $y = 240
foreach ($q in $qs) {
  $p = @()
  $p += Txt $sl 64 $y 388 22 $q 15 $BODY
  $p += TBox $sl 64 ($y + 26) 48 22 'A' 11 $TXT $SURF2 $LINE $true $FS 0.3
  $p += TBox $sl 118 ($y + 26) 48 22 'B' 11 $TXT $SURF2 $LINE $true $FS 0.3
  $p += TBox $sl 172 ($y + 26) 128 22 'No puedo decidir' 10.5 $TXT $SURF2 $LINE $false $F 0.3
  $qsh += Grp $sl $p; $y += 74
}
$bt = @()
$bt += Box $sl 484 92 428 186 $SURF $LINE 0.05 1
$bt += Label $sl 500 102 396 'BRADLEY-TERRY' $AMBER 10
$bt += Txt $sl 500 128 396 36 'P(i ≻ j) = exp(β_{i}) / (exp(β_{i}) + exp(β_{j}))' 18 $TXT $FM $false 2 3
$gx = @(@(520, 206), @(566, 188), @(612, 210), @(658, 190), @(590, 236))
foreach ($ed in @(@(0, 1), @(1, 2), @(2, 3), @(0, 4), @(4, 2), @(1, 4))) { $a0 = $gx[$ed[0]]; $a1 = $gx[$ed[1]]; $bt += Arrow $sl ($a0[0] + 7) ($a0[1] + 7) ($a1[0] + 7) ($a1[1] + 7) $AMBER 1.25 $false $false }
foreach ($g in $gx) { $bt += Box $sl $g[0] $g[1] 14 14 $SURF2 $AMBER 0 1.5 $null 9 }
$bt += Txt $sl 700 200 196 30 "grafo {cb:$GREEN|conexo} → orden global" 13 $BODY $F $false 1 3
$btG = Grp $sl $bt
$jz = @()
$jz += Box $sl 484 290 428 198 $SURF $VIOLET 0.05 1.25
$jz += Label $sl 500 300 396 'JUEZ APRENDIDO · UNO POR CRITERIO' $VIOLET 10
$jz += Txt $sl 500 324 396 36 'P(A ≻_{c} B) = σ( w_{c}^{⊤} (z_{A} − z_{B}) )' 19 $TXT $FM $false 2 3
$jz += Txt $sl 500 368 396 20 'z: 24 rasgos núcleo' 13 $MUTED $F $false 2
$jz += Txt $sl 500 404 396 70 "Fuera de muestra debe superar`ral {b|azar (0,5)} y a un {b|juez de solo longitud}" 15 $BODY $F $false 2 3
$jzG = Grp $sl $jz
Seq $sl (@($lpG) + $qsh) 0.15
Anim $sl $btG 1
Anim $sl $jzG 1
Notes $sl @'
(Usar si preguntan cómo se agregan los votos o cómo se valida el juez.) La calidad la deciden los lectores, sin escalas.
[clic] Ante dos historias a ciegas, en texto plano y sin pistas del método, responden tres preguntas por separado: creatividad, personajes y trama, con la opción «No puedo decidir». El protocolo incluye siempre líneas base de un solo prompt.
[clic] Los votos se agregan con Bradley-Terry, que da a cada historia una fuerza beta, siempre que el grafo de comparaciones sea conexo. Los intervalos se calculan por bootstrap de lectores, no de votos.
[clic] El juez hace esa fuerza función de los 24 rasgos: una regresión logística por pares con regularización L2. Con pocas historias cualquier modelo acierta dentro de la muestra; por eso se valida fuera de ella, dejando fuera una historia o una familia, frente al azar y frente a un juez que solo ve la longitud.
'@ 'Evaluation.tex §3.4 (pares, Tabla tab:criterios, agregación Bradley-Terry) y §3.5 (juez).' 'Respaldo · Lectores y juez'

# R4 · Estudio humano, H3 y juez
$sl = NewSlide 'Respaldo · Estudio humano y H3' 'RESPALDO' '' $false 'backup'
$null = Box $sl 48 92 300 396 $SURF $LINE 0.04 1
$null = Label $sl 64 102 268 'ESTUDIO HUMANO' $AMBER 10
$null = Txt $sl 64 122 268 44 '8 × 5 × 3 = 120' 32 $TXT $FS $false 2 3
$null = Txt $sl 64 166 268 16 'lectores · pares · preguntas · respuestas' 10.5 $MUTED $F $false 2
$gL = Label $sl 64 212 268 'GRAFO DE COMPARACIONES' $MUTED 9.5
$gp = @($gL)
foreach ($k in 0..4) {
  $x = 84 + $k * 52
  $gp += Arrow $sl ($x + 10) 252 ($x + 10) 294 $AMBER 2 $false $false
  $gp += Box $sl $x 234 20 20 $SURF2 $AMBER 0 1.75 $null 9
  $gp += Box $sl $x 292 20 20 $SURF2 $AMBER 0 1.75 $null 9
}
$gp += Txt $sl 64 336 268 80 "5 pares disjuntos:`r{cb:$CORAL|sin orden global}" 17 $TXT $FS $false 2 3
Seq $sl $gp 0.06
$h3 = @()
$h3 += Box $sl 364 92 548 316 $SURF $LINE 0.04 1
$h3 += Label $sl 380 102 516 'H3 · SESIONES A CIEGAS · UN LECTOR (EL AUTOR)' $CORAL 9.5
$h3 += Txt $sl 380 126 516 18 '{b|Narración} · 5 pares' 14 $BODY
$h3 += Txt $sl 380 214 516 18 '{b|Escritura} · 4 pares' 14 $BODY
$h3 += Txt $sl 380 300 516 18 'A = sin los mecanismos · B = con ellos' 13 $MUTED
$h3G = Grp $sl $h3
$sb1 = @((TBox $sl 380 150 160 30 'A · 2' 12.5 $TXT $SLATE $BG $true $FS 0), (TBox $sl 540 150 160 30 'B · 2' 12.5 $BG $CYAN $BG $true $FS 0), (TBox $sl 700 150 80 30 '— · 1' 12.5 $TXT '#334155' $BG $true $FS 0))
$sb2 = @((TBox $sl 380 238 240 30 'A · 3' 12.5 $TXT $SLATE $BG $true $FS 0), (TBox $sl 620 238 80 30 'B · 1' 12.5 $BG $CYAN $BG $true $FS 0))
$verd = Txt $sl 380 336 516 50 "B corrigió los defectos {cb:$CORAL|y no ganó}" 20 $TXT $FS $false 1 3
Anim $sl $h3G 1
$i = 0; foreach ($b in ($sb1 + $sb2)) { Anim $sl $b 2 (0.3 + $i * 0.25) $WIPE 0.4 $LEFT; $i++ }
Anim $sl $verd 2 1.8
$jz2 = TBox $sl 364 420 548 68 "{cb:$CORAL|Juez:}  0,50–0,65  ·  {b|no validado fuera de muestra}" 17 $TXT '#2B1622' $CORAL $false $F 0.1
Anim $sl $jz2 1
Notes $sl @'
(Usar si preguntan por el estudio humano, H3 o el juez.) En el estudio participaron ocho lectores, graduados de Ciencia de la Computación, incluido yo, con lectura alta, media y baja, vía Telegram. Cada uno comparó cinco pares con tres preguntas: 120 respuestas.
[clic] Esos cinco pares son disjuntos: forman cinco componentes, así que permiten preferencias dentro de cada par, pero no un orden global con Bradley-Terry.
[clic] Para H3 se conservan dos sesiones a ciegas. En narración, B redujo los párrafos tipo acta y los verbos de habla repetidos; en escritura, los párrafos marcados por el código bajaron de 0,25–0,68 a 0,00–0,10. Aun así, B no ganó: empató en narración y perdió tres de cuatro pares en escritura. Las leí yo, así que es una observación, no una prueba.
[clic] Para el juez se comunicó un acierto de 0,50 a 0,65; sin su desglose por criterio y su partición, no lo presento como validado fuera de muestra.
'@ 'Experiments.tex §5.5 (estudio: 8 lectores, 10 textos, 5 pares, 120 respuestas; pares disjuntos), §5.2.2 (Tabla tab:lecturas, 2026-10-27, lector: el autor) y §5.6 (juez, Tabla tab:juez-actual). No hay porcentajes de preferencia: el registro individual no se ha localizado.' 'Respaldo · Estudio humano y H3'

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

# R5 · Memoria
$sl = NewSlide 'Respaldo · Recuperación de la memoria' 'RESPALDO' '' $false 'backup'
$null = TBox $sl 64 96 832 64 's(m) = 1,0·rel(m) + 0,6·1 / (1 + 0,25 (k − k_{m})) + 0,5·imp(m) + 0,3·comp(m)' 21 $TXT $SURF2 $null $false $FM 0.1
$defs = @('rel(m): relevancia léxica', 'k − k_{m}: recencia, en escenas', 'imp(m): importancia', 'comp(m): compañía presente')
$y = 186; foreach ($d in $defs) { $null = Txt $sl 84 $y 792 40 "{c:$AMBER|●}  $d" 18 $BODY $F $false 1 3; $y += 48 }
$null = TBox $sl 64 390 832 76 "Al actor: {b|6 registros} + {b|2 reflexiones}  ·  sin embeddings" 20 $TXT $SURF $LINE $false $F 0.08
Notes $sl @'
(Usar si preguntan cómo se recupera la memoria o por qué no hay embeddings.) La puntuación suma cuatro términos. La relevancia es el solapamiento léxico entre el registro y la escena, entre 0 y 1, y pesa más una palabra rara en el pasado del personaje. La recencia cuenta las escenas transcurridas desde que se formó el registro. La importancia la fijan reglas para los turnos y la propone el modelo para las reflexiones. La compañía es la fracción de los personajes presentes que intervinieron en el registro. Al actor llegan los 6 registros mejor puntuados y sus 2 reflexiones más recientes. Sin embeddings ni llamadas al modelo, la misma ejecución puntúa igual en cualquier máquina. Tras cada escena, el estado del actor se sustituye, no se acumula.
'@ 'Generator.tex §2.4.2, ecuación de s(m); Park et al. (2023).' 'Respaldo · Recuperación de la memoria'

# R6 · Lista núcleo
$sl = NewSlide 'Respaldo · Los 24 rasgos núcleo' 'RESPALDO' '' $false 'backup'
$rows = @(
  @('Criterio', 'Rasgos'),
  @('Personajes (7)', 'proporción de diálogo · proactividad del protagonista · decisiones con coste · cuota del personaje más presente · reparto de la participación entre escenas · mentiras · reparto del diálogo entre hablantes'),
  @('Trama (13)', 'promesas de apertura · señales de progreso · preparación del pago final · ciclos «sí, pero» · ciclos «no, y además» · soluciones preparadas · escenas con cambio · escenas con conflicto · secretos revelados · complicaciones · sucesos azarosos o externos · usos de objetos · contradicciones'),
  @('Creatividad (3)', 'repetición de trigramas · límites del mundo · giros'),
  @('Sin criterio (1)', 'palabras, como covariable de la longitud')
)
$t = Table $sl $rows 64 100 @(160, 672) 44 14
$t.Table.Rows.Item(2).Height = 84; $t.Table.Rows.Item(3).Height = 108
Notes $sl @'
(Usar si preguntan qué rasgos entran al juez y por qué esos.) Seis se calculan por código: palabras, proporción de diálogo y repetición de trigramas, del texto; cuota del personaje más presente y reparto de la participación, de la partición en escenas; y reparto del diálogo, de las réplicas. Los repartos son entropía normalizada: 1 si todos participan por igual. La lista provisional tenía 28 rasgos el 28 de octubre y quedó en 24 tras validar el extractor, el 30 de octubre.
'@ 'Evaluation.tex §3.2.2, Tabla tab:nucleo; Anexo de la lista núcleo.' 'Respaldo · Los 24 rasgos núcleo'

# R7 · Validación del extractor
$sl = NewSlide 'Respaldo · Validación del extractor' 'RESPALDO' '' $false 'backup'
$th = @(@('Precisión', '≥ 80 %', 'citas correctas'), @('Cobertura', '≥ 70 %', 'hallazgos humanos contados'), @('Estabilidad', '≤ 0,25', 'variación al repetir'), @('Techo del registro', '≤ 10 % o 1', 'texto ≤ registro'))
$i = 0
foreach ($t in $th) {
  $x = 64 + $i * 212
  $null = Box $sl $x 96 196 130 $SURF $LINE 0.08 1
  $null = Label $sl ($x + 14) 108 170 $t[0].ToUpper() $CYAN 9.5
  $null = Txt $sl ($x + 14) 128 170 40 $t[1] 28 $TXT $FS
  $null = Txt $sl ($x + 14) 178 170 40 $t[2] 14 $BODY
  $i++
}
$null = TBox $sl 64 262 832 120 ("{cb:$AMBER|Registrado · 29 oct 2026}`r" + "Precisión {b|1,00} sobre citas resueltas  ·  cobertura {b|no calculable}") 20 $TXT $SURF $LINE $false $F 0.05
Notes $sl @'
(Usar si preguntan si el extractor es fiable.) Los umbrales se fijaron antes de extraer: precisión de al menos 80 % en las citas juzgadas una a una; cobertura de al menos 70 % de lo que una persona encuentra; diferencia relativa media de 0,25 o menos al repetir en 6 historias; y el texto no debe superar al registro de la función. Con menos de 5 citas juzgadas, el resultado es «sin evidencia suficiente». Lo registrado el 29 de octubre: 12 historias, 5 simuladas, 4 narrativas y 3 líneas base, de las versiones 7.8 a 7.22, 21.471 palabras, con la extracción repetida en 6. Precisión 1,00 sobre las citas resueltas en los 17 rasgos con citas juzgadas; «mentiras» no tuvo ninguna. Con menos de 5 citas quedaron preparación del pago final, contradicciones y secretos revelados. Los campos de omisiones están vacíos, así que la cobertura no se puede calcular. Clave: precisión 1,00 describe citas resueltas, no garantiza cobertura. Los registros son del catálogo anterior a la lista vigente.
'@ 'Evaluation.tex §3.2.3 (umbrales); Experiments.tex §5.3 y Tabla tab:extractor (tablas/extractor_revision.tex).' 'Respaldo · Validación del extractor'

# R8 · Coste
$sl = NewSlide 'Respaldo · Coste por unidad de la matriz' 'RESPALDO' '' $false 'backup'
$rows = @(
  @('Unidad', 'Ejecuciones', 'Modelo principal', 'Modelo de la función', 'Tokens (miles)'),
  @('Base simulada', '5', '49–133', '49–115', '299–570'),
  @('Narrativa desde el plan de la base', '2', '11–14', '0', '49–74'),
  @('Renarración con otro tono o visión', '8', '13–16', '0', '49–75'),
  @('Base fallida (obra 04, repetición 2)', '1', '0', '198', '320')
)
$null = Table $sl $rows 64 110 @(296, 120, 136, 160, 120) 52 14 2
Notes $sl @'
(Usar si preguntan por el coste o por la cuota.) Las llamadas son intentos por modelo, incluidos los fallidos, registrados el 28 y el 30 de octubre. Las 9 líneas base usaron una llamada cada una, salvo un reintento tras un fallo del proveedor. La configuración de referencia simulada hizo 236 llamadas, 133 al modelo principal y 103 al de la función, y unos 570.000 tokens.
'@ 'Experiments.tex §5.4, Tabla tab:coste; §5.2.3.' 'Respaldo · Coste por unidad de la matriz'

# R9 · Mecanismos opcionales
$sl = NewSlide 'Respaldo · Mecanismos y su estado' 'RESPALDO' '' $false 'backup'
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
$null = Table $sl $rows 64 92 @(330, 180, 130, 192) 32 12.5
Notes $sl @'
(Usar si preguntan qué mecanismos existen y cómo se decidió la configuración de referencia.) Apagado, cada mecanismo deja el generador como estaba; una prueba lo comprueba en el inventario. Su estado por defecto cambia solo por una lectura humana a ciegas, no por una medida automática.
'@ 'Generator.tex §2.6, Tabla tab:mecanismos.' 'Respaldo · Mecanismos y su estado'

# =====================================================================
# R10 · El misterio del faro (ejecución real: obra 03, configuración de referencia 7.22)
# =====================================================================
$sl = NewSlide 'El misterio del faro' 'RESPALDO · OBRA 03' 'real' $false 'backup'
$dx = @(48, 268, 488, 708)
function Stage($sl, $x, $col, $lab) {
  $p = @()
  $p += Box $sl $x 92 204 304 $SURF $col 0.05 1.25
  $p += Label $sl ($x + 14) 104 180 $lab $col 10
  $p
}
$g1 = Stage $sl $dx[0] $CYAN 'PETICIÓN'
$g1 += Txt $sl ($dx[0] + 14) 132 176 200 "«…{b|Distingue claramente lo que sabe cada personaje}…»" 19 $BODY 'Georgia' $false 1 3
$g1 += Txt $sl ($dx[0] + 14) 362 176 22 'obra 03' 11 $MUTED
$g2 = Stage $sl $dx[1] $CYAN 'PLAN VALIDADO'
$g2 += Txt $sl ($dx[1] + 14) 150 176 90 '6' 72 $TXT $FL $false 2 3
$g2 += Txt $sl ($dx[1] + 14) 244 176 30 'eventos' 20 $BODY $F $false 2
$g2 += Txt $sl ($dx[1] + 14) 278 176 24 '3 capítulos' 15 $MUTED $F $false 2
$g3 = Stage $sl $dx[2] $AMBER 'FUNCIÓN · NURIA'
$g3 += Txt $sl ($dx[2] + 14) 128 176 86 "{cb:$AMBER|Dice:} «Mi padre no está en condiciones de ser juzgado por sus papeles…»" 13.5 $TXT
$th = TBox $sl ($dx[2] + 10) 222 184 84 "{cb:$VIOLET|Piensa:} «…ahí están los documentos de los cobradores.»" 13.5 $BODY '#1F1A33' $VIOLET $false $F 0.08 1
$th.TextFrame.MarginLeft = 10; $th.TextFrame.MarginRight = 8
$mem = Txt $sl ($dx[2] + 14) 320 180 64 "{c:$GREEN|✓}  memoria de Nuria`r{c:$CORAL|✗}  memoria de Mara" 14 $BODY
$mem.TextFrame.TextRange.ParagraphFormat.SpaceAfter = 6
$g4 = Stage $sl $dx[3] $CORAL 'HISTORIA · CAPÍTULO 1'
$g4 += Txt $sl ($dx[3] + 14) 132 176 180 '—Mi padre no está en condiciones de ser juzgado por sus papeles…' 17 $TXT 'Georgia' $false 1 3
$g4 += Txt $sl ($dx[3] + 14) 340 176 40 'el pensamiento no llega' 13 $MUTED $FS
$da = @(); for ($k = 0; $k -lt 3; $k++) { $da += Arrow $sl ($dx[$k] + 205) 244 ($dx[$k + 1] - 1) 244 $LIGHT 2 }
$cost = TBox $sl 48 410 864 64 "{b|236 llamadas} al modelo  ·  ≈570.000 {i|tokens}" 22 $BODY $SURF2 $null $false $F 0.1
Seq $sl $g1 0.08
Seq $sl (@($da[0]) + $g2) 0.08
Seq $sl (@($da[1]) + $g3 + @($th, $mem)) 0.12
Seq $sl (@($da[2]) + $g4 + @($cost)) 0.12
Notes $sl @'
(Usar si piden ver el motor en una ejecución real, por ejemplo en la pregunta 3 de la oponencia.) Esto no es un ejemplo inventado: es la ejecución de referencia, el misterio del faro.
[clic] La petición describe una isla incomunicada y un farero desaparecido de una habitación cerrada por dentro, y pide algo explícito: distinguir claramente lo que sabe cada personaje.
[clic] El plan validado tiene seis eventos en tres capítulos.
[clic] En la función, Nuria, la hija del farero, le cierra el paso a Mara, la archivista. En voz alta defiende la privacidad de su padre; por dentro piensa: «ahí están los documentos de los cobradores». (Pausa.) Ese pensamiento quedó en la memoria de Nuria; en la de Mara, solo la réplica.
[clic] Y el narrador lo convierte en prosa: la réplica llega casi literal; el pensamiento, no. Todo costó 236 llamadas al modelo y unos 570.000 tokens.
'@ 'Ejecución real Stories/Stagecraft/20261028-192554-el-misterio-del-faro (versión 7.22): request.json (petición), story_plan.json (6 eventos, 3 capítulos), performance.md (turno capitulo_1-scene-1-t002), memory/nuria/records.jsonl (nuria-m0005 own_turn y nuria-m0006 thought), memory/mara/records.jsonl (mara-m0005 observed; ningún registro con el pensamiento), story.md (capítulo 1). Llamadas y tokens: Experiments.tex §5.2.3 y Tabla tab:coste (133 al modelo principal y 103 al de la función).' 'El misterio del faro'

# ---------- Numeración con el orden definitivo ----------
$MAINN = @($pres.Slides | Where-Object { $script:kind[$_.SlideID] -eq 'main' }).Count
$mi = 0; $bi = 0; $oi = 0; $labels = @{}
foreach ($s in $pres.Slides) {
  switch ($script:kind[$s.SlideID]) {
    'backup' { $bi++; $lab = "R$bi"; $frac = 1.0 }
    'opp'    { $oi++; $lab = "P$oi"; $frac = 1.0 }
    default  { $mi++; $lab = "$mi / $MAINN"; $frac = $mi / $MAINN }
  }
  $labels[$s.SlideIndex] = $lab
  foreach ($sh in @($s.Shapes)) {
    if ($sh.Name -eq 'pgnum') { $sh.TextFrame.TextRange.Text = $lab }
    if ($sh.Name -eq '!!progress') { $sh.Width = [Math]::Max(6, 864 * $frac) }
  }
}
foreach ($m in $script:meta) { $m | Add-Member -NotePropertyName label -NotePropertyValue ($labels[$m.n] -replace ' / .*', '') }

# ---------- Ventanas de tiempo y notas del orador ----------
function MS([int]$sec) { '{0}:{1:D2}' -f [Math]::Floor($sec / 60), ($sec % 60) }
$t0 = 0
foreach ($m in @($script:meta | Sort-Object n)) {
  if ($m.backup) { $m.time = 'Respaldo' } elseif ($m.opp) { $m.time = 'Oponencia' } else {
    $w = ([regex]::Matches(($m.voz -replace '\[clic\]', ''), '\S+')).Count
    $pz = ([regex]::Matches($m.voz, '\(Pausa')).Count
    $d = [int][Math]::Max(15, 5 * [Math]::Round(($w / 2.1 + 3 * $pz) / 5))
    $m.time = '{0}–{1} · {2} s' -f (MS $t0), (MS ($t0 + $d)), $d; $t0 += $d
  }
  $full = "⏱ $($m.time)`n`nVOZ`n$($m.voz)`n`nFUENTE`n$($m.src)"
  $pres.Slides.Item($m.n).NotesPage.Shapes.Placeholders.Item(2).TextFrame.TextRange.Text = ($full -replace "`n", "`r")
}
"Duración estimada de la exposición: $(MS $t0)"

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
  # auto: la primera forma aparece sola al entrar, antes del primer clic.
  $auto = ($seq.Count -gt 0 -and $seq.Item(1).Timing.TriggerType -ne 1)
  [pscustomobject]@{ n = $s.SlideIndex; efectos = $seq.Count; clics = $clicks; marcas = $marks; palabras = $words; auto = $auto; morph = $s.SlideShowTransition.EntryEffect; ok = ($clicks -eq $marks) }
}
$report | Format-Table -AutoSize | Out-String -Width 200
"Palabras habladas (1-$MAINN): " + (($report | Where-Object { $_.n -le $MAINN } | Measure-Object palabras -Sum).Sum)
foreach ($m in $script:meta) {
  $r = $report | Where-Object { $_.n -eq $m.n }
  $m | Add-Member -NotePropertyName clics -NotePropertyValue $r.clics
  $m | Add-Member -NotePropertyName auto -NotePropertyValue $r.auto
}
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
  $n = $i + 1; $lb = $labels[$n]
  if ($lb -like '* / *') { $t = "$n" } elseif ($lb -like 'P*') { $t = "$lb · oponencia" } else { $t = "$lb · respaldo" }
  $g.DrawString($t, $font, [Drawing.Brushes]::Black, $x, $y)
  $img = [Drawing.Image]::FromFile($files[$i].FullName); $g.DrawImage($img, $x, $y + $lab, $tw, $th); $img.Dispose()
}
$bmp.Save("$OUT\vista-general.png", [Drawing.Imaging.ImageFormat]::Png); $g.Dispose(); $bmp.Dispose()
'OK'
