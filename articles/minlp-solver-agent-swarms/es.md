---
layout: post
title: "Cuando los enjambres de agentes construyen solucionadores de optimización"
description: "Enjambres de agentes de IA descubrieron, derivaron e implementaron nueva matemática dentro de dos solucionadores de optimización de código abierto, SCIP y Discopt"
author: "Sergey Gusev y David E. Bernal Neira"
image: assets/images/minlp-solver-agent-swarms/cover-es.webp
social_image: /assets/images/minlp-solver-agent-swarms/cover-es.png
social_image_alt: "Portada de SECQUOIA para «Cuando los enjambres de agentes construyen solucionadores de optimización»: nodos de agentes coordinados alimentan matemática estructurada en un ciclo de verificación para solucionadores."
methodology_image_alt: "Proponer, filtrar y derivar. Implementar y revisar entre modelos. Evaluar y decidir."
social_image_width: 1200
social_image_height: 630
date: 2026-12-09 08:00:00 -0500
permalink: /es/minlp-solver-agent-swarms/
lang: es
translation_key: minlp-solver-agent-swarms
---

<link rel="stylesheet" href="{{ '/assets/css/ai-agents-research.css' | relative_url }}">
<script id="MathJax-script" async src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js"></script>
<script defer src="{{ '/assets/js/reference-previews.js' | relative_url }}"></script>

*Enjambres de agentes de IA descubrieron, derivaron e implementaron nueva matemática dentro de dos solucionadores de optimización de código abierto, SCIP y Discopt*

**Sergey Gusev y David E. Bernal Neira** · Purdue University · Diciembre de 2026

<p class="article-cover">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/cover-es.png' | relative_url }}" aria-label="Abrir la portada en tamaño completo" title="Abrir la portada en tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/cover-es.webp' | relative_url }}" alt="{{ page.social_image_alt | escape }}" width="1200" height="630" decoding="async">
  </a>
</p>

