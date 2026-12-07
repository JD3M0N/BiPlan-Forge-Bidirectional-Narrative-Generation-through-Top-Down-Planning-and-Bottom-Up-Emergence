# Defensa de tesis

Materiales preparados el 28 de noviembre de 2026, rehechos el 5 de diciembre y reestructurados el 6 de
diciembre siguiendo el orden clásico de una defensa: gancho, presentación, diseño, problema,
antecedentes, propuesta, método, experimentos, hipótesis y conclusiones. La exposición dura menos de
15 minutos. Las diapositivas llevan muy poco texto: en pantalla solo hay títulos, etiquetas cortas,
números y dibujos, y la explicación la da el expositor.

- `defensa.pptx`:
  - 19 diapositivas 16:9 de la charla.
  - 4 de la oponencia (P1–P4, diapositivas 20–23).
  - 10 de respaldo (R1–R10, diapositivas 24–33).
  - Tiene animaciones y transiciones Morph, y las formas son nativas y editables.
  - Las notas del orador traen lo que se dice (el guion, con sus `[clic]`), la ventana de tiempo y
    la fuente de cada cifra en la tesis.
- `defensa.pdf`: copia sin animaciones, para proyectar si falta PowerPoint.
- `guia-exposicion.docx` y `guia-exposicion.pdf`:
  - el uso de la presentación;
  - el mapa de tiempos con puntos de control;
  - qué recortar si vas tarde;
  - el guion completo;
  - las preguntas probables del tribunal;
  - las cuatro preguntas de la oponencia con su respuesta en blanco;
  - una lista de ensayo.

  Los huecos en rojo son tuyos: las respuestas a la oponencia y por qué el estudio no siguió el
  protocolo diseñado.
- `vista-general.png`: todas las diapositivas en una imagen.
- `fuente/`: los scripts que regeneran todo con PowerPoint y Word por COM.
  - Se ejecuta primero `construir-presentacion.ps1` y después `construir-guia.ps1`, con PowerPoint
    cerrado: el primero cierra sin guardar cualquier presentación abierta de esta carpeta.
  - El guion vive en las llamadas `Notes` del primer script, y la guía lo toma de ahí.
  - Lo que depende del orden se calcula al final; no hay que tocarlo a mano:
    - la numeración («n / total», «Pk», «Rk»);
    - la barra de progreso;
    - las ventanas de tiempo (2,1 palabras por segundo y 3 s por pausa);
    - los puntos de control;
    - los números de diapositiva que cita la guía, que los busca por título y se detiene si alguno
      no existe.
  - Cada diapositiva es de una de tres clases (`main`, `opp` o `backup`). Solo las `main` cuentan
    para la numeración, la barra y el tiempo.

## Orden

1. **Apertura (1–3):**
   - la frase de Turing;
   - la pregunta de Holmes: ¿y si supiera quién es el culpable desde la primera página?, para
     plantear quién sabe qué y cuándo;
   - la portada.
2. **Diseño y problema (4–9):**
   - el diseño de la investigación;
   - el caso de la carta robada, que introduce los tres problemas;
   - un resumen de problemas, propuestas e hipótesis;
   - Top-Down y Bottom-Up;
   - los tres problemas a fondo, tal como los plantea Introduction.tex;
   - las propuestas, enfrentadas una a una con los problemas.
3. **Modelo (10–14):**
   - Stagecraft, construido pieza a pieza. La cadena del discurso es Narrador → Crítico →
     Reescritor → Historia.
   - El plan como grafo. La validación se explica con palabras, sin la ecuación σ.
   - Quién ve qué.
   - El director y el narrador.
   - Los paquetes de Python.
4. **Evaluación y resultados (15–19):**
   - La evaluación en tres pasos y el juez: Bradley-Terry sobre los rasgos, scikit-learn, SciPy y
     SQLite.
   - Los experimentos, en tres gráficas: corpus, coste y juez.
   - Las hipótesis.
   - Las conclusiones.
   - El cierre.
5. **Oponencia (P1–P4):** una diapositiva por pregunta de `Oponencia.md`. Muestran la pregunta
   resumida y el resto queda libre para rellenar. El texto completo está en las notas.
6. **Respaldo (R1–R10):** R1–R9 como antes. R10 es «El misterio del faro», la ejecución real, que
   ya no está en la charla y sirve para responder a P3.

## Alcance

- Todas las cifras salen de la tesis tal como está en el repositorio (`redaccion/tesis/`).
- La presentación no incluye porcentajes de preferencia, ranking humano ni desglose del juez, porque
  la tesis no los documenta.
- **El caso de Holmes** (el mayordomo, la doncella y la carta escondida en el reloj) es un ejemplo
  didáctico y está marcado así. No es una trama de Doyle ni una historia del corpus.
  - Doyle, Holmes y Watson son una analogía: el autor y director, los actores y el narrador.
  - El único hecho real de la diapositiva 5 es que la primera ejecución real le dio al detective la
    solución de partida (Generator.tex).
- **La cadena Narrador → Crítico → Reescritor se comprobó en el código**
  (`packages/stagecraft/src/asg_stagecraft/stage/narration_stage.py`):
  - El crítico es el revisor de Generator.tex §2.5: cita el turno de cada hallazgo y solo bloquea
    lo grave.
  - El reescritor es el narrador, que vuelve a escribir el capítulo con esas notas
    (`NARRATION_ATTEMPTS = 2`).
  - El «editor por fragmentos» es otro mecanismo, opcional y apagado (R9). No aparece en el
    diagrama.
- **R10 usa la ejecución de referencia de la obra 03**
  (`Stories/Stagecraft/20261028-192554-el-misterio-del-faro`, versión 7.22). La carpeta `Stories/`
  no está bajo Git.

## Comprobado (6 de diciembre)

- En las 33 diapositivas coincide el número de efectos «al hacer clic» con el de marcas `[clic]`, y
  todas tienen transición Morph.
- El guion hablado de la charla suma 1.700 palabras. La estimación conservadora del script da
  13:40.
- Se revisaron las imágenes exportadas para buscar desbordes y solapamientos. Hubo que corregir
  tres textos que se partían, en las diapositivas 11, 12 y 15.
- La guía no tiene números de diapositiva en 0 ni menciones a One Piece ni a Vera.

## Pendiente: lo tiene que hacer Josue

1. Rellenar las diapositivas P1–P4 y sus respuestas en la guía.
2. Completar el hueco rojo de la guía: por qué no se siguió el protocolo de 12 lectores.
3. Recorrer la presentación en modo presentación. Las animaciones y Morph se comprobaron en el
   archivo, pero nadie las ha visto reproducirse.
4. Ensayar en voz alta con cronómetro. El tiempo real no se ha medido.
5. Probar en el equipo y el proyector de la defensa. La sala necesita:
   - PowerPoint 2019 o 365, para Morph;
   - un proyector con brillo suficiente para el fondo oscuro.
