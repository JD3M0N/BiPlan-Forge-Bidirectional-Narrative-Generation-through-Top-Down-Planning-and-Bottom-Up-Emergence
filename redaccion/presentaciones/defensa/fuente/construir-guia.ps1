# Uso: powershell -File construir-guia.ps1 (requiere haber ejecutado antes construir-presentacion.ps1).
# Genera la guía de exposición (HTML -> Word -> DOCX y PDF) a partir de las notas de la presentación.
$ErrorActionPreference = 'Stop'
$OUT = Split-Path $PSScriptRoot -Parent
$SP  = Join-Path $env:TEMP 'defensa-build'
$meta = Get-Content "$SP\meta.json" -Raw -Encoding UTF8 | ConvertFrom-Json

function Esc([string]$t) { $t.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;') }
function Voz([string]$t) {
  $out = @()
  foreach ($line in ($t -split "`n")) {
    if (-not $line.Trim()) { continue }
    $h = Esc $line
    $h = $h.Replace('[clic]', '<span class="clic">[clic]</span>')
    $out += "<p class=""voz"">$h</p>"
  }
  $out -join "`n"
}

$main = @($meta | Where-Object { -not $_.backup -and -not $_.opp })
$opp = @($meta | Where-Object { $_.opp })
$backup = @($meta | Where-Object { $_.backup })
# Puntos de control: se buscan por título, no por número.
$cpTitles = @('Stagecraft: el modelo', '¿Cómo sabemos si funciona?', 'Hipótesis')
function SlideNo([string]$title) { [int](@($meta | Where-Object { $_.title -eq $title })[0].n) }
$cp = @($cpTitles | ForEach-Object { SlideNo $_ })
# Hora límite de cada punto de control: el inicio de su ventana más 15 s de margen.
function CpTime([int]$n) {
  $st = (@($meta | Where-Object { $_.n -eq $n })[0].time -split '–')[0] -split ':'
  $s = [int]$st[0] * 60 + [int]$st[1] + 15
  '{0}:{1:D2}' -f [Math]::Floor($s / 60), ($s % 60)
}
$cpT = @($cp | ForEach-Object { CpTime $_ })
# Números que cita la prosa, buscados por título.
$nCaso = SlideNo 'El caso de la carta robada'; $nHolmes = SlideNo '¿Y si Holmes supiera quién es el culpable?'
$nDis = SlideNo 'Diseño de la investigación'; $nProb = SlideNo 'Tres problemas'; $nProp = SlideNo 'Propuestas'; $nArq = SlideNo 'Stagecraft: el modelo'
$nGrafo = SlideNo 'El plan es un grafo'; $nDir = SlideNo 'El director y el narrador'; $nEval = SlideNo '¿Cómo sabemos si funciona?'
$nImp = SlideNo 'Un sistema reproducible'; $nExp = SlideNo 'Experimentos'; $nHip = SlideNo 'Hipótesis'; $nCon = SlideNo 'Conclusiones'
# El faro es respaldo: se cita por su etiqueta (R10) y su número para saltar.
$faro = @($meta | Where-Object { $_.title -eq 'El misterio del faro' })[0]; $nFaro = [int]$faro.n; $lFaro = $faro.label
$nums = @($nCaso, $nHolmes, $nDis, $nProb, $nProp, $nArq, $nGrafo, $nDir, $nEval, $nImp, $nExp, $nHip, $nCon, $nFaro) + $cp
if (@($nums | Where-Object { $_ -le 0 }).Count) { throw 'Un título buscado no existe en la presentación.' }
$autoList = @($main | Where-Object { $_.auto } | ForEach-Object { $_.n })
$autoTxt = (($autoList[0..($autoList.Count - 2)]) -join ', ') + ' y ' + $autoList[-1]
$last = $main.Count
$words = 0; foreach ($m in $main) { $words += ([regex]::Matches(($m.voz -replace '\[clic\]', ''), '\S+')).Count }

# ---------- Tabla de tiempos ----------
$rows = foreach ($m in $main) {
  $w = ([regex]::Matches(($m.voz -replace '\[clic\]', ''), '\S+')).Count
  $mark = ''; if ($cp -contains [int]$m.n) { $mark = ' class="cp"' }
  "<tr$mark><td class=""c"">$($m.n)</td><td>$(Esc $m.title)</td><td class=""c"">$(Esc ($m.time -replace ' · .*', ''))</td><td class=""c"">$($m.clics)</td><td class=""c"">$w</td></tr>"
}

# ---------- Guion por diapositiva ----------
$script = foreach ($m in $main) {
@"
<div class="slide">
<h3><span class="num">$($m.n)</span> $(Esc $m.title) <span class="time">$(Esc $m.time) · $($m.clics) clic(s)</span></h3>
$(Voz $m.voz)
<p class="src"><b>Fuente en la tesis:</b> $(Esc $m.src)</p>
</div>
"@
}
$oppRows = foreach ($m in $opp) {
  $full = (($m.voz -split 'Pregunta completa: ')[1])
@"
<p class="q">$($m.label) · diapositiva $($m.n)</p>
<p class="a">$(Esc $full)</p>
<p class="a"><span class="clic">[Respuesta: completa aquí, Josue.]</span></p>
"@
}
$backupRows = foreach ($m in $backup) { "<tr><td class=""c"">$($m.label)</td><td>$(Esc $m.title)</td><td class=""c"">$($m.n)</td><td>$(Esc $m.voz)</td></tr>" }

$html = @"
<!doctype html>
<html lang="es"><head><meta charset="utf-8"><title>Guía de exposición</title>
<style>
  body { font-family: 'Segoe UI', Calibri, sans-serif; font-size: 11pt; color: #1F2937; line-height: 1.4; }
  h1 { font-size: 22pt; color: #0B1220; margin: 0 0 4pt 0; }
  h2 { font-size: 15pt; color: #0369A1; border-bottom: 1.5pt solid #0369A1; padding-bottom: 2pt; margin-top: 18pt; page-break-after: avoid; }
  h3 { font-size: 12pt; color: #0B1220; margin: 12pt 0 4pt 0; page-break-after: avoid; }
  .num { display: inline-block; background: #0369A1; color: #FFFFFF; padding: 0 5pt; font-size: 10.5pt; }
  .time { color: #6B7280; font-weight: normal; font-size: 9.5pt; }
  .sub { color: #4B5563; font-size: 11.5pt; margin: 0 0 12pt 0; }
  p.voz { margin: 3pt 0 3pt 0; }
  .clic { color: #B91C1C; font-weight: bold; }
  p.src { color: #6B7280; font-size: 9pt; margin: 4pt 0 8pt 0; }
  table { border-collapse: collapse; width: 100%; margin: 6pt 0 10pt 0; font-size: 10pt; }
  th { background: #E0F2FE; color: #0B1220; text-align: left; padding: 3pt 6pt; border: 0.75pt solid #BAE6FD; }
  td { padding: 3pt 6pt; border: 0.75pt solid #E5E7EB; vertical-align: top; }
  td.c { text-align: center; }
  tr.cp td { background: #FEF3C7; }
  .box { border: 1pt solid #FBBF24; background: #FFFBEB; padding: 6pt 10pt; margin: 8pt 0; }
  .note { border-left: 3pt solid #0369A1; background: #F0F9FF; padding: 4pt 10pt; margin: 8pt 0; }
  .q { font-weight: bold; color: #0B1220; margin: 10pt 0 2pt 0; page-break-after: avoid; }
  .a { margin: 0 0 4pt 0; }
  .brk { page-break-before: always; }
  ul { margin-top: 2pt; } li { margin-bottom: 2pt; }
</style></head><body>

<h1>Guía de exposición · Defensa de tesis</h1>
<p class="sub">Generación narrativa bidireccional: planificación Top-Down y emergencia Bottom-Up<br>
Josue Rolando Naranjo Sieiro · Tutor: Dr. Alejandro Piad Morffis · Facultad de Matemática y Computación, UH</p>

<div class="box"><b>Objetivo:</b> exponer en <b>menos de 15 minutos</b>. El guion hablado suma <b>$words palabras</b>:
a un ritmo de exposición (120–130 palabras por minuto) son unos <b>13–14 minutos</b>, con margen
para las pausas. Las cifras de esta guía y de las diapositivas salen de la tesis o, en el respaldo $lFaro, de la ejecución de referencia; ninguna es nueva. Las diapositivas casi no tienen texto: la explicación está en el guion de la sección 3 y en las notas de cada diapositiva.</div>

<h2>1. Antes de empezar</h2>
<ul>
<li><b>Archivos</b> (carpeta <i>redaccion/presentaciones/defensa</i>): <i>defensa.pptx</i> (presentación con animaciones y notas),
<i>defensa.pdf</i> (respaldo sin animaciones), esta guía en Word y PDF, y <i>vista-general.png</i> con todas las diapositivas.</li>
<li><b>PowerPoint</b>: usa Microsoft 365 o 2019 o posterior. Las transiciones son <b>Morph</b> (en versiones antiguas se ven como un
desvanecimiento, sin romperse). La fuente es Segoe UI, que viene con Windows; no hay vídeos, enlaces ni fuentes externas.</li>
<li><b>Vista del moderador</b>: Presentación con diapositivas → «Usar vista del moderador». Verás las notas (con el guion completo,
los tiempos y la fuente de cada cifra), el cronómetro y la siguiente diapositiva.</li>
<li><b>Avance</b>: manual. Cada <span class="clic">[clic]</span> del guion es una pulsación (clic, flecha derecha, barra espaciadora o
el presentador inalámbrico). Al entrar en una diapositiva, algunas formas aparecen solas (diapositivas $autoTxt):
espera a que terminen antes del primer clic.</li>
<li><b>Fin de la charla</b>: la diapositiva <b>$last</b> («Gracias»). Las $($last + 1)–$($last + $opp.Count) son las preguntas de la oponencia
(P1–P$($opp.Count)), una por diapositiva, y las $($last + $opp.Count + 1)–$($meta.Count) son de respaldo (R1–R$($backup.Count)): no avances a ellas salvo
para responder. En la presentación, escribe el número y pulsa Intro para saltar (por ejemplo, <b>$($last + 1) Intro</b> abre P1 y
<b>$($last + $opp.Count + 3) Intro</b> abre R3); <b>$last Intro</b> vuelve al cierre.</li>
<li><b>PDF de respaldo</b>: si el equipo no tiene PowerPoint, proyecta el PDF a pantalla completa. Muestra cada diapositiva completa,
sin animaciones: di el guion igual, pero sin esperar los clics.</li>
<li><b>Ejemplo didáctico</b>: el caso de la carta robada (Holmes, el mayordomo, la doncella y la carta en el reloj) es un ejemplo
inventado para explicar el sistema; no es una trama de Doyle ni una historia del corpus, y las diapositivas que lo usan lo indican.
Doyle, Holmes y Watson son una analogía: autor y director, actores, narrador. Lo único real de la diapositiva $nCaso es el incidente:
la primera ejecución real dio al detective la solución de partida.</li>
<li><b>Ejecución real</b>: el respaldo $lFaro («El misterio del faro», número $nFaro) sí es real, y lo indica. Úsalo si piden ver el motor
funcionando, por ejemplo en la pregunta 3 de la oponencia. Es la ejecución de referencia
de la obra 03 (versión 7.22), carpeta <i>Stories/Stagecraft/20261028-192554-el-misterio-del-faro</i>; las frases en pantalla son
literales de <i>request.json</i>, <i>performance.md</i> y <i>story.md</i>. Ten la carpeta a mano por si piden verla.</li>
<li><b>Humor</b>: hay cuatro momentos ligeros: uno en la $nHolmes, uno en la $nCaso, uno en la $nDir y uno en la $last. Dilos con naturalidad y sigue sin esperar la risa.
En experimentos, hipótesis y conclusiones ($nExp–$nCon), ninguno.</li>
</ul>

<h2>2. Mapa de tiempos</h2>
<p>Las filas resaltadas son <b>puntos de control</b>: mira el cronómetro al entrar en ellas.</p>
<table><tr><th>#</th><th>Diapositiva</th><th>Ventana</th><th>Clics</th><th>Palabras</th></tr>
$($rows -join "`n")
</table>
<div class="note">
<b>Puntos de control:</b> entrar en la <b>$($cp[0])</b> antes de <b>$($cpT[0])</b>, en la <b>$($cp[1])</b> antes de <b>$($cpT[1])</b> y en la <b>$($cp[2])</b> antes de <b>$($cpT[2])</b>.<br>
<b>Si vas tarde</b>, recorta en este orden sin quitar ninguna salvedad sobre los resultados:
<ol>
<li>Diapositiva ${nDis}: no leas el problema científico entero; resume «generar sin perder la trama ni la agencia, y evaluar sin un juez LLM». Ahorra ~15 s.</li>
<li>Diapositiva ${nExp}: di solo «130 elegibles de 346; 236 llamadas frente a 22; juez entre 0,50 y 0,65, sin validar». Ahorra ~15 s.</li>
<li>Diapositiva ${nImp}: di solo la primera frase y avanza el clic. Ahorra ~10 s.</li>
<li>Diapositiva ${nArq}: en los clics de Análisis, Guion, Registro e Historia di solo el nombre de la pieza. Ahorra ~15 s.</li>
<li>Diapositiva ${nProb}: en el tercer clic di solo «y tercero, la medida: sin ella no se sabe si un mecanismo mejora o solo cambia». Ahorra ~10 s.</li>
<li>Diapositiva ${nEval}: en el último clic di solo «scikit-learn, SciPy y SQLite». Ahorra ~5 s.</li>
<li>Diapositiva ${nDir}: omite el chiste de la puerta. Ahorra ~5 s.</li>
</ol>
Nunca recortes la $nEval (cómo se evalúa) ni la $($cp[2]) (hipótesis y alcance): el tribunal juzgará si los resultados se presentan con su alcance real.
</div>

<h2 class="brk">3. Guion por diapositiva</h2>
<p>El texto es una guía, no un libreto para leer: apréndete la idea de cada párrafo y las cifras. Las marcas
<span class="clic">[clic]</span> indican cuándo avanzar.</p>
$($script -join "`n")

<h2 class="brk">4. Preguntas probables del tribunal</h2>
<p>Responde primero con la idea central en una o dos frases (20–30 s) y amplía solo si piden más. Si preguntan por un dato que la tesis
no tiene, dilo y explica qué registro o comparación lo resolvería. Las diapositivas de respaldo útiles se indican entre corchetes.</p>

<p class="q">¿Por qué no usar un LLM como juez de calidad, si es lo habitual?</p>
<p class="a">Porque la literatura muestra que los jueces LLM favorecen sus propias generaciones y los textos de IA (Zheng et al.,
Panickssery et al., Tutone et al.), y su opinión no se puede verificar. Aquí el modelo solo cuenta, con una cita que el código comprueba
carácter por carácter; la calidad la deciden lectores, y el juez se aprende de ellos, como en LitBench o en los modelos de Go et al.</p>

<p class="q">¿Por qué comparaciones por pares y no una escala de 1 a 10?</p>
<p class="a">Con escalas absolutas, incluso los expertos coinciden poco (Amidei et al.; Chiang y Lee), y ordenar es más fiable que
puntuar. En el antecedente directo, la tesis de Fuentes Rodríguez, las valoraciones de 1 a 10 apenas distinguieron dos sistemas.
Un 8 no significa nada solo; que una historia gane a otra, sí.</p>

<p class="q">Usted participó como lector. ¿No sesga el estudio?</p>
<p class="a">Es una limitación que la tesis declara. Me identifiqué como participante para que el análisis pueda separar mis
respuestas, como prevé la metodología (con y sin el autor). Las dos sesiones sobre H3 las leí solo yo; por eso las presento como
observación descriptiva compatible con la hipótesis, no como prueba.</p>

<p class="q">¿Por qué no muestra porcentajes de preferencia del estudio?</p>
<p class="a">Porque las respuestas se transcribieron a mano desde el bot y el registro individual de los ocho lectores, junto con la
correspondencia entre los diez textos y sus ejecuciones, no se localizó en los archivos revisados. Informo la participación declarada
(120 respuestas) y no reconstruyo elecciones que no puedo respaldar. Recuperar ese registro es la primera recomendación.</p>

<p class="q">¿Qué significa el rango de 0,50 a 0,65 del juez?</p>
<p class="a">Es el rango de acierto comunicado para el análisis con ocho lectores. Sin el desglose por criterio, los denominadores y la
partición, no lo presento como validado fuera de muestra ni lo comparo con la longitud sola. La metodología exige superar al azar (0,5)
y a un juez que solo ve la longitud; mientras eso no se documente, el juez no está validado. [Diapositiva $nHip; R3 y R4]</p>

<p class="q">¿Por qué no hay un ranking humano global de las historias?</p>
<p class="a">Porque los cinco pares son disjuntos: el grafo de comparaciones tiene cinco componentes y Bradley-Terry solo ordena un
grafo conexo. Permiten estudiar la preferencia dentro de cada par. La recomendación es añadir comparaciones que conecten los pares.
[R3 y R4]</p>

<p class="q">¿Se cumplió H2, la de la memoria propia?</p>
<p class="a">No puedo afirmarlo con los registros disponibles. Se comunicó un resultado favorable, pero faltan los pares de ejecuciones y
los recuentos de menciones a hechos desconocidos. Lo que sí está documentado es una auditoría de 62 contextos reales (versión 7.5)
sin pensamientos ni susurros ajenos: evidencia de que el aislamiento funciona, no de que mejore las escenas.</p>

<p class="q">¿Y H1?</p>
<p class="a">Abierta. La matriz conserva dos narrativas escritas desde los planes de bases simuladas y un informe de diferencias
textuales para la obra 03. Para la preferencia hay que vincular los diez textos del estudio con sus ejecuciones y ampliar la muestra.</p>

<p class="q">¿Qué pasa si los actores no llegan al evento que exige el plan?</p>
<p class="a">El director lee el beat cada tres turnos; si se agota el presupuesto (ocho turnos por defecto), introduce un suceso del
mundo, algo visible que entra al registro como un turno más. Garantiza que la función avance, no que los personajes lleguen solos. En la
validación de la versión 7.22 se forzaron 3 de 6 beats, en una sola ejecución: no es una tasa general.</p>

<p class="q">¿Cómo evita que el narrador invente?</p>
<p class="a">El narrador puede cortar, fundir y reordenar lo ocurrido en un capítulo, pero no añadir sucesos. Recibe enteras las réplicas
clave y el resto resumido; un revisor contrasta cada capítulo con el registro y bloquea un suceso inventado o una contradicción, y
descarta el hallazgo que no cita el turno en que se basa. Donde plan y registro discrepan, manda el registro.</p>

<p class="q">¿Por qué no basta con pedirle al modelo que no revele los secretos?</p>
<p class="a">Porque a los LLMs les cuesta razonar quién sabe qué (Kim et al.). Aquí el secreto se guarda por construcción, como en
Sabre: el actor que no debe saberlo nunca lo recibe en su contexto. La percepción la calcula el código, no el actor.</p>

<p class="q">¿Qué garantiza la cita verificada y qué no?</p>
<p class="a">Garantiza que lo contado está en el texto. No garantiza que se haya contado todo. Por eso el extractor se valida aparte, con
umbrales fijados antes de medir. En los registros, la precisión es 1,00 sobre las citas resueltas, pero los campos de omisiones están
vacíos y la cobertura no se puede calcular. [R7]</p>

<p class="q">¿Cuáles fueron las diez mejores historias del corpus?</p>
<p class="a">No las presento. El corpus destinado a la ordenación tiene 122 historias, pero su lista de identificadores y la salida
de la ordenación siguen pendientes de incorporar al registro reproducible, y el juez no está validado fuera de muestra. Sin eso no
selecciono diez títulos. El ranking del piloto anterior (nueve historias, otro alcance) no se traslada al corpus actual.</p>

<p class="q">¿Por qué el estudio no siguió el protocolo diseñado (12 lectores sin el autor, asignador automático, posiciones compensadas, grafo conexo)?</p>
<p class="a">La tesis declara la diferencia: la aplicación usó 8 participantes con el autor, 10 textos y 5 pares comunes en orden fijo.
Por eso informo la participación y no preferencias, y no estimo un orden global. <span class="clic">[Completa aquí, Josue, el motivo
real: tiempo, disponibilidad de lectores, cuota…; la tesis no lo dice.]</span> La recomendación es ampliar la muestra, alternar orden
y posición A/B y conectar los pares.</p>

<p class="q">¿Por qué 24 rasgos y no los 140 del catálogo?</p>
<p class="a">Con pocas comparaciones humanas, un modelo con 140 variables se sobreajusta. La lista núcleo se fijó antes de ver una sola
preferencia, dentro de una horquilla de 18 a 30; de 28 provisionales quedaron 24 tras validar el extractor. [R6]</p>

<p class="q">¿Por qué la longitud entra al juez?</p>
<p class="a">Para que su peso sea visible. Las historias no se recortan, porque recortarlas las cambia; la longitud se controla en el
juez. Un juez que no supere a uno que solo ve la longitud no ha aprendido nada que la longitud no diga ya.</p>

<p class="q">Si los mecanismos opcionales no ganaron, ¿para qué están?</p>
<p class="a">Son brazos experimentales: apagados dejan el generador como estaba (una prueba lo comprueba) y su estado por defecto cambia
solo por una lectura humana a ciegas. Que no ganaran es justamente la observación que H3 anticipa, siguiendo a WSE-bench. [R9]</p>

<p class="q">¿En qué se diferencia de Yu et al., el trabajo más cercano?</p>
<p class="a">En cuatro cosas: aquí el código valida el plan; la privacidad de la memoria se impone por construcción, no con un historial
común; el narrador sigue la simulación y no el plan cuando discrepan; y la evaluación la deciden lectores, no un juez LLM.</p>

<p class="q">¿Cuánto cuesta generar una historia?</p>
<p class="a">En la configuración de referencia, la simulada hizo 236 llamadas (133 al modelo principal y 103 al de la función), unos
570.000 tokens; la narrativa, 22, y una línea base, una. La cuota diaria de Gemini fue la restricción práctica. [R8]</p>

<p class="q">¿Depende todo de Gemini?</p>
<p class="a">No. Todas las llamadas pasan por una interfaz de proveedor y ningún agente sabe qué modelo le responde; Gemini es la
implementación usada en los experimentos. La evaluación lee solo el texto guardado, así que se aplica a historias de otro generador.</p>

<p class="q">¿Los personajes son conscientes o «piensan»?</p>
<p class="a">No. «Memoria» son registros y una puntuación para recuperarlos (recencia, importancia, relevancia y compañía), sin embeddings.
«Pensamiento» es un campo privado del turno que solo recibe quien lo produce. Los actores son llamadas a un LLM; la tesis no
propone personajes conscientes. [R5]</p>

<p class="q">¿Qué garantiza el código y qué queda en manos del modelo?</p>
<p class="a">El modelo propone el contenido: planes, réplicas y prosa. El código valida la estructura del plan (acíclico, referencias,
orden σ, promesas), decide quién percibe cada turno y qué entra en el contexto de cada actor, y comprueba las citas de los rasgos. Lo que
el código no comprueba no está garantizado: el sello que cayó de unas manos vacías vino de un suceso del mundo, que es texto libre.
[Diapositivas $nGrafo–$nDir]</p>

<p class="q">¿La ejecución del faro es representativa o la eligió por buena?</p>
<p class="a">Es la ejecución de referencia con la que se fijó la configuración 7.22, no una selección por calidad. Muestra el mecanismo
funcionando (el pensamiento de Nuria está en su memoria y no en la de Mara), pero no prueba que las historias sean mejores: eso es lo
que H1 y H2 dejan abiertas. [Respaldo $lFaro, número $nFaro]</p>

<p class="q">¿Qué haría primero con más tiempo?</p>
<p class="a">Completar la trazabilidad: recuperar las respuestas por lector, par y criterio, vincular los diez textos a sus ejecuciones,
conectar los pares y reproducir la validación del juez frente a la longitud. Solo después tendría sentido usar el juez como función
objetivo o buscar configuraciones con un algoritmo genético.</p>

<h2 class="brk">5. Preguntas de la oponencia</h2>
<p>Cada pregunta tiene su diapositiva (P1–P$($opp.Count)), con la pregunta resumida y el espacio libre para completarla. El texto completo
está en las notas. Las respuestas están <span class="clic">pendientes de completar</span>.</p>
$($oppRows -join "`n")

<h2 class="brk">6. Diapositivas de respaldo</h2>
<table><tr><th>R</th><th>Título</th><th>Número para saltar</th><th>Cuándo usarla</th></tr>
$($backupRows -join "`n")
</table>

<h2>7. Ensayo y consejos de exposición</h2>
<ul>
<li><b>Ensaya tres veces en voz alta con cronómetro</b>, de pie y con el presentador o el teclado. Anota el tiempo en las diapositivas
$($cp[0]), $($cp[1]) y $($cp[2]). Si superas los 14 minutos en el segundo ensayo, aplica los recortes de la sección 2.</li>
<li><b>No leas las notas</b>: mira al tribunal y usa las notas como respaldo. Aprende de memoria la frase de Turing, la primera frase de
cada diapositiva y las cifras (346/130, 236 frente a 22, 62 contextos, 0,50–0,65).</li>
<li><b>Señala lo que dices</b>: en los esquemas ($nArq a $nDir), habla del bloque que acaba de aparecer, no del siguiente. En la $nArq cada clic añade una sola pieza: nómbrala y di para qué sirve en una frase.</li>
<li><b>Pausas</b>: después de la frase de Turing (1), de la pregunta de Holmes ($nHolmes), de «eficiencia, excelente; misterio, ninguno» ($nCaso)
y de «el modelo propone; el código decide» ($nProp).</li>
<li><b>Tono de los resultados</b>: preséntalos con su alcance sin disculparte; la cautela es parte de la metodología. Frases útiles:
«con los registros disponibles», «es una observación, no una prueba», «la tesis lo deja como recomendación».</li>
<li><b>Voz y ritmo</b>: habla algo más despacio de lo natural; los nervios aceleran. El cronómetro de la vista del moderador es tu referencia.</li>
</ul>

<h2>8. Lista de control del día</h2>
<ul>
<li>Memoria USB con <i>defensa.pptx</i> y <i>defensa.pdf</i>, y una copia en la nube o en el correo.</li>
<li>Probar en el equipo y el proyector de la sala: que se vean las animaciones y que el texto se lea desde el fondo.
El fondo es oscuro: si el proyector es muy tenue, sube el brillo o baja la luz de la sala.</li>
<li>Activar la vista del moderador y comprobar que el cronómetro empieza desde cero.</li>
<li>Silenciar el teléfono y las notificaciones del equipo.</li>
<li>Agua a mano. Guía impresa (secciones 2 y 4) por si falla la vista del moderador.</li>
</ul>
</body></html>
"@

$htmlPath = "$SP\guia-exposicion.html"
[IO.File]::WriteAllText($htmlPath, $html, (New-Object Text.UTF8Encoding $true))

$wordWasRunning = [bool](Get-Process WINWORD -ErrorAction SilentlyContinue)
$word = New-Object -ComObject Word.Application
$word.Visible = $false
try {
  $doc = $word.Documents.Open($htmlPath, $false, $true)
  $doc.PageSetup.TopMargin = 56; $doc.PageSetup.BottomMargin = 56; $doc.PageSetup.LeftMargin = 62; $doc.PageSetup.RightMargin = 62
  foreach ($t in $doc.Tables) { $t.Range.ParagraphFormat.SpaceBefore = 0; $t.Range.ParagraphFormat.SpaceAfter = 0; $t.Rows.HeightRule = 0 }
  $doc.SaveAs2("$OUT\guia-exposicion.docx", 16)
  $doc.SaveAs2("$OUT\guia-exposicion.pdf", 17)
  "pages: " + $doc.ComputeStatistics(2)
  $doc.Close($false)
} finally { if (-not $wordWasRunning) { $word.Quit() } }
"guide words: $words"