[Por qué los solucionadores MINLP](#why-minlp-solvers) · [El protocolo](#the-protocol) · [Resultados en MINLPLib](#minlplib-results) · [Qué construyó el enjambre](#inside-one-discovery) · [Seguimiento en QOBLIB](#from-loop-to-qoblib) · [Límites](#limits) · [Referencias](#references)

Hace dos meses mostramos que grupos de agentes de IA disponibles comercialmente, a los que llamamos enjambres, podían producir material para 45 posibles artículos en unas pocas semanas ([*Los agentes de IA ya pueden investigar. ¿Y ahora qué?*]({{ '/es/ai-agents-can-already-do-research/' | relative_url }}) [[2]](#ref-gusev2026swarms)).
Redactar artículos se volvió barato, mientras que revisarlos siguió siendo costoso.
Aquel experimento dejó abierta una pregunta práctica.
Los artículos y la teoría aislada rara vez llegan por sí solos a quienes resuelven problemas reales.
Las herramientas computacionales útiles sí.
¿Pueden los agentes de IA ayudar a construir herramientas confiables que otros realmente usen?

Así que les dimos a los enjambres una tarea más exigente: mejorar solucionadores o *solvers* generales de optimización.
Un solucionador de optimización es un programa computacional que toma un modelo matemático de una decisión (como qué bombas encender, en qué activos invertir o cómo programar una liga deportiva) y devuelve la mejor respuesta válida que encuentra.
También puede entregar una garantía matemática de cuán cerca está esa respuesta de la mejor posible.
Nos centramos en la programación mixta entera no lineal (MINLP, según sus siglas en inglés), modelos que mezclan decisiones discretas (de sí o no, o números enteros) con ecuaciones no lineales que describen costos o leyes físicas.
Dentro de un solucionador así, una sola regla matemática defectuosa o un error de redondeo puede hacer que el programa certifique una respuesta incorrecta como óptima.

Nuestro nuevo manuscrito en **arXiv** (`[PLACEHOLDER: arXiv URL]`), *Automated research on the mathematics and algorithms of MINLP solvers with agent swarms* [[1]](#ref-gusev2026minlp), documenta una campaña de menos de dos meses y menos de 2.000 dólares al mes en suscripciones combinadas de Claude y OpenAI.
Los enjambres propusieron ideas matemáticas, escribieron pruebas y argumentos de seguridad numérica, y programaron cada método en dos solucionadores MINLP de código abierto: [SCIP](https://www.scipopt.org/) [[4]](#ref-hojny2025scip) y [Discopt](https://github.com/jkitchin/discopt) [[5]](#ref-kitchin2026discopt).
Cada cambio se probó luego en los 1.609 problemas distintos, o modelos, de la biblioteca pública estándar de referencia del campo, [MINLPLib](https://www.minlplib.org/) [[3]](#ref-bussieck2003minlplib).
De los **56 temas matemáticos** que llegaron a pruebas completas, **34 funciones** quedaron activas por defecto en SCIP y **37** en Discopt.
Con un límite de 10 minutos sobre los 1.609 modelos, el SCIP mejorado **soluciona** (cierra la brecha de optimalidad para certificar el óptimo global, o demuestra que no existe ninguna solución válida) **97** modelos que el original dejaba inconclusos, reduciendo el tiempo promedio en cerca de 26%.
Discopt mejorado soluciona **134** modelos que el original dejaba inconclusos, reduciendo el tiempo promedio en cerca de 29%.
Ninguno introduce un solo resultado erróneo nuevo ni una solución inválida.

**Esto no es ajuste de parámetros ni afinación heurística sobre una biblioteca de pruebas.**
Cada función integrada aporta matemática que ese solucionador antes no tenía (una cota más ajustada, una desigualdad válida, una reformulación o un algoritmo exacto), es activada únicamente por las ecuaciones del modelo y nunca por su nombre.
A diferencia del proyecto reciente de [revisión de la tesis de David](https://bernalde.github.io/thesis_ai_remake/) [[16]](#ref-bernal2021thesis) y partes de nuestro estudio previo con enjambres [[2]](#ref-gusev2026swarms), donde las demostraciones se verificaron por computador en [Lean](https://lean-lang.org/), aquí las pruebas están escritas en lenguaje matemático ordinario y revisadas entre varios modelos de IA.

Al final de esta entrada compartimos también un breve seguimiento independiente sobre [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[6]](#ref-koch2025qoblib), «El Decatlón Intratable» de problemas combinatorios difíciles para solucionadores clásicos y cuánticos que ayudamos a construir.
Allí, métodos exactos afines resolvieron decenas de problemas previamente abiertos con aplicaciones en portafolios de inversión y grafos (problemas para los que ningún solucionador había certificado aún una respuesta óptima).

<h2 class="unnumbered" id="why-minlp-solvers">Por qué los solucionadores MINLP generales son una prueba exigente</h2>

MINLP está en el centro del trabajo de SECQUOIA y fue el tema de [la tesis doctoral de David](https://bernalde.github.io/thesis_ai_remake/) [[16]](#ref-bernal2021thesis).
SCIP y Discopt son solucionadores **generales**: aceptan cualquier modelo MINLP escrito en un lenguaje estándar de modelado, sin importar el área de aplicación y sin programarse a medida para un solo problema.

Mientras busca, un solucionador general mantiene dos números.
El **valor primal** es la función objetivo de la mejor decisión válida encontrada hasta ese momento.
La **cota dual** es un límite matemático que garantiza que ninguna decisión válida puede mejorar cierto valor en términos de su objetivo.
Cuando ambos números coinciden dentro de las tolerancias por defecto del solucionador (cerrando la brecha de optimalidad), el solucionador certifica la optimalidad global.
Cuando un solucionador cierra esa brecha o demuestra que no existe ninguna decisión válida (infactibilidad), decimos que el modelo quedó **solucionado**.

Para ajustar la cota dual, los solucionadores añaden **cortes**: desigualdades adicionales que recortan regiones del espacio de búsqueda sin eliminar nunca el óptimo verdadero.
Esa garantía no deja margen para atajos y convierte a los solucionadores en una prueba más dura que dos usos habituales de la IA en investigación: evolucionar código heurístico y escribir demostraciones aisladas.
La búsqueda automática de código evaluada por una métrica promedio puede conservar un truco heurístico que falla en un caso extremo si el promedio mejora.
Una demostración matemática escrita solo en papel nunca tiene que sobrevivir al redondeo de punto flotante ni integrarse con seguridad en una base de código grande.
Dentro de un solucionador general, ambas exigencias pueden estar en tensión: un solo corte inválido o un error de redondeo puede recortar el óptimo verdadero y certificar una respuesta incorrecta.

Por eso, cada función añadida al solucionador tiene tres requisitos:

- **Reconocimiento automático de estructura:** inspeccionar solo ecuaciones algebraicas originales, nunca nombres de modelos ni etiquetas de familia.
- **Seguridad numérica:** preservar la validez matemática para todo punto aceptado dentro de las tolerancias numéricas del solucionador.
- **Sobrecarga acotada:** evitar ralentizar los modelos que carecen de la estructura aplicable.

La investigación tradicional en solucionadores MINLP avanza una estructura, demostración, implementación y artículo a la vez.
Conocemos ese ritmo por nuestro trabajo construyendo [MindtPy](https://github.com/Pyomo/pyomo/tree/main/pyomo/contrib/mindtpy) [[9]](#ref-bernal2018mindtpy), desarrollando métodos de aproximación externa regularizada [[10]](#ref-kronqvist2020regularization), [[11]](#ref-bernal2022regularizations) y revisando 50 años del área [[12]](#ref-kronqvist2026fifty).
Aquí probamos si enjambres de agentes bajo un solo protocolo de ingeniería pueden ejecutar ese ciclo completo en decenas de estructuras y dos solucionadores independientes.

<h2 class="unnumbered" id="the-protocol">El protocolo y el enjambre</h2>

Cada **tema** empareja un resultado matemático para una clase de modelos MINLP con un método del solucionador.
Implementar ese tema detrás de una opción de activación (un *switch* que puede encenderse o apagarse) en un solucionador es una **función** ([Figura 1](#research-setup)).

<figure id="research-setup" class="research-setup">
  <a class="research-diagram" href="{{ '/assets/images/minlp-solver-agent-swarms/methodology-es.png' | relative_url }}" aria-label="Abrir el diagrama de metodología en tamaño completo" title="Abrir el diagrama de metodología en tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/methodology-es.webp' | relative_url }}" alt="{{ page.methodology_image_alt | escape }}" width="1200" height="630" loading="lazy" decoding="async">
  </a>
  <ol class="research-steps">
    <li>
      <span class="step-number" aria-hidden="true">01</span>
      <h3>Proponer, filtrar y derivar.</h3>
      <p>Generar ideas matemáticas, filtrarlas según modelos lentos o inconclusos de MINLPLib y redactar demostraciones con argumentos de seguridad numérica.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">02</span>
      <h3>Implementar y revisar entre modelos.</h3>
      <p>Programar cada función detrás de una opción activable en SCIP y Discopt, comprobar que al apagarla nada cambia y revisar demostraciones y código entre modelos.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">03</span>
      <h3>Evaluar y decidir.</h3>
      <p>Ejecutar pruebas pareadas en 1.609 modelos de MINLPLib con verificación independiente de soluciones, exigir cero nuevos errores y decidir si activar, apagar o descartar.</p>
    </li>
  </ol>
  <figcaption><strong>Figura 1.</strong> Ciclo de vida de un tema en tres etapas, adaptado de la Figura 1 del manuscrito. Las ideas con muy pocos modelos aplicables lentos se difieren o registran en el Suplemento B; las listas vacías salen como no incorporadas; la matemática inválida se retira.</figcaption>
</figure>

Los agentes se coordinaron dentro de [T3 Code](https://github.com/pingdotgg/t3code), un entorno para orquestar múltiples agentes de programación, usando modelos Anthropic Claude y OpenAI GPT (las versiones exactas figuran en el manuscrito).
Ninguna sesión aprobó sus propias demostraciones, su código ni sus decisiones límite.
Agentes nuevos volvieron a derivar desde cero las pruebas, los argumentos de seguridad numérica y las búsquedas bibliográficas de cada tema filtrado, y agentes de una familia de modelos distinta revisaron las demostraciones antes de programar y el código antes de medirlo.

Las funciones entran detrás de opciones activables en nuestras propias copias de trabajo (llamadas **bifurcaciones** o *forks*) de [SCIP](https://www.scipopt.org/) (un solucionador maduro en C, `[PLACEHOLDER: scip-dev URL]`) y [Discopt](https://github.com/jkitchin/discopt) (un solucionador más reciente en Python con núcleo en Rust, `[PLACEHOLDER: discopt-dev URL]`).
Estamos trabajando junto con los equipos desarrolladores de ambos solucionadores para contribuir estos avances a las versiones principales.
Antes de cualquier medición, pruebas locales confirman que apagar la función reproduce de manera idéntica el solucionador original.
Cada función también inspecciona el álgebra de antemano para declarar sus **modelos aplicables** (aquellos que presentan esa estructura), y quedan prohibidos los ajustes heurísticos sin demostración matemática.

Para evaluar cada función, corrimos la versión base sin cambios y la versión candidata espalda con espalda en los 1.609 modelos de MINLPLib (en formato estándar AMPL) con límites de 1 y 10 minutos en un servidor Linux de 96 CPU en Purdue.
Agradecemos a [Can Li](https://canli1.github.io/) por compartir esta máquina, llamada **Dantzig** en honor a [George Dantzig](https://en.wikipedia.org/wiki/George_Dantzig), inventor del método símplex que vive dentro de los solucionadores modernos y famoso por resolver dos problemas abiertos en un pizarrón tras confundirlos con una tarea.

Comparar la versión base consigo misma midió el ruido normal de tiempo e identificó los modelos **inestables**, es decir, instancias cuyo resultado cambia entre corridas idénticas o queda justo en el límite de tiempo.
Al terminar las corridas cronometradas, un verificador independiente comprueba cada solución devuelta con 17 dígitos significativos directamente sobre el archivo original del modelo.
Esto coincide con el estándar de verificación independiente de [GAMS/Examiner](https://www.gams.com/latest/docs/S_EXAMINER.html) [[13]](#ref-gamsexaminer) esperado cuando los investigadores envían nuevas soluciones candidatas a MINLPLib.

Nuestra división del trabajo sigue la postura que defendimos en nuestra [entrada de septiembre]({{ '/es/ai-agents-can-already-do-research/' | relative_url }}): las afirmaciones científicas deben sostenerse en verificaciones transparentes y artefactos abiertos.
Los agentes generaron las derivaciones, el código, los análisis y los Suplementos A y B bajo el protocolo.
Nosotros construimos y revisamos el protocolo, dirigimos la campaña, revisamos los **83 reportes de errores** abiertos en [SCIP](https://github.com/scipopt/scip/issues?q=is%3Aissue+author%3Asergey-gusev94) y [Discopt](https://github.com/jkitchin/discopt/issues?q=is%3Aissue+author%3Asergey-gusev94), y editamos el artículo.
También publicamos abiertamente cada demostración, opción activable y registro con su estado de verificación para que cualquiera pueda inspeccionar y aprovechar estas mejoras.

<h2 class="unnumbered" id="minlplib-results">Qué regresó de MINLPLib</h2>

Entre muchos candidatos filtrados, **56 temas** llegaron a decisiones completas (52 evaluados en SCIP y 55 en Discopt).
Cada función terminó en uno de tres estados: **activa por defecto**, **apagada por defecto** (conservada en nuestro solucionador modificado detrás de una opción activable) o **no incorporada**.
Bajo este criterio, **40 temas** quedaron activos por defecto en al menos un solucionador (**34** en SCIP y **37** en Discopt), y **cero** fueron retirados por matemática inválida.
Otros **27 resultados teóricos con demostraciones revisadas por agentes** (aún sin implementar en un solucionador) figuran en el Suplemento B, junto con 1.099 páginas de demostraciones, decisiones y registros en el Suplemento A (`[PLACEHOLDER: minlp-bench repo URL]`).

Las revisiones bibliográficas entre modelos clasificaron los 56 temas medidos en **12** resultados nuevos (10 activos por defecto en al menos un solucionador), **15** extensiones o nuevas combinaciones y **29** métodos conocidos (incluidos 3 aplicados a una nueva clase de modelos).
Entre los 56 temas, solo **2** ya se ejecutaban automáticamente en otro solucionador general ([Figura 2](#topics-distribution)).

<figure id="topics-distribution" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-es.png' | relative_url }}" aria-label="Abrir el gráfico de distribución de temas en tamaño completo" title="Abrir el gráfico de distribución de temas en tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-es.webp' | relative_url }}" alt="Gráficos de barras horizontales apiladas de los 56 temas medidos por mecanismo principal y nivel de novedad, coloreados por resultado. Los algoritmos exactos especializados representan 27 temas y los resultados nuevos representan 12." width="1600" height="840" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 2.</strong> Los 56 temas medidos por mecanismo del solucionador (izquierda) y etiqueta de novedad (derecha), apilados por resultado combinado (SCIP: 34 activos, 5 apagados, 13 no incorporados; Discopt: 37 activos, 0 apagados, 18 no incorporados). Reconstruida a partir de la Tabla 7 y la Figura 2 del manuscrito (+27 resultados teóricos no medidos en el Suplemento B).</figcaption>
</figure>

En la comparación pareada de 10 minutos sobre los 1.609 modelos, ambas versiones finales solucionan sustancialmente más modelos sin añadir un solo nuevo resultado erróneo ni fallo (Tabla 1).
De hecho, en las corridas combinadas de 1 minuto sobre las mismas versiones finales (Suplemento A, Sección 3.3), ambos solucionadores mejorados ya solucionan más modelos que sus versiones base en 10 minutos.
`SCIP-final` soluciona **918** modelos en 1 minuto (frente a **800** de `SCIP-base` en 1 minuto, superando sus **894** en 10 minutos), y `Discopt-final` soluciona **743** (frente a **601** en 1 minuto, superando sus **662** en 10 minutos).
Para comparar la velocidad global sin que unas pocas corridas muy largas o instantáneas dominen el promedio, las evaluaciones de solucionadores reportan una **fracción de media geométrica desplazada**, donde valores menores que 1 indican mayor rapidez.
A los 10 minutos, `SCIP-final` alcanza una fracción de **0,739** (cerca de 26% menos tiempo) y `Discopt-final` alcanza **0,708** (cerca de 29% menos tiempo).
Muchas corridas inconclusas encuentran igualmente una solución factible válida antes de cumplirse los 10 minutos; lo que más tiempo exige es cerrar la brecha de optimalidad.
En los 1.609 modelos, `SCIP-final` devuelve una solución factible que supera el verificador independiente en **1.477** modelos (frente a 1.476 en `SCIP-base`, más 3 casos marginales heredados sin cambios) y `Discopt-final` en **1.322** (frente a 1.310 en `Discopt-base`), con cero fallos de verificación en ambas compilaciones.

<div class="table-wrapper" role="region" aria-label="Comparación final de 600 segundos en MINLPLib" tabindex="0">
<table>
  <caption><strong>Tabla 1.</strong> Comparación final de 10 minutos (600 s) en los 1.609 modelos de MINLPLib (Tablas 1 y 6 del manuscrito). <em>Solucionados</em> cuenta modelos demostrados infactibles o resueltos hasta la brecha de optimalidad por defecto de cada solucionador (0 en SCIP dentro de su tolerancia numérica de \(10^{-9}\); \(10^{-4}\) relativa o \(10^{-6}\) absoluta en Discopt), divididos entre los verificados frente a una referencia de MINLPLib (<em>verif.</em>) y los que carecen de referencia en MINLPLib (<em>no verif.</em>). Los conteos de <em>Erróneo / Error</em> se heredan sin cambios de las versiones base. <em>Pérdidas claras</em> cuenta modelos estables que la base solucionaba y se perdieron o ralentizaron al menos 2× y 5 s; <code>Discopt-final</code> soluciona 795 frente a 662 (neto +133) porque añade 134 nuevos solucionados y deja 1 modelo base límite fuera del umbral de pérdida clara. La fracción de tiempo usa media geométrica desplazada de 10 s (menor que 1 es más rápido).</caption>
  <thead>
    <tr>
      <th scope="col">Versión</th>
      <th scope="col">Solucionados (verif. / no verif.)</th>
      <th scope="col">Inconclusos</th>
      <th scope="col">Erróneo / Error</th>
      <th scope="col">Nuevos solucionados</th>
      <th scope="col">Pérdidas claras</th>
      <th scope="col">Fracción de tiempo (todos / no aplicables)</th>
    </tr>
  </thead>
  <tbody>
    <tr>
      <td><code>SCIP-base</code></td>
      <td>894 (892 / 2)</td>
      <td>704</td>
      <td>4 / 7</td>
      <td>–</td>
      <td>–</td>
      <td>–</td>
    </tr>
    <tr>
      <td><strong><code>SCIP-final</code></strong></td>
      <td><strong>991</strong> (985 / 6)</td>
      <td>607</td>
      <td>4 / 7</td>
      <td><strong>97</strong></td>
      <td>0</td>
      <td><strong>0,739</strong> / 1,002</td>
    </tr>
    <tr>
      <td><code>Discopt-base</code></td>
      <td>662 (661 / 1)</td>
      <td>946</td>
      <td>1 / 0</td>
      <td>–</td>
      <td>–</td>
      <td>–</td>
    </tr>
    <tr>
      <td><strong><code>Discopt-final</code></strong></td>
      <td><strong>795</strong> (790 / 5)</td>
      <td>813</td>
      <td>1 / 0</td>
      <td><strong>134</strong></td>
      <td>0</td>
      <td><strong>0,708</strong> / 1,000</td>
    </tr>
  </tbody>
</table>
</div>

Ambos solucionadores mejorados se mantienen por delante de sus versiones base para todo presupuesto de tiempo por encima de 1 segundo ([Figura 3](#minlplib-cactus)).
Los tiempos por modelo muestran que las aceleraciones se concentran en los modelos aplicables, mientras que los modelos no aplicables permanecen sobre la diagonal con fracciones de **1,002** en SCIP y **1,000** en Discopt ([Figura 4](#minlplib-scatter)).
En términos sencillos, 1,000 significa cero ralentización y 1,002 es una diferencia de 0,2%, bien dentro del ruido normal de medición, lo que confirma que la detección automática de estructuras casi no añade sobrecarga cuando la estructura no aparece.

<figure id="minlplib-cactus" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus.png' | relative_url }}" aria-label="Abrir los gráficos de progreso de 600 segundos en tamaño completo" title="Abrir los gráficos de progreso de 600 segundos en tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus.webp' | relative_url }}" alt="Dos gráficos de progreso temporal con límite de 600 segundos sobre 1.609 instancias de MINLPLib. SCIP-final soluciona 991 instancias frente a 894 de SCIP-base; Discopt-final soluciona 795 frente a 662 de Discopt-base." width="1695" height="595" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 3.</strong> Modelos de MINLPLib solucionados según el tiempo de reloj \(t\) (escala logarítmica, límite de 600 s). Reproducida de la Figura 3 del manuscrito.</figcaption>
</figure>

<figure id="minlplib-scatter" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-scatter.png' | relative_url }}" aria-label="Abrir los gráficos de dispersión de 600 segundos en tamaño completo" title="Abrir los gráficos de dispersión de 600 segundos en tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-scatter.webp' | relative_url }}" alt="Dos gráficos de dispersión log-log de tiempos de 600 segundos por instancia para SCIP-final frente a SCIP-base y Discopt-final frente a Discopt-base. Los marcadores rellenos aplicables caen debajo de la diagonal y añaden 97 y 134 nuevos solucionados en el margen derecho, mientras los marcadores huecos no aplicables permanecen cerca de la diagonal." width="1695" height="1000" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 4.</strong> Tiempos por instancia a 600 s (acotados inferiormente en 1 s; la banda sombreada marca un factor de dos). Marcadores rellenos: modelos aplicables; huecos: otros modelos; triángulos al margen: nuevos solucionados (97 en SCIP, 134 en Discopt). Reproducida de la Figura 4 del manuscrito.</figcaption>
</figure>

Detrás de las cifras principales destacan tres patrones:

- **Concentración por familias:** Los nuevos modelos solucionados abarcan 21 familias en `SCIP-final` y 27 en `Discopt-final`. Las mejoras son amplias, aunque tres familias estructuradas (`squfl`, `autocorr` y `sssd`, juntas el 6% de MINLPLib) aportan el **40%** de los nuevos solucionados en SCIP y el **34%** en Discopt.
- **Cotas duales y brechas abiertas en MINLPLib:** En los modelos que siguen inconclusos a los 10 minutos, las cotas duales mejoran con mucha más frecuencia de la que empeoran (**153 frente a 87** en SCIP; **286 frente a 49** en Discopt). Ambas versiones por defecto también certifican la optimalidad en **10** modelos que aún reportaban brechas abiertas en MINLPLib (donde la mejor solución conocida y la cota aún no coincidían) y certifican **5** modelos no resueltos como infactibles. Dos óptimos recién certificados mejoran estrictamente el mejor valor listado en MINLPLib: `tls12` (`93,8` frente a `96,8`, confirmado en aritmética racional exacta) y `sonet25v6` (`-30.820` frente a `-30.660`, añadiendo el certificado de optimalidad a una solución ya listada en QPLIB [[7]](#ref-furini2019qplib)). En `sporttournament40`, `42` y `44` (más un undécimo modelo abierto, `sporttournament46`, resuelto por SCIP con una opción apagada por defecto), el banco QUBO-QPLIB de Mittelmann [[8]](#ref-mittelmann2026qubo) ya lista certificados de solucionadores especializados, de modo que nuestra contribución consiste en cerrar esas brechas con solucionadores generales.
- **Dependencia de la arquitectura:** Entre **51** temas evaluados en ambos solucionadores, SCIP y Discopt llegaron a **9** decisiones de incorporación distintas. Auditar por qué la misma matemática se comportaba diferente en dos arquitecturas reveló errores de implementación en ambas bifurcaciones.

<h2 class="unnumbered" id="inside-one-discovery">Qué construyó el enjambre</h2>

Tomemos la **optimización booleana exacta** (Suplemento A, Capítulo 38), uno de los 12 resultados matemáticos nuevos y hoy activa por defecto en ambos solucionadores.
Si siguen a SECQUOIA, saben que somos grandes entusiastas de la optimización cuadrática binaria sin restricciones (QUBO, por sus siglas en inglés), es decir, minimizar un costo cuadrático sobre variables binarias sin restricciones adicionales, desde construir [QUBO.jl](https://github.com/JuliaQUBO/QUBO.jl) [[14]](#ref-xavier2026qubojl) hasta evaluar instancias difíciles.
En MINLPLib, los modelos `sporttournament` programan una liga todos contra todos para \(n\) equipos de modo que la menor cantidad posible juegue dos partidos seguidos de local o de visitante (llamados **quiebres**).
Formulado como un problema de corte máximo hace más de dos décadas por Elf, Jünger y Rinaldi [[15]](#ref-elf2003breaks), el modelo usa \(N = n(n - 1)/2\) variables binarias (\(N = 946\) y \(2^{946}\) calendarios posibles en `sporttournament44`).

La función nunca lee nombres de modelos.
Solo inspecciona qué pares de variables binarias se multiplican entre sí.
Si las variables se organizan en capas consecutivas donde las aristas unen únicamente capas adyacentes y cada variable toca a lo sumo dos vecinas por capa adyacente, esos enlaces forman caminos y ciclos.
El solucionador puede entonces optimizar capa por capa (programación dinámica) con una frontera de a lo sumo \(n/2 + 1\) variables, y una simetría global de intercambio local/visitante reduce la tabla a la mitad, hasta a lo sumo \(2^{n/2}\) estados.
En `sporttournament44`, la búsqueda se contrae de \(2^{946}\) combinaciones (muchísimo más que los aproximadamente \(10^{80}\) átomos del universo observable) a a lo sumo \(2^{22}\) (unos cuatro millones de estados) y devuelve un óptimo global antes siquiera de iniciar la búsqueda en árbol en `SCIP-final` (110,8 s) y `Discopt-final` (115,7 s).

Los 56 temas van mucho más allá de los QUBO.
Tomemos un problema cercano a la ingeniería química: las redes de bombeo de agua con velocidad variable (`waterno2`, Capítulo 8).
Como las ecuaciones cúbicas de potencia y cuadráticas de altura de presión escalan juntas, bombear contra una altura positiva exige una potencia al menos proporcional al caudal por la altura (\(P \ge k q H\)), lo que produce pisos lineales de flujo y cortes convexos más ajustados.
Otras funciones de alto impacto abordan asignación de instalaciones (`squfl`, Capítulo 7) y colas de servicio compartido (`sssd`, Capítulo 47).

Nuestro método también mantiene fuera de la versión por defecto resultados matemáticamente válidos cuando no tienen rendimiento en la práctica.
Los agentes derivaron nuevas desigualdades válidas (cortes copositivos para una estructura cuadrática en estrella acotada, Capítulo 21, etiquetada como resultado nuevo) que ajustaron las cotas iniciales de la raíz en pruebas aisladas.
Aun así, la función quedó **no incorporada** en Discopt porque la versión base ya solucionaba rápido todos los modelos coincidentes.
Del mismo modo, una regla exacta de ajuste de raíces enteras (Capítulo 14) no coincidió con ningún modelo de MINLPLib y permaneció **no incorporada**.

<h2 class="unnumbered" id="from-loop-to-qoblib">Seguimiento: llevando estas técnicas a QOBLIB</h2>

De manera independiente a nuestro manuscrito principal en **arXiv** (`[PLACEHOLDER: arXiv URL]`) [[1]](#ref-gusev2026minlp), aplicamos el mismo estilo de programación dinámica exacta específica de estructura y relajaciones iterativas de programación lineal a [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[6]](#ref-koch2025qoblib).
Enviamos esos resultados en dos pull requests complementarios (`[PLACEHOLDER: QOBLIB PR #1 URL]`, `[PLACEHOLDER: QOBLIB PR #2 URL]`; código en `[PLACEHOLDER: SECQUOIA/qubo-dp-qoblib URL]`).

En los QUBO de portafolios multiperiodo de QOBLIB (`06-portfolio`), la simetría entre copias binarias intercambiables colapsa cada modelo en conteos enteros exactos de activos, mientras una cota espectral descarta asignaciones infactibles con un amplio margen de seguridad.
La programación dinámica exacta resuelve los **64 de 64** modelos de diez activos en **1,97 s en conjunto**, cerrando las **38** corridas que expiraban tras una hora en una referencia archivada de un solucionador comercial.
Para portafolios mayores, una reformulación lineal convexificada resuelta con el solucionador abierto [HiGHS](https://highs.dev/) eleva los óptimos certificados en el PR #1 de 42 a **88 de 128** (mejorando todas las 48 cotas duales abiertas de 50 activos).
En el PR #2, también certifica **8 de 8** óptimos recién resueltos de 200 activos.
En paralelo, en problemas de conjunto independiente máximo en grafos (`07-independentset`), la programación dinámica exacta resuelve **30 de 50** grafos sin ramificación y acotación (*branch-and-bound*).
En grafos abiertos más grandes, una relajación de programación lineal reforzada con cortes de cliques y ciclos impares, verificada en aritmética entera exacta de 64 bits, mejora las cotas duales archivadas de 2 horas en cuatro grafos grandes ([Figura 5](#qoblib-spotlight)).

<figure id="qoblib-spotlight" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-es.png' | relative_url }}" aria-label="Abrir el gráfico de seguimiento en QOBLIB en tamaño completo" title="Abrir el gráfico de seguimiento en QOBLIB en tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-es.webp' | relative_url }}" alt="Gráfico de seguimiento en QOBLIB en dos paneles. Izquierda: óptimos certificados en 06-portfolio subiendo de 42 de 128 en la referencia archivada de 1 hora a 88 de 128 en PR #1, más 8 de 8 óptimos nuevos de 200 activos l=1e-6 en PR #2. Derecha: cotas superiores exactas int64 del LP maestro mejorando las cotas archivadas de 2 horas en frb100-40, keller6, C4000-5 y sorrell7." width="1600" height="880" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 5.</strong> Seguimiento independiente en QOBLIB. Izquierda: óptimos certificados en <code>06-portfolio</code> (PR #1 y PR #2) frente a la referencia archivada de 1 hora y un envío previo de portafolios en QOBLIB (PR #105). Derecha: cotas superiores exactas de 64 bits (<code>int64</code>) del LP maestro en cuatro grafos abiertos de <code>07-independentset</code> frente a las cotas archivadas de 2 horas (hardware separado; las razones entre máquinas son nominales). Los 382 archivos <code>.sol</code> enviados pasan los verificadores Rust de QOBLIB con 0 errores (política de IA: <code>assisted</code>, auditada por los autores). Un manuscrito independiente próximo (<code>[PLACEHOLDER: QUBO preprocessing preprint URL]</code>) estudia combinar <code>QUBOPreprocessing.jl</code> con programación dinámica exacta.</figcaption>
</figure>

<h2 class="unnumbered" id="limits">Límites y qué sigue siendo difícil</h2>

1. **No hay un conjunto de prueba reservado en MINLPLib:** Detectar estructuras únicamente a partir de las ecuaciones y verificar que los modelos no aplicables no se ralentizan protegen contra el ajuste de parámetros a casos específicos. Aun así, los 1.609 modelos de MINLPLib se usaron para filtrado, decisiones de incorporación y evaluación final, sin un conjunto separado de prueba ni una comparación controlada frente a un solo agente trabajando aislado. Las estructuras ausentes en MINLPLib no pueden resultar en un desarrollo incorporado en el solucionador en este caso.
2. **Demostraciones en lenguaje natural y cotas duales no certificadas:** Como señalamos antes, las demostraciones MINLP son revisiones en lenguaje natural entre modelos, no formalizaciones en Lean. Nuestro verificador independiente comprueba cada solución primal devuelta frente al archivo original del modelo, pero los solucionadores MINLP generales aún no emiten certificados verificables por máquina para sus cotas duales.
3. **Evolución del protocolo e interacciones entre funciones:** Algunas decisiones tempranas de 1 minuto precedieron a la versión base final o al verificador de soluciones, y probar funciones una por una deja sin medir las interacciones combinadas dentro de las compilaciones finales.
4. **Alcance de la certificación en QOBLIB:** La programación dinámica de 10 activos usa aritmética entera exacta, y los 382 archivos `.sol` enviados pasan verificadores Rust de aritmética racional exacta. La certificación de optimalidad en portafolios de 50 y 200 activos depende de cotas duales en punto flotante de HiGHS (con un margen de redondeo de al menos 0,858 unidades en los casos más ajustados de 50 activos). Además, nuestras corridas de QOBLIB usaron una sola estación de trabajo de 18 núcleos (más pequeña que Dantzig, en un solo hilo para las corridas de programación dinámica exacta y programación lineal), mientras que las referencias comerciales archivadas corrieron en otro clúster (Xeon Gold 6338), por lo que las comparaciones de tiempo entre máquinas son nominales.

<h2 class="unnumbered" id="what-this-changes">De artículos individuales a herramientas útiles</h2>

Muchos de los 56 temas medidos en el Suplemento A y de los 27 resultados del Suplemento B serían tradicionalmente artículos independientes.
En conjunto representan años de investigación manual e ingeniería en dos solucionadores.
Para nosotros, lo más importante es lo que sale del papel y entra en herramientas utilizables para nosotros mismos y otros.
La teoría y los artículos importan, pero por sí solos rara vez llegan a quienes resuelven problemas reales, bien sea de energía, agua, manufactura, programación y finanzas u otras aplicaciones, cada día.
Nuestra meta es que la investigación impulsada por agentes entregue herramientas abiertas y confiables que otros aprovechen directamente: solucionadores más rápidos, correcciones de errores en los repositorios originales y algoritmos verificables.

El papel humano sube un nivel hacia **ingeniar el sistema de investigación**: construir bancos de pruebas más amplios y reservados (nuestra principal prioridad), endurecer los contratos de verificación, auditar casos extremos y orientar los enjambres hacia problemas de alto impacto.

Este trabajo fue liderado por **Sergey Gusev** en **SECQUOIA**, construido sobre las comunidades abiertas de [SCIP](https://www.scipopt.org/), [Discopt](https://github.com/jkitchin/discopt), [HiGHS](https://highs.dev/) y [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB).
Agradecemos a [Can Li](https://canli1.github.io/) por proporcionar el servidor Dantzig, y a John Kitchin, Gioni Mexi, João Gonçalves y Stefan Vigerske por sus valiosos comentarios previos sobre este trabajo.

<h2 class="unnumbered" id="links">Manuscrito, código y contribuciones</h2>

- **Manuscrito de enjambres MINLP en arXiv:** `[PLACEHOLDER: arXiv URL]`
- **Repositorio de campaña, protocolo, datos y Suplementos A y B:** `[PLACEHOLDER: minlp-bench repo URL]`
- **Bifurcaciones de los solucionadores:** `[PLACEHOLDER: scip-dev URL]` · `[PLACEHOLDER: discopt-dev URL]`
- **Código y pull requests de seguimiento en QOBLIB:** `[PLACEHOLDER: SECQUOIA/qubo-dp-qoblib URL]` · `[PLACEHOLDER: QOBLIB PR #1 URL]` · `[PLACEHOLDER: QOBLIB PR #2 URL]`
- **Manuscrito próximo sobre preprocesamiento QUBO:** `[PLACEHOLDER: QUBO preprocessing preprint URL]`

<h2 class="unnumbered" id="references">Referencias</h2>

<div id="refs" class="references csl-bib-body" data-entry-spacing="0" role="list" lang="en">
<div id="ref-gusev2026minlp" class="csl-entry" role="listitem">
<div class="csl-left-margin">[1] </div><div class="csl-right-inline">S. Gusev and D. E. Bernal Neira, <span>“Automated research on the mathematics and algorithms of MINLP solvers with agent swarms,”</span> arXiv preprint <code>[PLACEHOLDER: arXiv URL]</code>, Purdue University, Dec. 2026.</div>
</div>
<div id="ref-gusev2026swarms" class="csl-entry" role="listitem">
<div class="csl-left-margin">[2] </div><div class="csl-right-inline">S. Gusev and D. E. Bernal Neira, <span>“AI agent swarms as researchers: Progress, challenges, and open questions,”</span> arXiv preprint <a href="https://arxiv.org/abs/2609.35719">arXiv:2609.35719</a>, 2026.</div>
</div>
<div id="ref-bussieck2003minlplib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[3] </div><div class="csl-right-inline">M. R. Bussieck, A. S. Drud, and A. Meeraus, <span>“MINLPLib: A collection of test models for mixed-integer nonlinear programming,”</span> <em>INFORMS Journal on Computing</em>, vol. 15, no. 1, pp. 114–119, 2003, doi: <a href="https://doi.org/10.1287/ijoc.15.1.114.15159">10.1287/ijoc.15.1.114.15159</a>. Library: <a href="https://www.minlplib.org">minlplib.org</a>.</div>
</div>
<div id="ref-hojny2025scip" class="csl-entry" role="listitem">
<div class="csl-left-margin">[4] </div><div class="csl-right-inline">C. Hojny <em>et al.</em>, <span>“The SCIP optimization suite 10.0,”</span> arXiv preprint <a href="https://arxiv.org/abs/2511.18580">arXiv:2511.18580</a>, 2025. Website: <a href="https://www.scipopt.org/">scipopt.org</a>.</div>
</div>
<div id="ref-kitchin2026discopt" class="csl-entry" role="listitem">
<div class="csl-left-margin">[5] </div><div class="csl-right-inline">J. R. Kitchin, <span>“discopt: a hybrid MINLP solver with a Rust core,”</span> GitHub repository, <a href="https://github.com/jkitchin/discopt">github.com/jkitchin/discopt</a>, 2026.</div>
</div>
<div id="ref-koch2025qoblib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[6] </div><div class="csl-right-inline">T. Koch, D. E. Bernal Neira, <em>et al.</em>, <span>“The Quantum Optimization Benchmarking Library,”</span> <em>Nature Computational Science</em>, vol. 6, pp. 653–671, 2026, doi: <a href="https://doi.org/10.1038/s43588-026-00991-1">10.1038/s43588-026-00991-1</a>. Repository: <a href="https://github.com/ZIB-AOPT/QOBLIB">github.com/ZIB-AOPT/QOBLIB</a>.</div>
</div>
<div id="ref-furini2019qplib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[7] </div><div class="csl-right-inline">F. Furini <em>et al.</em>, <span>“QPLIB: a library of quadratic programming instances,”</span> <em>Mathematical Programming Computation</em>, vol. 11, no. 2, pp. 237–265, 2019, doi: <a href="https://doi.org/10.1007/s10107-018-0147-4">10.1007/s10107-018-0147-4</a>.</div>
</div>
<div id="ref-mittelmann2026qubo" class="csl-entry" role="listitem">
<div class="csl-left-margin">[8] </div><div class="csl-right-inline">H. Mittelmann, <span>“Nonconvex QUBO-QPLIB benchmark,”</span> <a href="https://plato.asu.edu/ftp/qubo.html">plato.asu.edu/ftp/qubo.html</a>, benchmark table dated Dec. 2, 2026.</div>
</div>
<div id="ref-bernal2018mindtpy" class="csl-entry" role="listitem">
<div class="csl-left-margin">[9] </div><div class="csl-right-inline">D. E. Bernal Neira, Q. Chen, F. Gong, and I. E. Grossmann, <span>“Mixed-Integer Nonlinear Decomposition Toolbox for Pyomo (MindtPy),”</span> <em>Computer Aided Chemical Engineering</em>, vol. 44, pp. 895–900, 2018, doi: <a href="https://doi.org/10.1016/B978-0-444-64241-7.50144-0">10.1016/B978-0-444-64241-7.50144-0</a>.</div>
</div>
<div id="ref-kronqvist2020regularization" class="csl-entry" role="listitem">
<div class="csl-left-margin">[10] </div><div class="csl-right-inline">J. Kronqvist, D. E. Bernal Neira, and I. E. Grossmann, <span>“Using regularization and second order information in outer approximation for convex MINLP,”</span> <em>Mathematical Programming</em>, vol. 180, no. 1, pp. 285–310, 2020, doi: <a href="https://doi.org/10.1007/s10107-018-1356-3">10.1007/s10107-018-1356-3</a>.</div>
</div>
<div id="ref-bernal2022regularizations" class="csl-entry" role="listitem">
<div class="csl-left-margin">[11] </div><div class="csl-right-inline">D. E. Bernal Neira, Z. Peng, J. Kronqvist, and I. E. Grossmann, <span>“Alternative regularizations for Outer-Approximation algorithms for convex MINLP,”</span> <em>Journal of Global Optimization</em>, vol. 84, no. 4, pp. 807–842, 2022, doi: <a href="https://doi.org/10.1007/s10898-022-01178-4">10.1007/s10898-022-01178-4</a>.</div>
</div>
<div id="ref-kronqvist2026fifty" class="csl-entry" role="listitem">
<div class="csl-left-margin">[12] </div><div class="csl-right-inline">J. Kronqvist, D. E. Bernal Neira, and I. E. Grossmann, <span>“50 years of mixed-integer nonlinear and disjunctive programming,”</span> <em>European Journal of Operational Research</em>, vol. 331, no. 3, pp. 687–705, 2026, doi: <a href="https://doi.org/10.1016/j.ejor.2025.07.016">10.1016/j.ejor.2025.07.016</a>.</div>
</div>
<div id="ref-gamsexaminer" class="csl-entry" role="listitem">
<div class="csl-left-margin">[13] </div><div class="csl-right-inline">GAMS Development Corporation, <span>“EXAMINER: Solution verification tool,”</span> GAMS Solver Manual, <a href="https://www.gams.com/latest/docs/S_EXAMINER.html">gams.com/latest/docs/S_EXAMINER.html</a>.</div>
</div>
<div id="ref-xavier2026qubojl" class="csl-entry" role="listitem">
<div class="csl-left-margin">[14] </div><div class="csl-right-inline">P. Maciel Xavier, P. Ripper, T. Andrade, J. Dias Garcia, N. Maculan, and D. E. Bernal Neira, <span>“QUBO.jl: A Julia Ecosystem for Quadratic Unconstrained Binary Optimization,”</span> <em>Optimization Methods and Software</em>, pp. 1–24, 2026, doi: <a href="https://doi.org/10.1080/10556788.2026.2702926">10.1080/10556788.2026.2702926</a>.</div>
</div>
<div id="ref-elf2003breaks" class="csl-entry" role="listitem">
<div class="csl-left-margin">[15] </div><div class="csl-right-inline">M. Elf, M. Jünger, and G. Rinaldi, <span>“Minimizing breaks by maximizing cuts,”</span> <em>Operations Research Letters</em>, vol. 31, no. 5, pp. 343–349, 2003.</div>
</div>
<div id="ref-bernal2021thesis" class="csl-entry" role="listitem">
<div class="csl-left-margin">[16] </div><div class="csl-right-inline">D. E. Bernal Neira, <em>Modern Computational Approaches to Nonlinear Discrete Optimization and Applications in Process Systems Engineering</em>, Ph.D. dissertation, Carnegie Mellon University, 2021, doi: <a href="https://doi.org/10.1184/R1/19146305">10.1184/R1/19146305</a>. Revised edition with Lean 4 proofs: <em>A thesis, revisited</em>, Nov. 2026, <a href="https://bernalde.github.io/thesis_ai_remake/">bernalde.github.io/thesis_ai_remake</a>.</div>
</div>
</div>
