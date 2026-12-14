---
layout: post
title: "Enjambres de agentes investigan en optimización: de la demostración al código"
description: "Agentes de IA coordinados investigaron, demostraron e implementaron métodos matemáticos dentro de dos solucionadores de optimización de código abierto: SCIP y Discopt"
author: "Sergey Gusev y David E. Bernal Neira"
image: assets/images/minlp-solver-agent-swarms/cover-es.webp
social_image: /assets/images/minlp-solver-agent-swarms/cover-es.png
social_image_alt: "Portada de SECQUOIA para «Enjambres de agentes investigan en optimización: de la demostración al código»: nodos de agentes coordinados incorporan resultados matemáticos estructurados en el ciclo de verificación de un solucionador de optimización."
methodology_image_alt: "Proponer, filtrar y demostrar. Implementar con revisión cruzada. Evaluar y decidir."
social_image_width: 1200
social_image_height: 630
date: 2026-12-09 08:00:00 -0500
permalink: /es/minlp-solver-agent-swarms/
lang: es
translation_key: minlp-solver-agent-swarms
nav-menu: false
show_tile: false
article_styles: true
reference_previews: true
---

*Agentes de IA coordinados investigaron, demostraron e implementaron métodos matemáticos dentro de dos solucionadores de optimización de código abierto: SCIP y Discopt*

**Sergey Gusev y David E. Bernal Neira** · Universidad Purdue · diciembre de 2026

<div class="resource-bar" role="region" aria-label="Artículo, suplementos y código">
  <span class="resource-label">Recursos:</span>
  <a href="https://sergey-gusev94.github.io/minlp-bench/paper.pdf">Preimpresión (PDF)</a>
  <a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf">Suplemento A (PDF)</a>
  <a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf">Suplemento B (PDF)</a>
  <a href="https://github.com/sergey-gusev94/minlp-bench">Repositorio y protocolo</a>
  <a href="https://github.com/sergey-gusev94/scip-dev">Fork de SCIP</a>
  <a href="https://github.com/sergey-gusev94/discopt-dev">Fork de Discopt</a>
</div>

<div class="article-cover">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/cover-es.png' | relative_url }}" title="Abrir la portada a tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/cover-es.webp' | relative_url }}" alt="{{ page.social_image_alt | escape }}" width="1200" height="630" decoding="async">
  </a>
</div>

