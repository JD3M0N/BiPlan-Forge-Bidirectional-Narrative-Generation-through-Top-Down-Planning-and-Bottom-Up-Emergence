# Defensa de tesis

Materiales preparados el 28 de noviembre de 2026 para una exposición de menos de 15 minutos.

- `defensa.pptx`: 19 diapositivas 16:9 y 5 de respaldo (R1–R5, diapositivas 20–24), con animaciones
  y transiciones Morph. Las formas son nativas y editables. Las notas del orador traen el guion, los
  `[clic]`, la ventana de tiempo y la fuente de cada cifra en la tesis.
- `defensa.pdf`: copia sin animaciones para proyectar si falta PowerPoint.
- `guia-exposicion.docx` y `guia-exposicion.pdf`: incluyen el uso de la presentación, el mapa de
  tiempos con puntos de control, los recortes si vas tarde, el guion completo, 22 preguntas
  probables del tribunal y una lista de ensayo. Una respuesta tiene un hueco marcado en rojo para que
  lo completes: por qué el estudio no siguió el protocolo diseñado. La tesis no da el motivo.
- `vista-general.png`: todas las diapositivas en una imagen.
- `fuente/`: scripts que regeneran todo con PowerPoint y Word por COM. Primero se ejecuta
  `construir-presentacion.ps1` y después `construir-guia.ps1`. El guion vive en las llamadas
  `Notes` del primer script, y la guía lo toma de ahí.

## Alcance

Todas las cifras salen de la tesis tal como está en el repositorio (`redaccion/tesis/`, revisión del
2026-11-07). La presentación no incluye porcentajes de preferencia, ranking humano ni desglose del
juez, porque la tesis no los documenta. Vera, Leo e Iris son un ejemplo didáctico y van marcados como
tal. El único hecho real de la diapositiva 2 es que la primera ejecución real le dio al detective la
solución de partida (Generator.tex).

## Comprobado

- En cada diapositiva coincide el número de efectos «al hacer clic» con el número de marcas `[clic]`.
- Las 24 diapositivas tienen transición Morph.
- Se revisaron una a una las imágenes exportadas para detectar desbordes y solapamientos.
- El guion hablado suma 1.703 palabras, unos 13–14 minutos a ritmo de exposición.

## Pendiente: lo tiene que hacer Josue

1. Recorrer la presentación en modo presentación. Las animaciones y Morph se comprobaron en el
   archivo, pero nadie las ha visto reproducirse.
2. Ensayar en voz alta con cronómetro. El tiempo real no se ha medido.
3. Probar en el equipo y el proyector de la defensa. La sala necesita PowerPoint 2019 o 365 para Morph
   y un proyector con brillo suficiente para el fondo oscuro.