[Qué hace un solucionador de MINLP](#why-solver-research) · [Cómo trabajó el enjambre](#how-the-swarm-worked) · [Resultados en MINLPLib](#results-on-minlplib) · [Qué construyeron los agentes](#what-the-agents-built) · [Límites y conclusiones](#limits-and-takeaways) · [QUBO y QOBLIB](#follow-up-qoblib) · [Catálogo completo de temas](#full-topic-catalog) · [Referencias](#references)

Los titulares sobre inteligencia artificial (IA) en matemáticas no han parado en todo el otoño.
En octubre, OpenAI publicó cientos de manuscritos matemáticos generados por IA [[1]](#ref-openai2026math).
En noviembre, Levent Alpöge, en colaboración con Claude, anunció una demostración de la hipótesis de Riemann verificada en el asistente formal Lean [[2]](#ref-alpoge2026rh), [[3]](#ref-leanfro2026rh).
Resultados así dejan claro que la IA ya puede abordar matemáticas serias, pero fuera de la matemática pura suelen percibirse como avances meramente teóricos, sin un impacto evidente en el mundo real.
Para un ingeniero que planifica la producción de una fábrica, opera una red de agua o gestiona una red eléctrica, una demostración sobre el papel no cambia nada por sí sola.
Las ideas matemáticas solo empiezan a marcar una diferencia práctica cuando se convierten en resultados aplicados o en herramientas que los profesionales pueden usar de verdad.

Incluso antes de la publicación de OpenAI en octubre, hicimos un experimento parecido en [septiembre]({{ '/es/ai-agents-can-already-do-research/' | relative_url }}) [[4]](#ref-gusev2026swarms).
Con grupos de agentes de IA coordinados, conocidos habitualmente como **enjambres de agentes**, generamos material para 45 posibles artículos en cinco disciplinas, entre ellas la programación no lineal entera mixta (MINLP, por sus siglas en inglés).
Al igual que aquellos avances que acapararon titulares, la mayor parte de ese trabajo quedó en teoría aislada, sin una aplicación práctica inmediata.

Esta vez dirigimos los enjambres de agentes hacia un área de la matemática aplicada donde la teoría se traduce en herramientas concretas: los **solucionadores generales de MINLP**.
Un solucionador de optimización recibe un modelo matemático de un problema de decisión y busca la mejor respuesta válida que pueda encontrar, junto con una garantía matemática de qué tan cerca está de la mejor posible.
Los modelos MINLP combinan decisiones discretas (de sí o no, o números enteros) con objetivos o restricciones no lineales que representan leyes físicas o costos.
Una *instancia* es un modelo con un conjunto concreto de datos de entrada.
Las instancias de MINLPLib, la biblioteca de referencia estándar del área, provienen de redes de bombeo de agua, redes eléctricas de corriente alterna, recarga de combustible en reactores nucleares, ubicación de instalaciones, corte de bobinas de papel, mezclas químicas y programación de ligas deportivas.

**Tradicionalmente, la investigación en solucionadores avanza paso a paso: una estructura matemática, una demostración, una implementación y un artículo a la vez. Aquí pusimos a enjambres de agentes a recorrer el ciclo completo, desde la idea matemática y su demostración hasta el código funcional y las pruebas de rendimiento en dos solucionadores generales de MINLP.**
Nuestro nuevo manuscrito, *Automated research on the mathematics and algorithms of MINLP solvers with agent swarms* [[5]](#ref-gusev2026minlp), documenta una campaña de menos de dos meses con un gasto inferior a 2.000 dólares mensuales en total en suscripciones de tarifa plana de Claude y OpenAI.
Los enjambres ejecutaron ese flujo de trabajo en *forks* (versiones derivadas) de [SCIP](https://www.scipopt.org/) [[6]](#ref-hojny2025scip) y [Discopt](https://github.com/jkitchin/discopt) [[7]](#ref-kitchin2026discopt), evaluando cada método candidato sobre [MINLPLib](https://www.minlplib.org/) [[8]](#ref-bussieck2003minlplib).

De los 56 temas matemáticos evaluados en MINLPLib, 34 superaron el umbral de rendimiento para quedar activos por defecto en nuestro *fork* de SCIP (`SCIP-final`) y 37 en nuestro *fork* de Discopt (`Discopt-final`): cada uno aportó una mejora medible sin introducir resultados erróneos ni provocar ralentizaciones claras en otras instancias.
Comparamos ambos *forks* con sus versiones base corregidas (`SCIP-base` y `Discopt-base`) en las 1.609 instancias de MINLPLib en formato AMPL.
Con un límite de 10 minutos por instancia, `SCIP-final` resuelve cerca de un 11 % más de instancias que su versión base (991 frente a 894) y `Discopt-final` resuelve un 20 % más (795 frente a 662).
Ambos reducen en más de una cuarta parte el tiempo de resolución (media geométrica desplazada) y no añaden ningún resultado erróneo nuevo.

**Esto no es ajuste de parámetros ni ajuste de heurísticas.**
Cada funcionalidad integrada incorpora un método matemático demostrado (una cota más ajustada, un corte válido, una reformulación o un algoritmo exacto) que se activa de forma automática a partir de la estructura algebraica del modelo.

Además, observamos que los métodos exactos de programación dinámica booleana de esta campaña ([Suplemento A, Cap. 38](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559)) se aplican directamente a bancos de pruebas de optimización cuadrática binaria sin restricciones (QUBO, por sus siglas en inglés) y admiten nuevas extensiones.
Al final de esta entrada resumimos un estudio independiente sobre [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[9]](#ref-koch2025qoblib), donde esta línea de trabajo resolvió decenas de instancias de optimización de portafolios que seguían abiertas y permitió estrechar drásticamente las cotas certificadas en grandes grafos sin resolver de conjunto independiente.

<h2 class="unnumbered" id="why-solver-research">Qué hace un solucionador de MINLP</h2>

SCIP y Discopt son solucionadores generales: aceptan modelos de cualquier campo de aplicación a través de una interfaz estándar de modelado, en lugar de estar programados a medida para un único tipo de problema.
Mientras explora posibles soluciones, un solucionador general mantiene dos números.
El **valor primal** es el valor de la función objetivo de la mejor decisión válida encontrada hasta ese momento.
La **cota dual** es un límite matemático que garantiza que ninguna decisión válida puede obtener un mejor valor de la función objetivo.
Una instancia queda resuelta cuando ambos números coinciden dentro de las tolerancias por defecto (certificando la optimalidad global) o cuando el solucionador demuestra que no existe ninguna decisión válida.

Para calcular una cota dual, el solucionador relaja las restricciones discretas o no lineales difíciles en un problema más sencillo (una **relajación**) cuyo mejor valor es siempre al menos tan bueno como el óptimo verdadero, de modo que ninguna decisión válida puede superarlo.
Luego estrecha esa relajación mediante **cortes** (desigualdades válidas que recortan el espacio de búsqueda relajado sin excluir ninguna decisión válida), reformulaciones, cotas más ajustadas para las variables o algoritmos exactos sobre estructuras reconocidas.
Como una sola desigualdad defectuosa o un error de redondeo en punto flotante puede eliminar el óptimo verdadero y certificar una respuesta equivocada, todo método nuevo debe cumplir cuatro requisitos a la vez:

- **Validez matemática:** una demostración de que el método es válido para todo modelo que tenga la estructura supuesta.
- **Reconocimiento automático:** detección de la estructura únicamente a partir del álgebra del modelo, nunca mediante nombres de instancias ni etiquetas.
- **Seguridad numérica:** validez para todo punto que acepte el solucionador bajo las tolerancias de la aritmética de punto flotante con precisión finita.
- **Sobrecarga acotada:** impacto despreciable en el tiempo de ejecución sobre instancias que carecen de la estructura buscada.

Cumplir estos cuatro requisitos reúne dos líneas de investigación en IA que casi siempre han avanzado por separado.
Una usa la IA para demostrar teoremas sobre el papel, sin integrarlos en software real ni lidiar con el redondeo en punto flotante.
La otra usa la IA para mejorar código automáticamente por ensayo y error frente a una métrica de rendimiento, algo que funciona bien para heurísticas y ajuste de parámetros, pero que por sí solo no puede garantizar que una nueva cota o un nuevo corte sean matemáticamente válidos en cualquier modelo.
Mejorar un solucionador general de MINLP exige ambas cosas: una demostración matemática de que el método es siempre válido y una evaluación automatizada que compruebe su beneficio práctico.

Los solucionadores de MINLP son un eje central de la investigación de nuestro grupo, cuya experiencia abarca desde el desarrollo de [MindtPy](https://github.com/Pyomo/pyomo/tree/main/pyomo/contrib/mindtpy) [[10]](#ref-bernal2018mindtpy) hasta una revisión de 50 años de historia del campo [[11]](#ref-kronqvist2026fifty).
Sabemos de primera mano lo lento que resulta llevar una sola idea por todo el ciclo de matemáticas, implementación, pruebas y evaluación comparativa en la investigación realizada por personas, habitualmente un artículo a la vez.
Aquí evaluamos si enjambres de agentes guiados por un protocolo común de ingeniería pueden ejecutar ese ciclo completo en paralelo sobre decenas de ideas y dos solucionadores independientes.

<h2 class="unnumbered" id="how-the-swarm-worked">Cómo trabajó el enjambre de agentes</h2>

Cada idea matemática asociada a un método para el solucionador constituye un **tema**, y programar ese tema bajo una opción activable en el *fork* de un solucionador constituye una **funcionalidad**.
Los 56 temas medidos siguieron un protocolo de tres etapas ([Figura 1](#research-setup)).

<figure id="research-setup" class="research-setup">
  <a class="research-diagram" href="{{ '/assets/images/minlp-solver-agent-swarms/methodology-es.png' | relative_url }}" title="Abrir el diagrama de metodología a tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/methodology-es.webp' | relative_url }}" alt="{{ page.methodology_image_alt | escape }}" width="1200" height="630" loading="lazy" decoding="async">
  </a>
  <ol class="research-steps">
    <li>
      <span class="step-number" aria-hidden="true">01</span>
      <h3>Proponer, filtrar y demostrar.</h3>
      <p>Generar ideas matemáticas, filtrarlas en instancias lentas o sin resolver de MINLPLib y demostrar su validez revisando el redondeo numérico.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">02</span>
      <h3>Implementar con revisión cruzada.</h3>
      <p>Programar cada método bajo una opción activable en uno o ambos <em>forks</em>; agentes nuevos de otras familias de modelos de IA revisan demostraciones y código.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">03</span>
      <h3>Evaluar y decidir.</h3>
      <p>Probar frente a bases corregidas, exigir cero resultados erróneos nuevos para activar por defecto y dejar cada método activo, apagado o no integrado.</p>
    </li>
  </ol>
  <figcaption><strong>Figura 1.</strong> Ciclo de vida en tres etapas de un tema medido, desde la idea matemática hasta la decisión de integración, adaptado del manuscrito. Los resultados teóricos aún sin implementar se recogen en el <a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf">Suplemento B</a>.</figcaption>
</figure>

Los agentes operaron en [T3 Code](https://github.com/pingdotgg/t3code), un entorno de orquestación para agentes de programación, utilizando modelos estándar Claude (Anthropic) y GPT (OpenAI).
Las funcionalidades se integraron en nuestros *forks* de [SCIP](https://github.com/sergey-gusev94/scip-dev) (un solucionador maduro en C) y [Discopt](https://github.com/sergey-gusev94/discopt-dev) (un solucionador más reciente en Python con núcleo en Rust).
Cada funcionalidad candidata se evaluó frente a una versión base corregida (`SCIP-base` o `Discopt-base`, es decir, el solucionador original más las correcciones de los errores que los propios agentes descubrieron y reportaron).
Ninguna sesión de agente aprobó sus propias demostraciones ni su propio código: agentes nuevos de distintas familias de modelos revisaron los desarrollos matemáticos, los argumentos de seguridad numérica y las implementaciones.
Una funcionalidad queda **activa por defecto** solo si mejora el desempeño en sus instancias objetivo por encima del ruido en los tiempos de ejecución, no introduce ningún resultado erróneo nuevo y no provoca ralentizaciones claras en otras instancias.
Las funcionalidades que ayudan en determinadas instancias pero no superan ese criterio más estricto se integran **apagadas** bajo una opción manual, y las ideas matemáticamente válidas que no muestran ganancia práctica en MINLPLib quedan **no integradas**.
Las tolerancias completas de evaluación, la calibración del ruido y las reglas del entorno de pruebas están detalladas en el manuscrito y en [PROTOCOL.md](https://github.com/sergey-gusev94/minlp-bench/blob/main/PROTOCOL.md).

Nuestro papel fue diseñar y supervisar el flujo de trabajo, no escribir demostraciones ni parches del solucionador a mano: definimos y ajustamos el protocolo, orientamos las prioridades y editamos el manuscrito.

<h2 class="unnumbered" id="results-on-minlplib">Resultados en MINLPLib</h2>

Tanto con el límite de 1 minuto como con el de 10 minutos, `SCIP-final` y `Discopt-final` resuelven una proporción mucho mayor de las 1.609 instancias de MINLPLib que `SCIP-base` y `Discopt-base`, sin añadir nuevos resultados erróneos ni nuevos errores del solucionador ([Tabla 1](#table-1-title)).
**Incluso en ejecuciones de 1 minuto, ambos *forks* ya resuelven más instancias que sus versiones base en 10 minutos (`SCIP-final` resuelve 918 frente a 894; `Discopt-final` resuelve 743 frente a 662).**

<div class="results-table">
  <p id="table-1-title" class="table-title"><strong>Tabla 1.</strong> Comparaciones finales a 1 minuto y 10 minutos sobre las 1.609 instancias de MINLPLib.</p>
  <div class="table-scroll" role="region" aria-labelledby="table-1-title" tabindex="0">
    <table>
      <thead>
        <tr>
          <th scope="col">Solucionador</th>
          <th scope="col" class="num">Resueltas</th>
          <th scope="col" class="num">Recién resueltas</th>
          <th scope="col" class="num">Erróneos / Errores</th>
          <th scope="col" class="num">Tiempo relativo</th>
        </tr>
      </thead>
      <tbody>
        <tr class="results-group"><th scope="rowgroup" colspan="5">Límite de 1 minuto</th></tr>
        <tr>
          <th scope="row"><code>SCIP-base</code></th>
          <td class="num">800</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
          <td class="num">4 / 6</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>SCIP-final</code></th>
          <td class="num">918</td>
          <td class="num">118</td>
          <td class="num">4 / 6</td>
          <td class="num">0,728 (27 % menos)</td>
        </tr>
        <tr>
          <th scope="row"><code>Discopt-base</code></th>
          <td class="num">601</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
          <td class="num">0 / 0</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>Discopt-final</code></th>
          <td class="num">743</td>
          <td class="num">142</td>
          <td class="num">0 / 0</td>
          <td class="num">0,750 (25 % menos)</td>
        </tr>
      </tbody>
      <tbody>
        <tr class="results-group"><th scope="rowgroup" colspan="5">Límite de 10 minutos</th></tr>
        <tr>
          <th scope="row"><code>SCIP-base</code></th>
          <td class="num">894</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
          <td class="num">4 / 7</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>SCIP-final</code></th>
          <td class="num">991</td>
          <td class="num">97</td>
          <td class="num">4 / 7</td>
          <td class="num">0,739 (26 % menos)</td>
        </tr>
        <tr>
          <th scope="row"><code>Discopt-base</code></th>
          <td class="num">662</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
          <td class="num">1 / 0</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Versión base, no aplica</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>Discopt-final</code></th>
          <td class="num">795</td>
          <td class="num">134</td>
          <td class="num">1 / 0</td>
          <td class="num">0,708 (29 % menos)</td>
        </tr>
      </tbody>
    </table>
  </div>
  <p class="table-note">El tiempo relativo es la razón de medias geométricas desplazadas sobre las 1.609 instancias (desplazamiento de 1 s en las pruebas de 1 minuto y de 10 s en las de 10 minutos; las ejecuciones sin resolver se contabilizan con el tiempo límite; cuanto menor, mejor). Erróneos indica respuestas o cotas incorrectas; Errores indica fallos del solucionador. Ninguno de los dos <em>forks</em> añade nuevos resultados erróneos, errores del solucionador ni ralentizaciones significativas en las instancias resueltas por ambas versiones, y cada uno hereda sin cambios los conteos de erróneos y errores de su base. A 1 minuto, ningún <em>fork</em> pierde instancias resueltas por la base; a 10 minutos, <code>Discopt-final</code> suma 134 instancias recién resueltas y pierde 1 caso límite de la base (+133 netos). A 10 minutos, 4 nuevas declaraciones de infactibilidad por <em>fork</em> carecen de referencia en MINLPLib (5 en <code>SCIP-final</code> y 4 en <code>Discopt-final</code> a 1 minuto).</p>
</div>

Tanto `SCIP-final` como `Discopt-final` se mantienen por delante para cualquier límite de tiempo superior a 1 segundo ([Figura 2](#minlplib-cactus)).
En la ejecución de 10 minutos, los tiempos de resolución de las instancias que no contienen las estructuras objetivo permanecen prácticamente inalterados, con razones de media geométrica desplazada de 1,002 en `SCIP-final` y 1,000 en `Discopt-final` (véase el gráfico de dispersión por instancia en el manuscrito).

<figure id="minlplib-cactus" class="article-figure">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus-es.png' | relative_url }}" title="Abrir el gráfico de progreso de 600 segundos en MINLPLib a tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus-es.webp' | relative_url }}" alt="Gráfico de progreso acumulado en dos paneles con dos curvas por solucionador bajo un límite de 600 segundos sobre las 1.609 instancias de MINLPLib en una escala vertical compartida. SCIP-final resuelve 991 instancias frente a 894 de SCIP-base; Discopt-final resuelve 795 frente a 662 de Discopt-base." width="1632" height="656" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 2.</strong> Instancias de MINLPLib resueltas en función del tiempo de reloj (escala logarítmica, límite de 600 s del solucionador) para <code>SCIP-final</code> y <code>Discopt-final</code> frente a <code>SCIP-base</code> y <code>Discopt-base</code>.</figcaption>
</figure>

La mayor parte de las mejoras proviene de estructuras recurrentes y no de aceleraciones uniformes: solo tres familias (`squfl`, `autocorr` y `sssd`) representan el 6 % de MINLPLib, pero aportan el 40 % de las instancias recién resueltas en `SCIP-final` y el 34 % en `Discopt-final`.
Ambos *forks* certifican la optimalidad global en 10 instancias que aún tenían brechas de optimalidad abiertas en MINLPLib el 7 de diciembre de 2026.
En las instancias que siguen sin resolver, ambos *forks* mejoran las cotas duales más a menudo de lo que las empeoran (153 mejoras frente a 87 empeoramientos en `SCIP-final`; 286 frente a 49 en `Discopt-final`).
Dos de esos óptimos recién certificados mejoran estrictamente el mejor valor registrado en MINLPLib (ambas instancias son de minimización; menor es mejor): `tls12` (93,8 frente a 96,8, con la solución devuelta verificada de manera independiente en aritmética racional exacta sobre el modelo original) y `sonet25v6` (−30.820 frente a −30.660, lo que certifica la optimalidad de una solución que ya figuraba en QPLIB [[12]](#ref-furini2019qplib)).

Además, como subproducto de la campaña, el trabajo de los agentes dio lugar a **83 reportes de incidencias** en los repositorios de origen de SCIP, Discopt y sus dependencias (recopilados en la [tabla de incidencias de `minlp-bench`](https://github.com/sergey-gusev94/minlp-bench#solver-repositories-and-baselines)).

<h2 class="unnumbered" id="what-the-agents-built">Qué construyeron los agentes</h2>

Las métricas agregadas ocultan la investigación concreta detrás de los resultados.
Para verlo de cerca, tomemos la **optimización booleana exacta** ([Suplemento A, Cap. 38](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559)).
Esta funcionalidad está activa por defecto en ambos *forks*, explica buena parte de los avances en `autocorr` y `sporttournament` y pertenece al grupo de temas que aportaron un resultado matemático nuevo relevante: una cota demostrada sobre el tamaño de la tabla de programación dinámica para la minimización de quiebres, sin que se hallara ningún enunciado previo en la literatura.

En las instancias `sporttournament` de MINLPLib, el calendario de enfrentamientos de una liga todos contra todos ya está fijado, y el objetivo es asignar qué equipo juega como local y cuál como visitante en cada partido para que haya la menor cantidad posible de **quiebres** (dos partidos seguidos como local o dos seguidos como visitante) [[13]](#ref-elf2003breaks).
Para 44 equipos (`sporttournament44`), el modelo tiene 946 decisiones binarias de local o visitante, es decir, 2<sup>946</sup> asignaciones posibles de localía.
Ambas versiones base agotan el límite de 10 minutos sin resolverlo.
Con la nueva funcionalidad activa, tanto `SCIP-final` (110,8 s) como `Discopt-final` (115,7 s) devuelven un óptimo global certificado antes siquiera de iniciar la búsqueda habitual por ramificación y acotación.
Algunos solucionadores especializados ya habían demostrado estos óptimos de torneos en el banco de pruebas QUBO-QPLIB de Mittelmann [[14]](#ref-mittelmann2026qubo); la novedad aquí consiste en demostrar la cota sobre el ancho de frontera y lograr que solucionadores generales de MINLP reconozcan y resuelvan la estructura de forma automática.

¿Cómo detecta el solucionador esta estructura sin leer el nombre de la instancia?
Cuando reconoce que un modelo se reduce a minimizar una función cuadrática binaria sin restricciones, construye el grafo de interacciones que registra qué pares de variables binarias se multiplican entre sí.
Como los quiebres de un equipo solo vinculan sus partidos en rondas consecutivas, esas interacciones se organizan en rondas sucesivas de 22 partidos, con aristas únicamente entre rondas adyacentes y en el que cada partido se conecta con a lo sumo dos partidos de cada ronda adyacente.
Un algoritmo de programación dinámica recorre las rondas manteniendo solo la frontera activa de partidos ya procesados que aún interactúan con rondas posteriores: a lo sumo 22 + 1 = 23 partidos (2<sup>23</sup> estados parciales).
La simetría global al intercambiar local y visitante reduce esa tabla a la mitad, hasta un máximo de 2<sup>22</sup> entradas (unos cuatro millones), un tamaño lo bastante manejable como para que ambos *forks* resuelvan el torneo completo en menos de dos minutos en lugar de explorar 2<sup>946</sup> asignaciones.

Ese algoritmo de programación dinámica exacta es solo uno de los 56 temas matemáticos que los agentes llevaron desde la demostración hasta las pruebas de rendimiento.
Al observar la campaña completa, esos 56 temas abarcan seis mecanismos distintos, desde algoritmos exactos especializados como el anterior hasta planos cortantes, refuerzos de relajación, cotas certificadas, reducciones de dominio y reformulaciones ([Figura 3](#topics-distribution)).
En conjunto, 40 temas quedaron activos por defecto en al menos un *fork*, 3 se integraron apagados bajo opciones manuales y 13 quedaron no integrados.
Los agentes también revisaron la literatura para evaluar la novedad de cada tema.
Según esas comprobaciones, 12 temas son resultados matemáticos nuevos sin que se hallara un enunciado previo publicado (10 activos por defecto), 15 extienden o combinan ideas publicadas y 29 incorporan métodos conocidos de la literatura a SCIP y Discopt (26 en su clase original de modelos y 3 aplicados a una clase nueva).
Incluso entre esos 29 métodos conocidos, en nuestras comprobaciones solo encontramos 2 que ya funcionaban automáticamente en otro solucionador general.
Según esas comprobaciones, el resto había aparecido únicamente en artículos o código especializado, no en un solucionador general de MINLP.

<figure id="topics-distribution" class="article-figure">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-es.png' | relative_url }}" title="Abrir el gráfico de distribución de temas a tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-es.webp' | relative_url }}" alt="Gráficos de barras horizontales apiladas con los 56 temas medidos según mecanismo del solucionador y categoría de novedad. Los algoritmos exactos especializados suman 27 de los 56 temas; entre todos los mecanismos, 40 temas quedan activos por defecto en al menos un fork, 3 se integran apagados y 13 quedan no integrados." width="1600" height="680" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 3.</strong> Los 56 temas medidos según el mecanismo del solucionador (izquierda) y la categoría de novedad revisada por agentes (derecha), apilados según el resultado combinado en <code>SCIP-final</code> y <code>Discopt-final</code>.</figcaption>
</figure>

Otras funcionalidades activas abarcan ámbitos de aplicación muy distintos:

- **Corte de bobinas de papel (`tls`):** Asignar patrones de corte a ranuras numeradas genera una fuerte simetría y relajaciones débiles. Ordenar las ranuras de forma canónica permite que una búsqueda con poda sobre combinaciones ordenadas de patrones certifique la optimalidad de `tls12` en 3,4 segundos antes de iniciar la ramificación ([Supl. A, Cap. 39](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=575)).
- **Ubicación de instalaciones (`squfl`) y colas de servicio compartido (`sssd`):** En `squfl`, al fijar qué instalaciones abren, el solucionador calcula mediante una fórmula cerrada el suministro continuo más barato para cada cliente y elimina todas las variables de suministro antes de una búsqueda especializada ([Supl. A, Cap. 7](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=123)). En `sssd`, cada estación de colas se desacopla en cuanto se asignan los clientes, lo que permite reescribir los costos no lineales de cola como patrones exactos por estación ([Supl. A, Cap. 47](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=668)). Juntas, estas dos familias aportan cerca de una cuarta parte de las instancias recién resueltas en cada *fork*.
- **Bombas de agua de velocidad variable (`waterno2`):** Relajar por separado las ecuaciones cúbicas de potencia y las cuadráticas de altura de presión pierde el principio físico de que bombear contra una altura positiva exige potencia. Siempre que las restricciones de la red imponen una altura mínima <em>H</em> ≥ <em>d</em> > 0 para una bomba activa, la simetría de escala certifica la desigualdad <em>P</em> ≥ <em>kqH</em> (donde <em>P</em> es la potencia, <em>q</em> el caudal, <em>H</em> la altura de presión y <em>k</em> > 0 una constante), y el solucionador añade la cota inferior lineal <em>P</em> ≥ <em>kdq</em> junto con desigualdades tangentes lineales para las pérdidas compartidas de la estación ([Supl. A, Cap. 8](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=146)).
- **Redes eléctricas de corriente alterna:** Relajar por separado los términos de seno y coseno en coordenadas polares pierde la identidad del círculo unitario y las relaciones de signo de ángulos opuestos; añadir cortes cónicos lineales permite a `SCIP-final` resolver `powerflow0009p` y `transswitch0009p`, que `SCIP-base` deja sin resolver ([Supl. A, Cap. 16](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=251)). Por otro lado, una descomposición cordal semidefinida positiva captura el acoplamiento en los ciclos de la red, lo que demuestra que `powerflow0057p` es infactible en unos 3 segundos en ambos *forks* y proporciona a `Discopt-final` cotas más ajustadas en el nodo raíz ([Supl. A, Cap. 24](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=354)).
- **Recarga de combustible nuclear (`nuclear`):** Combinar los topes de reactividad del combustible con las ecuaciones bilineales de valores propios produce una cota superior certificada en forma de cociente que mejora las cotas duales en instancias de recarga de combustible aún sin resolver. Esta idea apareció primero en nuestro corpus teórico de septiembre y ahora se ejecuta automáticamente en ambos *forks* ([Supl. A, Cap. 28](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=417)).

El filtro de rendimiento también excluyó de las versiones por defecto resultados matemáticamente válidos que no aportaban beneficios en la práctica.
Por ejemplo, los agentes dedujeron nuevos **cortes tipo libro** (*book cuts*) para estrellas cuadráticas acotadas ([Supl. A, Cap. 21](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=317)) que estrechaban las cotas en el nodo raíz en pruebas aisladas, pero la funcionalidad quedó no integrada en Discopt porque la versión base de Discopt ya resolvía todas las instancias con esa estructura y los cortes no redujeron el tiempo de resolución.

El Apéndice C del manuscrito examina estos y otros temas con mayor detalle (incluidos el agrupamiento, las mezclas multiperiodo y los recorridos geométricos).
Además de los 56 temas medidos del [Suplemento A](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf), el [Suplemento B](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf) reúne **27 resultados demostrados** que aún no se han implementado en un solucionador, entre ellos levantamientos por bloques pequeños para restricciones semidefinidas positivas ([Cap. 4](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=17)) y un criterio exacto de convexidad con reformulación cónica para una clase de programas cuadráticos enteros mixtos indefinidos ([Cap. 2](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=9)).
Todos estos temas medidos y resultados teóricos no medidos están indexados en el [catálogo completo de temas](#full-topic-catalog) al final de esta entrada.

<h2 class="unnumbered" id="limits-and-takeaways">Límites y conclusiones</h2>

Conviene tener en cuenta dos salvedades al interpretar estos resultados.
Primero, utilizamos la propia biblioteca MINLPLib para filtrar ideas, decidir integraciones y ejecutar la comparación final, sin un conjunto de prueba independiente.
En consecuencia, las ganancias reflejan las estructuras que aparecen con frecuencia en MINLPLib.
Dos mejoras claras a este enfoque serían incorporar un conjunto de prueba reservado y construir bancos de pruebas más amplios que cubran más clases de problemas de relevancia práctica.
Segundo, las demostraciones matemáticas se apoyan en revisiones en lenguaje natural y no en una verificación formal en un asistente como Lean.
Añadir verificación en Lean al protocolo sería un ajuste menor, principalmente una cuestión de presupuesto por el cómputo y los *tokens* adicionales.
Por otra parte, los solucionadores generales de MINLP todavía no suelen generar certificados verificables por computadora para sus cotas duales.

Que las mejoras respondan al banco de pruebas utilizado también abre una oportunidad práctica: cualquier equipo que enfrente un problema recurrente de optimización industrial puede reunir un banco de pruebas con sus propias instancias y orientar enjambres de agentes directamente hacia las estructuras que le importan.
A nuestro juicio, los 56 temas medidos y los 27 resultados teóricos no medidos condensan años de investigación manual e ingeniería en dos solucionadores en una sola campaña.
**Para nosotros, el cambio es claro: el esfuerzo humano pasa de elaborar a mano un método a la vez a diseñar el sistema de investigación**: construir mejores bancos de pruebas, reforzar los criterios de verificación, auditar casos extremos y convertir las matemáticas en herramientas abiertas que los profesionales puedan ejecutar de verdad.

<h2 class="unnumbered" id="follow-up-qoblib">Más allá de MINLPLib: QUBO y QOBLIB</h2>

Al margen del manuscrito sobre MINLPLib [[5]](#ref-gusev2026minlp), comprobamos que los métodos exactos de programación dinámica booleana del [Suplemento A, Cap. 38](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559) se aplican directamente a bancos de pruebas QUBO puros y admiten nuevas extensiones.
Aplicados directamente, demuestran la optimalidad de las 11 instancias de torneos de QPLIB que aún carecían de demostración en nuestro conjunto de datos de referencia (`QUBOLib.jl`) y se combinan de forma natural con nuestras herramientas de preprocesamiento QUBO en miles de instancias de prueba.

En [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[9]](#ref-koch2025qoblib), la programación dinámica (PD) exacta resolvió las 64 instancias de optimización de portafolios de 10 activos en **2,84 s en total**, incluidas las 38 que el solucionador de referencia dejó sin resolver tras una hora.
Con las cotas duales que [HiGHS](https://highs.dev/) 1.16.1 calculó en coma flotante, certificamos la optimalidad en 24 de las 64 instancias de 50 activos y en las 8 instancias de 200 activos con λ = 10⁻⁶ ([Figura 4](#qoblib-spotlight)).
Incluso tras redondearlas hacia abajo, las cotas superaron el valor entero inmediatamente inferior al óptimo por un margen mínimo de 0,8508 y 0,8576, respectivamente.

En `07-independentset`, la PD exacta con fusión de estados y poda mediante cubrimientos por cliques resolvió 30 de los 50 grafos.
En cuatro grafos grandes aún sin resolver, mejoramos las cotas superiores con una relajación certificada de programación lineal (LP) con cortes de clique y de ciclo impar.

Publicamos el [código y el informe técnico](https://github.com/SECQUOIA/qubo-dp-qoblib) de ambos envíos a QOBLIB.
El [PR #120](https://github.com/ZIB-AOPT/QOBLIB/pull/120) incluye los portafolios de 10 y 50 activos y las soluciones del problema del conjunto independiente.
El [PR #121](https://github.com/ZIB-AOPT/QOBLIB/pull/121) añade los portafolios de 3, 4, 5, 200 y 400 activos.

<figure id="qoblib-spotlight" class="article-figure">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-es.png' | relative_url }}" title="Abrir el gráfico de resultados en QOBLIB a tamaño completo">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-es.webp' | relative_url }}" alt="Gráfico en dos paneles de los resultados en QOBLIB. Izquierda: los óptimos certificados de portafolios pasan de 26 a 64 de 64 en instancias de 10 activos, de 16 a 24 de 64 en instancias de 50 activos (con cotas mejoradas en las 48 instancias previamente abiertas, de las que 40 siguen abiertas) y de 0 a 8 de 8 en instancias de 200 activos con lambda igual a 1e-6. Derecha: las cotas superiores de programación lineal (LP) certificadas reducen las cotas archivadas de 2 horas en cuatro grafos sin resolver de conjunto independiente (frb100-40 de 328 a 100, keller6 de 243 a 63, C4000-5 de 4.000 a 403 y sorrell7 de 268 a 237)." width="1600" height="736" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figura 4.</strong> El panel izquierdo compara los óptimos certificados en <code>06-portfolio</code> con los resultados archivados de una hora y los de <a href="https://github.com/ZIB-AOPT/QOBLIB/pull/105">QIcing (PR #105)</a>. El derecho compara las cotas superiores de LP certificadas en cuatro grafos sin resolver con los resultados archivados de dos horas. En Dantzig calculamos las 382 soluciones enviadas a QOBLIB. Solo usamos la estación de trabajo con un Xeon de 18 núcleos para las cotas de LP de los grafos sin resolver. Los resultados archivados se obtuvieron en otros equipos.</figcaption>
</figure>

<h2 class="unnumbered" id="acknowledgments">Agradecimientos</h2>

Este trabajo se apoya en las comunidades de código abierto de [SCIP](https://www.scipopt.org/), [Discopt](https://github.com/jkitchin/discopt), [HiGHS](https://highs.dev/) y [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB).
Agradecemos a [Can Li](https://canli1.github.io/) por compartir el servidor Linux de 96 CPU de Purdue, **Dantzig**, y a John Kitchin, Gioni Mexi, João Gonçalves y Stefan Vigerske por sus valiosos comentarios previos.

<h2 class="unnumbered" id="full-topic-catalog">Catálogo completo de temas</h2>

Las tablas desplegables siguientes reflejan los catálogos completos de temas medidos y resultados teóricos del manuscrito.
Los títulos de los temas se mantienen en inglés para coincidir con los capítulos del [Suplemento A](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf) y del [Suplemento B](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf); cada enlace abre directamente la sección correspondiente.

<p class="catalog-key"><strong>Clave de estados:</strong> <code>activo</code> = superó el umbral de rendimiento y queda activo por defecto; <code>apagado</code> = integrado bajo una opción manual (ayuda en sus instancias objetivo sin superar el umbral de activación por defecto); <code>no integrado</code> = matemáticamente válido, descartado tras no mostrar ganancia práctica en MINLPLib; <code>–</code> = no implementado en ese solucionador.</p>

<details class="catalog-drawer" id="catalog-measured">
  <summary>Temas medidos en solucionadores (56, Suplemento A)</summary>
  <div class="catalog-body">
    <div class="catalog-scroll" role="region" aria-label="Catálogo de 56 temas medidos en solucionadores MINLP" tabindex="0">
      <table class="catalog-table catalog-measured-table">
        <thead>
          <tr>
            <th scope="col">Tema</th>
            <th scope="col">Novedad</th>
            <th scope="col">SCIP</th>
            <th scope="col">Discopt</th>
            <th scope="col">Supl. A</th>
          </tr>
        </thead>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Reformulación</th></tr>
          <tr>
            <td lang="en">Certified integer-square pedigree lifting</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=80">Cap. 4</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Reducción de dominio</th></tr>
          <tr>
            <td lang="en">Acceptance-containing mixing delivery bounds</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=94">Cap. 5</a></td>
          </tr>
          <tr>
            <td lang="en">Binary aliases from endpoint rows and strict objective dominance</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=108">Cap. 6</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Refuerzo de relajación</th></tr>
          <tr>
            <td lang="en">Allocation projection and source-preserving on/off separation</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=123">Cap. 7</a></td>
          </tr>
          <tr>
            <td lang="en">Certified pump flow floors and station loss tangents</td>
            <td>Extensión</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=146">Cap. 8</a></td>
          </tr>
          <tr>
            <td lang="en">Positive monomials in log coordinates</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=161">Cap. 9</a></td>
          </tr>
          <tr>
            <td lang="en">Projected hulls of affine operating alternatives</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=173">Cap. 10</a></td>
          </tr>
          <tr>
            <td lang="en">Rounded deep-pedigree lattice lifting</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=187">Cap. 11</a></td>
          </tr>
          <tr>
            <td lang="en">Termwise joint curvature of rational-log and entropy blocks</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=200">Cap. 12</a></td>
          </tr>
          <tr>
            <td lang="en">Finite images of nonlinear expressions and bounded products</td>
            <td>Nueva combinación</td>
            <td class="status-cell">apagado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=214">Cap. 13</a></td>
          </tr>
          <tr>
            <td lang="en">Integer aggregate rows</td>
            <td>Método conocido</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=230">Cap. 14</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Planos cortantes</th></tr>
          <tr>
            <td lang="en">Conditional shared-service perspective cuts</td>
            <td>Método conocido, nueva clase</td>
            <td class="status-cell">activo</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">No implementado en este solucionador</span></td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=243">Cap. 15</a></td>
          </tr>
          <tr>
            <td lang="en">Shared polar products and cone supports</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=251">Cap. 16</a></td>
          </tr>
          <tr>
            <td lang="en">Perspective cuts for exclusive shared service</td>
            <td>Método conocido, nueva clase</td>
            <td class="status-cell">apagado</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=265">Cap. 17</a></td>
          </tr>
          <tr>
            <td lang="en">Targeted RLT across packing and partition rows</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=278">Cap. 18</a></td>
          </tr>
          <tr>
            <td lang="en">Shared-scalar cubic moment hull cuts</td>
            <td>Método conocido</td>
            <td class="status-cell">apagado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=291">Cap. 19</a></td>
          </tr>
          <tr>
            <td lang="en">Written perspectives and private-copy disjunctions</td>
            <td>Método conocido</td>
            <td class="status-cell">apagado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=305">Cap. 20</a></td>
          </tr>
          <tr>
            <td lang="en">Book cuts for bounded quadratic stars</td>
            <td>Resultado nuevo</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">No implementado en este solucionador</span></td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=317">Cap. 21</a></td>
          </tr>
          <tr>
            <td lang="en">Quadratic path cuts</td>
            <td>Nueva combinación</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=327">Cap. 22</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Cota certificada</th></tr>
          <tr>
            <td lang="en">Bounds from exclusive geometric regions</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=339">Cap. 23</a></td>
          </tr>
          <tr>
            <td lang="en">Certified chordal Shor root bounds</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=354">Cap. 24</a></td>
          </tr>
          <tr>
            <td lang="en">Certified frustrated-cycle bounds and rows</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=373">Cap. 25</a></td>
          </tr>
          <tr>
            <td lang="en">Certified lower bounds for fixed-outline block layouts</td>
            <td>Método conocido</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">No implementado en este solucionador</span></td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=391">Cap. 26</a></td>
          </tr>
          <tr>
            <td lang="en">Fractional objectives and certified homogenization</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=402">Cap. 27</a></td>
          </tr>
          <tr>
            <td lang="en">Nuclear-model eigenvalue bound</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=417">Cap. 28</a></td>
          </tr>
          <tr>
            <td lang="en">Packing floors from consecutive windows and subset chains</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=430">Cap. 29</a></td>
          </tr>
          <tr>
            <td lang="en">Tours through ellipsoidal neighborhoods</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=449">Cap. 30</a></td>
          </tr>
          <tr>
            <td lang="en">Integer graph-square infeasibility</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=463">Cap. 31</a></td>
          </tr>
          <tr>
            <td lang="en">Whole-expression composite bounds</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=473">Cap. 32</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Algoritmo exacto especializado</th></tr>
          <tr>
            <td lang="en">Certified dual-gap budgets for integer quadratics</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=490">Cap. 33</a></td>
          </tr>
          <tr>
            <td lang="en">Certified facility Lagrangian root bounds</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=504">Cap. 34</a></td>
          </tr>
          <tr>
            <td lang="en">Certified low-dimensional box bounds</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=519">Cap. 35</a></td>
          </tr>
          <tr>
            <td lang="en">Certified partition pattern proofs</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=531">Cap. 36</a></td>
          </tr>
          <tr>
            <td lang="en">Conditioned assignment floors and DAG path search</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=546">Cap. 37</a></td>
          </tr>
          <tr>
            <td lang="en">Exact Boolean optimization</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559">Cap. 38</a></td>
          </tr>
          <tr>
            <td lang="en">Exact objective cells for interchangeable integer patterns</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=575">Cap. 39</a></td>
          </tr>
          <tr>
            <td lang="en">Exact search on finite images and rational fibers</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=591">Cap. 40</a></td>
          </tr>
          <tr>
            <td lang="en">Objective-grid optimality certificate for pedigree selection</td>
            <td>Método conocido</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">No implementado en este solucionador</span></td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=605">Cap. 41</a></td>
          </tr>
          <tr>
            <td lang="en">One-hot Potts elimination</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=612">Cap. 42</a></td>
          </tr>
          <tr>
            <td lang="en">Ordered-grid assignment counts</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=624">Cap. 43</a></td>
          </tr>
          <tr>
            <td lang="en">Rectangle layouts with separable costs</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=633">Cap. 44</a></td>
          </tr>
          <tr>
            <td lang="en">Reflection sections and wider-window exact search</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=647">Cap. 45</a></td>
          </tr>
          <tr>
            <td lang="en">Small integer quadratic optimization</td>
            <td>Método conocido</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=657">Cap. 46</a></td>
          </tr>
          <tr>
            <td lang="en">Station-pattern certificates for shared-service assignment</td>
            <td>Nueva combinación</td>
            <td class="status-cell">activo</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=668">Cap. 47</a></td>
          </tr>
          <tr>
            <td lang="en">Diagonal attainment</td>
            <td>Método conocido, nueva clase</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=684">Cap. 48</a></td>
          </tr>
          <tr>
            <td lang="en">Rectilinear location-allocation floors and partition certificates</td>
            <td>Nueva combinación</td>
            <td class="status-cell">apagado</td>
            <td class="status-cell">activo</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=693">Cap. 49</a></td>
          </tr>
          <tr>
            <td lang="en">Binary quadratic optimization on interaction-count forests</td>
            <td>Nueva combinación</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=709">Cap. 50</a></td>
          </tr>
          <tr>
            <td lang="en">Cardinality residual core</td>
            <td>Extensión</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=720">Cap. 51</a></td>
          </tr>
          <tr>
            <td lang="en">Complete finite covers from integer energy rows and binary flows</td>
            <td>Método conocido</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=730">Cap. 52</a></td>
          </tr>
          <tr>
            <td lang="en">Concave rank-one cardinality</td>
            <td>Método conocido</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=741">Cap. 53</a></td>
          </tr>
          <tr>
            <td lang="en">Constrained ordered counts</td>
            <td>Extensión</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=752">Cap. 54</a></td>
          </tr>
          <tr>
            <td lang="en">Count-frontier dynamic programming</td>
            <td>Extensión</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=762">Cap. 55</a></td>
          </tr>
          <tr>
            <td lang="en">Dense resource bands</td>
            <td>Resultado nuevo</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=772">Cap. 56</a></td>
          </tr>
          <tr>
            <td lang="en">Determinant and permanent matching certificates</td>
            <td>Método conocido</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=782">Cap. 57</a></td>
          </tr>
          <tr>
            <td lang="en">Reciprocal resource certificates</td>
            <td>Método conocido</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">No implementado en este solucionador</span></td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=792">Cap. 58</a></td>
          </tr>
          <tr>
            <td lang="en">Uniform-clique assignment flow</td>
            <td>Método conocido</td>
            <td class="status-cell">no integrado</td>
            <td class="status-cell">no integrado</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=800">Cap. 59</a></td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</details>

<details class="catalog-drawer" id="catalog-theory">
  <summary>Resultados teóricos no medidos (27, Suplemento B)</summary>
  <div class="catalog-body">
    <div class="catalog-scroll" role="region" aria-label="Catálogo de 27 resultados teóricos no medidos" tabindex="0">
      <table class="catalog-table catalog-theory-table">
        <thead>
          <tr>
            <th scope="col">Resultado demostrado</th>
            <th scope="col">Supl. B</th>
          </tr>
        </thead>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Reformulación</th></tr>
          <tr>
            <td lang="en">Convex reformulation from jointly reachable recourse curvature</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=9">Cap. 2</a></td>
          </tr>
          <tr>
            <td lang="en">Exact one-sided relaxation of cyclic convex graph equalities</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=13">Cap. 3</a></td>
          </tr>
          <tr>
            <td lang="en">Exact small-block lifts for PSD constraints with bordered Z-matrix structure</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=17">Cap. 4</a></td>
          </tr>
          <tr>
            <td lang="en">Removing unneeded primes from integer monomial systems</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=20">Cap. 5</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Reducción de dominio</th></tr>
          <tr>
            <td lang="en">Cutoff bounds for every real root of triangular kinetic collocation models</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=25">Cap. 6</a></td>
          </tr>
          <tr>
            <td lang="en">Division-free propagation around cycles of bilinear equalities</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=29">Cap. 7</a></td>
          </tr>
          <tr>
            <td lang="en">Integer bound-tightening closure for every incumbent cutoff</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=32">Cap. 8</a></td>
          </tr>
          <tr>
            <td lang="en">One-pass optimum-preserving caps on parallel-unit counts</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=35">Cap. 9</a></td>
          </tr>
          <tr>
            <td lang="en">Upper caps for critical positive feedback loops</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=38">Cap. 10</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Refuerzo de relajación</th></tr>
          <tr>
            <td lang="en">Compatible scalar laws for affine inputs and coupled leaves</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=43">Cap. 11</a></td>
          </tr>
          <tr>
            <td lang="en">Envelopes of real-exponent monomials on a ratio wedge</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=48">Cap. 12</a></td>
          </tr>
          <tr>
            <td lang="en">Exact and approximate hulls of signed quadratic stars</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=51">Cap. 13</a></td>
          </tr>
          <tr>
            <td lang="en">Exact sparse product hulls on low-rank allocation polytopes</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=55">Cap. 14</a></td>
          </tr>
          <tr>
            <td lang="en">Joint hulls of a scalar, a convex anchor and its common-factor products</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=58">Cap. 15</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Planos cortantes</th></tr>
          <tr>
            <td lang="en">Column-area rows for rectangle layouts in a fixed container</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=63">Cap. 16</a></td>
          </tr>
          <tr>
            <td lang="en">Path-history cuts for mixing networks with linear treatment units</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=67">Cap. 17</a></td>
          </tr>
          <tr>
            <td lang="en">Projecting source-flow provenance onto mixing-network columns by one circulation</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=72">Cap. 18</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Cota certificada</th></tr>
          <tr>
            <td lang="en">Ceilings on the gain from bound tightening restricted to selected coordinates</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=77">Cap. 19</a></td>
          </tr>
          <tr>
            <td lang="en">Convex lower models from quadratic equality defects</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=81">Cap. 20</a></td>
          </tr>
          <tr>
            <td lang="en">Exact ranges of translated radial pairs and stencils</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=84">Cap. 21</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Algoritmo exacto especializado</th></tr>
          <tr>
            <td lang="en">Exact budget-star support with few weight types</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=90">Cap. 22</a></td>
          </tr>
          <tr>
            <td lang="en">Exact indicator quadratics through activation-mask value covers</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=93">Cap. 23</a></td>
          </tr>
          <tr>
            <td lang="en">Exact indicator quadratics with one positive interaction through Schur submodularity</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=98">Cap. 24</a></td>
          </tr>
          <tr>
            <td lang="en">Exact one-core quadratic optimization by maximal min cuts</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=101">Cap. 25</a></td>
          </tr>
          <tr>
            <td lang="en">Exact optimization of common-factor products under a few linking rows</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=104">Cap. 26</a></td>
          </tr>
          <tr>
            <td lang="en">Exact unequal-disk packing in a narrow strip using the Supnick tour</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=107">Cap. 27</a></td>
          </tr>
          <tr>
            <td lang="en">Prefix-additivity criterion and subset DP for nonlinear ordering objectives</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=110">Cap. 28</a></td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</details>
<h2 class="unnumbered" id="references">Referencias</h2>

<div id="refs" class="references csl-bib-body" data-entry-spacing="0" role="list" lang="es">
<div id="ref-openai2026math" class="csl-entry" role="listitem">
<div class="csl-left-margin">[1] </div><div class="csl-right-inline">OpenAI, <span>«Sharing AI progress in mathematics»</span>, entrada de blog, 6 de octubre de 2026, <a href="https://openai.com/index/sharing-ai-progress-in-mathematics/">openai.com/index/sharing-ai-progress-in-mathematics</a>. Repositorio: <a href="https://github.com/openai/math">github.com/openai/math</a>.</div>
</div>
<div id="ref-alpoge2026rh" class="csl-entry" role="listitem">
<div class="csl-left-margin">[2] </div><div class="csl-right-inline">L. Alpöge, <span>«Announcement and Lean formalization of a proof of the Riemann Hypothesis»</span>, nota, 20 de noviembre de 2026, <a href="https://alpo.ge/remark.pdf">alpo.ge/remark.pdf</a>.</div>
</div>
<div id="ref-leanfro2026rh" class="csl-entry" role="listitem">
<div class="csl-left-margin">[3] </div><div class="csl-right-inline">Lean FRO y Mathlib Initiative, <span>«Lean verification of the Riemann Hypothesis»</span>, blog de la comunidad Lean, 21 de noviembre de 2026, <a href="https://leanprover-community.github.io/blog/posts/riemann-hypothesis/">leanprover-community.github.io/blog/posts/riemann-hypothesis</a>.</div>
</div>
<div id="ref-gusev2026swarms" class="csl-entry" role="listitem">
<div class="csl-left-margin">[4] </div><div class="csl-right-inline">S. Gusev y D. E. Bernal Neira, <span>«AI agent swarms as researchers: Progress, challenges, and open questions»</span>, preimpresión en arXiv <a href="https://arxiv.org/abs/2609.35719">arXiv:2609.35719</a>, 2026.</div>
</div>
<div id="ref-gusev2026minlp" class="csl-entry" role="listitem">
<div class="csl-left-margin">[5] </div><div class="csl-right-inline">S. Gusev y D. E. Bernal Neira, <span>«Automated research on the mathematics and algorithms of MINLP solvers with agent swarms»</span>, <a href="https://sergey-gusev94.github.io/minlp-bench/">preimpresión</a>, Universidad Purdue, diciembre de 2026.</div>
</div>
<div id="ref-hojny2025scip" class="csl-entry" role="listitem">
<div class="csl-left-margin">[6] </div><div class="csl-right-inline">C. Hojny <em>et al.</em>, <span>«The SCIP optimization suite 10.0»</span>, preimpresión en arXiv <a href="https://arxiv.org/abs/2511.18580">arXiv:2511.18580</a>, 2025. Sitio web: <a href="https://www.scipopt.org/">scipopt.org</a>.</div>
</div>
<div id="ref-kitchin2026discopt" class="csl-entry" role="listitem">
<div class="csl-left-margin">[7] </div><div class="csl-right-inline">J. R. Kitchin, <span>«discopt: a hybrid MINLP solver with a Rust core»</span>, repositorio en GitHub, <a href="https://github.com/jkitchin/discopt">github.com/jkitchin/discopt</a>, 2026.</div>
</div>
<div id="ref-bussieck2003minlplib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[8] </div><div class="csl-right-inline">M. R. Bussieck, A. S. Drud y A. Meeraus, <span>«MINLPLib: A collection of test models for mixed-integer nonlinear programming»</span>, <em>INFORMS Journal on Computing</em>, vol. 15, núm. 1, pp. 114–119, 2003, doi: <a href="https://doi.org/10.1287/ijoc.15.1.114.15159">10.1287/ijoc.15.1.114.15159</a>. Biblioteca: <a href="https://www.minlplib.org">minlplib.org</a>.</div>
</div>
<div id="ref-koch2025qoblib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[9] </div><div class="csl-right-inline">T. Koch, D. E. Bernal Neira <em>et al.</em>, <span>«The Quantum Optimization Benchmarking Library»</span>, <em>Nature Computational Science</em>, vol. 6, pp. 653–671, 2026, doi: <a href="https://doi.org/10.1038/s43588-026-00991-1">10.1038/s43588-026-00991-1</a>. Repositorio: <a href="https://github.com/ZIB-AOPT/QOBLIB">github.com/ZIB-AOPT/QOBLIB</a>.</div>
</div>
<div id="ref-bernal2018mindtpy" class="csl-entry" role="listitem">
<div class="csl-left-margin">[10] </div><div class="csl-right-inline">D. E. Bernal Neira, Q. Chen, F. Gong e I. E. Grossmann, <span>«Mixed-Integer Nonlinear Decomposition Toolbox for Pyomo (MindtPy)»</span>, <em>Computer Aided Chemical Engineering</em>, vol. 44, pp. 895–900, 2018, doi: <a href="https://doi.org/10.1016/B978-0-444-64241-7.50144-0">10.1016/B978-0-444-64241-7.50144-0</a>.</div>
</div>
<div id="ref-kronqvist2026fifty" class="csl-entry" role="listitem">
<div class="csl-left-margin">[11] </div><div class="csl-right-inline">J. Kronqvist, D. E. Bernal Neira e I. E. Grossmann, <span>«50 years of mixed-integer nonlinear and disjunctive programming»</span>, <em>European Journal of Operational Research</em>, vol. 331, núm. 3, pp. 687–705, 2026, doi: <a href="https://doi.org/10.1016/j.ejor.2025.07.016">10.1016/j.ejor.2025.07.016</a>.</div>
</div>
<div id="ref-furini2019qplib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[12] </div><div class="csl-right-inline">F. Furini <em>et al.</em>, <span>«QPLIB: a library of quadratic programming instances»</span>, <em>Mathematical Programming Computation</em>, vol. 11, núm. 2, pp. 237–265, 2019, doi: <a href="https://doi.org/10.1007/s12532-018-0147-4">10.1007/s12532-018-0147-4</a>.</div>
</div>
<div id="ref-elf2003breaks" class="csl-entry" role="listitem">
<div class="csl-left-margin">[13] </div><div class="csl-right-inline">M. Elf, M. Jünger y G. Rinaldi, <span>«Minimizing breaks by maximizing cuts»</span>, <em>Operations Research Letters</em>, vol. 31, núm. 5, pp. 343–349, 2003, doi: <a href="https://doi.org/10.1016/S0167-6377(03)00025-7">10.1016/S0167-6377(03)00025-7</a>.</div>
</div>
<div id="ref-mittelmann2026qubo" class="csl-entry" role="listitem">
<div class="csl-left-margin">[14] </div><div class="csl-right-inline">H. Mittelmann, <span>«Nonconvex QUBO-QPLIB benchmark»</span>, <a href="https://plato.asu.edu/ftp/qubo.html">plato.asu.edu/ftp/qubo.html</a>, tabla de referencia del 2 de diciembre de 2026.</div>
</div>
</div>
