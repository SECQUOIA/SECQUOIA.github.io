---
layout: post
title: "Agent Swarms Doing Optimization Research: From Proofs to Solver Code"
description: "Coordinated AI agents researched, proved, and implemented mathematical methods inside two open-source optimization solvers, SCIP and Discopt"
author: "Sergey Gusev and David E. Bernal Neira"
image: assets/images/minlp-solver-agent-swarms/cover-en.webp
social_image: /assets/images/minlp-solver-agent-swarms/cover-en.png
social_image_alt: "SECQUOIA cover for “Agent Swarms Doing Optimization Research: From Proofs to Solver Code”: coordinated agent nodes feed structured mathematics into an optimization solver verification loop."
methodology_image_alt: "Propose, screen, and prove. Implement and cross-review. Benchmark and decide."
social_image_width: 1200
social_image_height: 630
date: 2026-12-09 08:00:00 -0500
permalink: /minlp-solver-agent-swarms/
lang: en
translation_key: minlp-solver-agent-swarms
article_styles: true
reference_previews: true
kind: article
---

*Coordinated AI agents researched, proved, and implemented mathematical methods inside two open-source optimization solvers, SCIP and Discopt*

**Sergey Gusev and David E. Bernal Neira** · Purdue University · December 2026

<div class="resource-bar" role="region" aria-label="Paper, supplements, and code">
  <span class="resource-label">Resources:</span>
  <a href="https://sergey-gusev94.github.io/minlp-bench/paper.pdf">Preprint (PDF)</a>
  <a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf">Supplement A (PDF)</a>
  <a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf">Supplement B (PDF)</a>
  <a href="https://github.com/sergey-gusev94/minlp-bench">Campaign repo &amp; protocol</a>
  <a href="https://github.com/sergey-gusev94/scip-dev">SCIP fork</a>
  <a href="https://github.com/sergey-gusev94/discopt-dev">Discopt fork</a>
</div>

<div class="article-cover">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/cover-en.png' | relative_url }}" title="Open the cover at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/cover-en.webp' | relative_url }}" alt="{{ page.social_image_alt | escape }}" width="1200" height="630" decoding="async">
  </a>
</div>

[What MINLP solvers do](#why-solver-research) · [How the swarm worked](#how-the-swarm-worked) · [Results on MINLPLib](#results-on-minlplib) · [What the agents built](#what-the-agents-built) · [Limits and takeaways](#limits-and-takeaways) · [QUBO and QOBLIB](#follow-up-qoblib) · [Full topic catalog](#full-topic-catalog) · [References](#references)

Headlines about AI in mathematics have kept coming all autumn.
In October, OpenAI released hundreds of AI-generated mathematical manuscripts [[1]](#ref-openai2026math).
In November, Levent Alpöge, working with Claude, announced a proof of the Riemann Hypothesis verified in the Lean proof assistant [[2]](#ref-alpoge2026rh), [[3]](#ref-leanfro2026rh).
Results like these show clearly that AI can handle serious mathematics, yet to most people outside pure math they feel purely theoretical, with no obvious real-world impact.
For an engineer scheduling a factory, operating a water network, or running a power grid, a proof on paper changes nothing on its own.
Mathematical ideas start to matter in practice only when they lead to applied results or tools that practitioners can actually use.

Even before OpenAI's October release, we ran a similar experiment in [September]({{ '/ai-agents-can-already-do-research/' | relative_url }}) [[4]](#ref-gusev2026swarms).
Using groups of coordinated AI agents, often called **agent swarms**, we produced material for 45 potential papers across five fields, including mixed-integer nonlinear programming (MINLP).
Like those headline results, most of that output remained standalone theory with no immediate practical use.

This time, we pointed agent swarms at an applied mathematical field where theory becomes a usable tool: **general MINLP solvers**.
An optimization solver takes a mathematical model of a decision and searches for the best valid answer it can find, together with a mathematical guarantee on how close that answer is to the best possible one.
MINLP models combine discrete choices (yes-or-no decisions or whole numbers) with nonlinear objectives or constraints describing physics or costs.
An *instance* is a model with a specific set of input data.
The instances in MINLPLib, the field's standard benchmark library, come from water-pumping networks, AC power grids, nuclear reactor fuel reloading, facility siting, paper-roll cutting, chemical blending, and sports league scheduling.

**Traditionally, solver research advances one mathematical structure, proof, implementation, and paper at a time. Here, we had agent swarms run the entire loop, from mathematical ideas and proofs to working code and benchmarks inside two general MINLP solvers.**
Our new manuscript, *Automated research on the mathematics and algorithms of MINLP solvers with agent swarms* [[5]](#ref-gusev2026minlp), reports one campaign lasting under two months at under $2,000 a month in combined flat-rate Claude and OpenAI subscriptions.
The swarms ran that workflow across forks of [SCIP](https://www.scipopt.org/) [[6]](#ref-hojny2025scip) and [Discopt](https://github.com/jkitchin/discopt) [[7]](#ref-kitchin2026discopt), evaluating each candidate method on [MINLPLib](https://www.minlplib.org/) [[8]](#ref-bussieck2003minlplib).

Across 56 mathematical topics evaluated on MINLPLib, 34 passed our benchmark bar to be enabled by default in our SCIP fork (`SCIP-final`) and 37 in our Discopt fork (`Discopt-final`), meaning each delivered a measurable gain without adding wrong results or causing clear slowdowns on other instances.
We tested both forks against their bug-patched baselines (`SCIP-base` and `Discopt-base`) on all 1,609 MINLPLib instances in AMPL format.
With a 10-minute limit per instance, `SCIP-final` solves about 11% more instances than its baseline (991 vs. 894) and `Discopt-final` solves 20% more (795 vs. 662).
Both cut the shifted geometric mean solve time by more than a quarter and add zero new wrong results.

**This is not solver parameter tuning or heuristic tweaking.**
Every merged feature adds a proved mathematical method (a tighter bound, a valid cut, a reformulation, or an exact algorithm) triggered automatically from a model's algebraic structure.

Separately, we noticed that the exact Boolean dynamic-programming methods from this campaign ([Supplement A, Ch. 38](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559)) apply straight away to pure quadratic unconstrained binary optimization (QUBO) benchmarks and can be extended even further.
At the end of this post, we include a short follow-up on [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[9]](#ref-koch2025qoblib), where this line of work closed dozens of open portfolio instances and sharply tightened certified bounds on large unsolved independent-set graphs.

<h2 class="unnumbered" id="why-solver-research">What MINLP solvers do</h2>

SCIP and Discopt are general solvers: they accept models across application domains through a standard modeling interface, rather than being hand-coded for one problem type.
As a general solver searches, it maintains two numbers.
The **primal value** is the objective value of the best valid decision found so far.
The **dual bound** is a mathematical limit proving that no valid decision can beat a given objective value.
An instance is solved when those two numbers meet within default tolerances (certifying global optimality) or when the solver proves that no valid decision exists.

To compute a dual bound, solvers relax hard discrete or nonlinear constraints into an easier problem (a **relaxation**) whose best value is always at least as good as the true optimum, so no valid decision can beat it.
They tighten that relaxation with **cuts** (valid inequalities that trim the relaxed search space without excluding any valid decision), reformulations, tighter variable bounds, or exact algorithms on recognized structures.
Because a single flawed inequality or floating-point rounding slip can eliminate the true optimum and certify a wrong answer, every new solver method has to satisfy four requirements at once:

- **Mathematical validity:** a proof that the method holds for every model with the assumed structure.
- **Automatic recognition:** detection of the structure solely from the model's algebra, never from instance names or labels.
- **Numerical safety:** validity for every point the solver accepts under finite-precision floating-point tolerances.
- **Bounded overhead:** negligible slowdown on instances that lack the target structure.

Meeting all four requirements brings together two kinds of AI research that have mostly stayed separate.
One uses AI to prove theorems on paper, without ever integrating them into real software or handling floating-point rounding.
The other uses AI to improve code automatically by trial and error against a benchmark score, which works for heuristics and tuning but cannot by itself guarantee that a new bound or cut is mathematically valid on every model.
Improving a general MINLP solver requires both: a mathematical proof that the method is always valid, and an automated benchmark showing that it actually helps in practice.

MINLP solvers are a major focus of our group's research, and our experience spans from building [MindtPy](https://github.com/Pyomo/pyomo/tree/main/pyomo/contrib/mindtpy) [[10]](#ref-bernal2018mindtpy) to surveying 50 years of the field [[11]](#ref-kronqvist2026fifty).
We know firsthand how slow human-led solver research can be when taking a single idea all the way through the full cycle of mathematics, implementation, testing, and benchmarking, usually one paper at a time.
Here, we tested whether agent swarms under a shared engineering protocol can run that full cycle across dozens of ideas and two independent solvers in parallel.

<h2 class="unnumbered" id="how-the-swarm-worked">How the agent swarm worked</h2>

Each mathematical idea paired with a solver method is a **topic**, and coding that topic behind an on/off switch in one solver fork is a **feature**.
All 56 measured topics moved through a three-stage protocol ([Figure 1](#research-setup)).

<figure id="research-setup" class="research-setup">
  <a class="research-diagram" href="{{ '/assets/images/minlp-solver-agent-swarms/methodology-en.png' | relative_url }}" title="Open the methodology diagram at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/methodology-en.webp' | relative_url }}" alt="{{ page.methodology_image_alt | escape }}" width="1200" height="630" loading="lazy" decoding="async">
  </a>
  <ol class="research-steps">
    <li>
      <span class="step-number" aria-hidden="true">01</span>
      <h3>Propose, screen, and prove.</h3>
      <p>Generate mathematical ideas, screen them on slow or unsolved MINLPLib instances, and prove validity while checking floating-point rounding.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">02</span>
      <h3>Implement and cross-review.</h3>
      <p>Code each method behind a switch in one or both solver forks, and have fresh agents from other AI model families review the proofs and code.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">03</span>
      <h3>Benchmark and decide.</h3>
      <p>Test against bug-patched baselines, require zero new wrong results for default-on features, and merge on, merge off, or leave not merged.</p>
    </li>
  </ol>
  <figcaption><strong>Figure 1.</strong> Three-stage lifecycle of a measured topic from mathematical idea to merge decision, adapted from the manuscript. Unimplemented theory results are collected in <a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf">Supplement B</a>.</figcaption>
</figure>

Agents ran inside [T3 Code](https://github.com/pingdotgg/t3code), an orchestration workspace for coding agents, using off-the-shelf Anthropic Claude and OpenAI GPT models.
Features entered our forks of [SCIP](https://github.com/sergey-gusev94/scip-dev) (a mature C solver) and [Discopt](https://github.com/sergey-gusev94/discopt-dev) (a newer Python solver with a Rust core).
Each candidate was tested against a bug-patched baseline (`SCIP-base` or `Discopt-base`, the upstream solver plus fixes for bugs the agents uncovered and reported).
No agent session approved its own proofs or code: fresh agents from different model families reviewed derivations, numerical-safety arguments, and implementations.
A feature is **merged on** by default only when it improves performance on its target instances beyond timing noise, adds zero new wrong results, and does not cause clear slowdowns on other instances.
Features that help on specific targets without meeting that stricter default-on bar are **merged off** behind a manual switch, and mathematically valid ideas that show no practical gain on MINLPLib are left **not merged**.
Full benchmark tolerances, noise calibration, and harness rules appear in the manuscript and in [PROTOCOL.md](https://github.com/sergey-gusev94/minlp-bench/blob/main/PROTOCOL.md).

Our own role was engineering and overseeing the workflow rather than writing proofs or solver patches by hand: designing and revising the protocol, steering priorities, and editing the manuscript.

<h2 class="unnumbered" id="results-on-minlplib">Results on MINLPLib</h2>

At both the 1-minute and 10-minute limits, `SCIP-final` and `Discopt-final` solve a substantially larger share of the 1,609 MINLPLib instances than `SCIP-base` and `Discopt-base` without adding a single new wrong result or solver error ([Table 1](#table-1-title)).
**Even in a 1-minute run, both forks already solve more instances than their baselines solve in 10 minutes (`SCIP-final` solves 918 vs. 894; `Discopt-final` solves 743 vs. 662).**

<div class="results-table">
  <p id="table-1-title" class="table-title"><strong>Table 1.</strong> Final 1-minute and 10-minute comparisons across all 1,609 MINLPLib instances.</p>
  <div class="table-scroll" role="region" aria-labelledby="table-1-title" tabindex="0">
    <table>
      <thead>
        <tr>
          <th scope="col">Solver build</th>
          <th scope="col" class="num">Solved</th>
          <th scope="col" class="num">Newly solved</th>
          <th scope="col" class="num">Wrong / Error</th>
          <th scope="col" class="num">Relative time</th>
        </tr>
      </thead>
      <tbody>
        <tr class="results-group"><th scope="rowgroup" colspan="5">1-minute limit</th></tr>
        <tr>
          <th scope="row"><code>SCIP-base</code></th>
          <td class="num">800</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
          <td class="num">4 / 6</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>SCIP-final</code></th>
          <td class="num">918</td>
          <td class="num">118</td>
          <td class="num">4 / 6</td>
          <td class="num">0.728 (27% less time)</td>
        </tr>
        <tr>
          <th scope="row"><code>Discopt-base</code></th>
          <td class="num">601</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
          <td class="num">0 / 0</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>Discopt-final</code></th>
          <td class="num">743</td>
          <td class="num">142</td>
          <td class="num">0 / 0</td>
          <td class="num">0.750 (25% less time)</td>
        </tr>
      </tbody>
      <tbody>
        <tr class="results-group"><th scope="rowgroup" colspan="5">10-minute limit</th></tr>
        <tr>
          <th scope="row"><code>SCIP-base</code></th>
          <td class="num">894</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
          <td class="num">4 / 7</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>SCIP-final</code></th>
          <td class="num">991</td>
          <td class="num">97</td>
          <td class="num">4 / 7</td>
          <td class="num">0.739 (26% less time)</td>
        </tr>
        <tr>
          <th scope="row"><code>Discopt-base</code></th>
          <td class="num">662</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
          <td class="num">1 / 0</td>
          <td class="num"><span aria-hidden="true">–</span><span class="sr-only">Baseline, not applicable</span></td>
        </tr>
        <tr class="highlight-row">
          <th scope="row"><code>Discopt-final</code></th>
          <td class="num">795</td>
          <td class="num">134</td>
          <td class="num">1 / 0</td>
          <td class="num">0.708 (29% less time)</td>
        </tr>
      </tbody>
    </table>
  </div>
  <p class="table-note">Relative time is the shifted geometric mean time ratio across all 1,609 instances (1 s shift at 1 minute, 10 s shift at 10 minutes; unsolved runs counted at the time limit; lower is better). Wrong counts incorrect answers or bounds; Error counts solver failures. Neither fork adds new wrong results, solver errors, or significant slowdowns on instances solved by both versions, and each inherits its baseline wrong and error counts unchanged. At 1 minute, neither fork misses any baseline solve; at 10 minutes, <code>Discopt-final</code> gains 134 newly solved instances and misses 1 borderline baseline solve (net +133). At 10 minutes, 4 new infeasibility claims per fork lack a MINLPLib reference (5 in <code>SCIP-final</code> and 4 in <code>Discopt-final</code> at 1 minute).</p>
</div>

Both `SCIP-final` and `Discopt-final` stay ahead across every time budget above 1 second ([Figure 2](#minlplib-cactus)).
On instances that lack the targeted structures in the 10-minute run, runtimes stay virtually unchanged, with non-target shifted geometric mean time ratios of 1.002 in `SCIP-final` and 1.000 in `Discopt-final` (see the per-instance scatter plot in the manuscript).

<figure id="minlplib-cactus" class="article-figure">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus-en.png' | relative_url }}" title="Open the MINLPLib 600-second progress chart at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus-en.webp' | relative_url }}" alt="Two-panel cumulative progress chart showing two curves per solver at a 600-second solver limit across 1,609 MINLPLib instances on a shared vertical scale. SCIP-final solves 991 instances versus 894 for SCIP-base; Discopt-final solves 795 versus 662 for Discopt-base." width="1632" height="656" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 2.</strong> MINLPLib instances solved by wall-clock time (log scale, 600 s solver limit) for <code>SCIP-final</code> and <code>Discopt-final</code> versus <code>SCIP-base</code> and <code>Discopt-base</code>.</figcaption>
</figure>

Most gains come from recurring problem structures rather than uniform speedups: just three families (`squfl`, `autocorr`, and `sssd`) make up 6% of MINLPLib yet account for 40% of `SCIP-final`'s and 34% of `Discopt-final`'s newly solved instances.
Both forks certify global optimality for 10 instances that still had open gaps in MINLPLib as of December 7, 2026.
On unsolved instances, both forks improve dual bounds more often than they worsen them (153 improved vs. 87 worsened in `SCIP-final`; 286 vs. 49 in `Discopt-final`).
Two newly certified optima strictly beat MINLPLib's best listed value (both are minimization instances, so lower is better): `tls12` (93.8 vs. 96.8, with the returned solution independently confirmed in exact rational arithmetic on the original model) and `sonet25v6` (−30,820 vs. −30,660, certifying optimality for a solution previously listed in QPLIB [[12]](#ref-furini2019qplib)).

Separately, as a byproduct of the campaign, the agents surfaced **83 upstream solver issue reports** across SCIP, Discopt, and their dependencies (cataloged in the [`minlp-bench` issue table](https://github.com/sergey-gusev94/minlp-bench#solver-repositories-and-baselines)).

<h2 class="unnumbered" id="what-the-agents-built">What the agents built</h2>

Aggregate benchmark numbers hide the actual research.
To give a concrete example of what the agents built, consider **exact Boolean optimization** ([Supplement A, Ch. 38](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559)).
This feature runs by default in both forks, drives much of the gains on `autocorr` and `sporttournament`, and is one of the topics that introduced a substantial new mathematical result: a proved bound on the dynamic-programming table size for break minimization with no prior statement found in the literature.

In MINLPLib's `sporttournament` instances, a round-robin league's match schedule is fixed, and the problem is to assign a home and away team to each game so that teams have as few **breaks** (two consecutive home games or two consecutive away games) as possible [[13]](#ref-elf2003breaks).
For 44 teams (`sporttournament44`), the model has 946 binary home-or-away choices, giving 2<sup>946</sup> possible home/away assignments.
Both baselines time out after 10 minutes.
With the new feature enabled, `SCIP-final` (110.8 s) and `Discopt-final` (115.7 s) both return a certified global optimum before ordinary branch-and-bound search even starts.
Specialized solvers had already proved these tournament optima on Mittelmann's QUBO-QPLIB benchmark [[14]](#ref-mittelmann2026qubo); what is new here is proving the frontier-width bound and having general MINLP solvers recognize and solve the structure automatically.

How does the solver spot it without reading the instance name?
Once the solver recognizes that a model reduces to minimizing an unconstrained binary quadratic, it builds the interaction graph of which pairs of binary variables multiply each other.
Because a team's breaks only link its games in neighboring rounds, those interactions split into consecutive rounds of 22 games, with edges only between adjacent rounds and each game touching at most two neighbors per side.
A dynamic program sweeps through the rounds while tracking only the active frontier of processed games that still interact with later rounds, at most 22 + 1 = 23 games (2<sup>23</sup> partial states).
Global home/away flip symmetry halves that table to at most 2<sup>22</sup> (about four million) entries, small enough for both forks to solve the full tournament in under two minutes instead of searching 2<sup>946</sup> assignments.

That exact dynamic program is just one of the 56 mathematical topics the agents took from proof to benchmark evaluation.
Stepping back to the full campaign, those 56 topics span six solver mechanisms, from specialized exact algorithms like the one above to cutting planes, tighter relaxations, certified bounds, domain reductions, and reformulations ([Figure 3](#topics-distribution)).
Overall, 40 topics are enabled by default in at least one fork, 3 are merged behind off-by-default switches, and 13 are left not merged.
The agents also checked the literature to assess each topic's novelty.
Based on those checks, 12 topics are new mathematical results with no prior published statement found (10 enabled by default), 15 extend or combine published ideas, and 29 bring known published methods into SCIP and Discopt (26 for their original model class and 3 applied to a new one).
Even among those 29 known methods, our checks found only 2 already running automatically in another general solver.
As far as those checks found, the rest had appeared only in papers or specialized code, not inside a general MINLP solver.

<figure id="topics-distribution" class="article-figure">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-en.png' | relative_url }}" title="Open the topic breakdown chart at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-en.webp' | relative_url }}" alt="Horizontal stacked bar charts of the 56 measured topics by solver mechanism and novelty label. Specialized exact algorithms account for 27 of 56 topics; across all mechanisms, 40 topics are enabled by default in at least one fork, 3 are merged off, and 13 are not merged." width="1600" height="680" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 3.</strong> The 56 measured topics by solver mechanism (left) and agent-checked novelty label (right), stacked by combined outcome across <code>SCIP-final</code> and <code>Discopt-final</code>.</figcaption>
</figure>

Other enabled features span very different application domains:

- **Paper-roll cutting (`tls`):** Assigning cutting patterns to numbered slots creates severe symmetry and weak relaxations. Ordering slots canonically lets a pruned search over sorted pattern combinations certify `tls12` in 3.4 seconds before branching ([Supp. A, Ch. 39](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=575)).
- **Facility allocation (`squfl`) and shared-service queues (`sssd`):** In `squfl`, fixing which facilities open lets the solver compute each customer's cheapest continuous supply in closed form, eliminating all supply variables before a dedicated search ([Supp. A, Ch. 7](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=123)). In `sssd`, each queueing station decouples once customers are assigned, letting the solver rewrite the nonlinear queue costs into exact station patterns ([Supp. A, Ch. 47](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=668)). Together, those two families contribute roughly a quarter of the newly solved instances in each fork.
- **Variable-speed water pumps (`waterno2`):** Relaxing cubic pump-power and quadratic pressure-head equations separately loses the physical rule that pumping against positive head requires power. Whenever network constraints force a minimum head <em>H</em> ≥ <em>d</em> > 0 for an active pump, scaling symmetry certifies <em>P</em> ≥ <em>kqH</em> (where <em>P</em> is power, <em>q</em> is flow, <em>H</em> is head, and <em>k</em> > 0 is a constant), and the solver adds the linear floor <em>P</em> ≥ <em>kdq</em> alongside linear tangent inequalities for shared station losses ([Supp. A, Ch. 8](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=146)).
- **AC power grids:** Relaxing polar sine and cosine terms separately loses the unit-circle identity and opposite-angle sign relations; adding linear cone cuts lets `SCIP-final` solve `powerflow0009p` and `transswitch0009p`, which `SCIP-base` leaves unsolved ([Supp. A, Ch. 16](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=251)). Separately, a chordal positive-semidefinite decomposition captures coupling across grid cycles, proving `powerflow0057p` infeasible in about 3 seconds in both forks and giving `Discopt-final` tighter root bounds ([Supp. A, Ch. 24](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=354)).
- **Nuclear fuel reloading (`nuclear`):** Combining fuel-reactivity caps with bilinear eigenvalue equations yields a certified ratio upper bound that improves dual bounds on unsolved fuel reloading instances. This idea first appeared in our September theory corpus and now runs automatically inside both forks ([Supp. A, Ch. 28](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=417)).

The benchmark gate also kept mathematically valid work out of the default builds when it did not pay off in practice.
For instance, agents derived new **book cuts** for bounded quadratic stars ([Supp. A, Ch. 21](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=317)) that tightened root bounds in standalone tests, yet left the feature not merged in Discopt because the Discopt baseline already solved every matching instance and the cuts showed no solve-time gain.

Appendix C of the manuscript walks through these and additional topics in greater detail (including clustering, multiperiod blending, and geometric tours).
Beyond the 56 measured topics in [Supplement A](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf), [Supplement B](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf) collects **27 proved results** not yet implemented in a solver, including small-block lifts for positive semidefinite constraints ([Ch. 4](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=17)) and an exact convexity test and conic reformulation for a class of indefinite mixed-integer quadratic programs ([Ch. 2](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=9)).
All of these measured topics and unmeasured theory results are indexed in the [full topic catalog](#full-topic-catalog) at the end of this post.

<h2 class="unnumbered" id="limits-and-takeaways">Limits and takeaways</h2>

Two caveats matter when interpreting these results.
First, we used MINLPLib itself to screen ideas, decide merges, and run the final comparison, with no separate held-out test set.
As a result, the gains reflect the structures that appear often in MINLPLib.
Two clear improvements to this approach would be adding a held-out test set and building broader benchmarks that cover more practically important problem classes.
Second, the mathematical proofs rely on natural-language review rather than formal verification in a proof assistant such as Lean.
Adding Lean verification to the protocol would be a small tweak, mainly a budget trade-off in extra tokens and compute.
Separately, general MINLP solvers still do not typically produce machine-checkable certificates for their dual bounds.

The fact that gains follow the benchmark also points to a practical opportunity: teams facing a recurring industrial optimization problem can assemble a benchmark from their own problem instances and steer agent swarms directly toward the structures that matter to them.
In our judgment, the 56 measured topics and 27 unmeasured theory results represent years of manual research and two-solver engineering compressed into one campaign.
**For us, the shift is clear: human effort moves from hand-crafting one method at a time to engineering the research system**, building better benchmarks, tightening verification contracts, auditing edge cases, and turning mathematics into open tools people can actually run.

<h2 class="unnumbered" id="follow-up-qoblib">Beyond MINLPLib: QUBO and QOBLIB</h2>

Separately from the MINLPLib manuscript [[5]](#ref-gusev2026minlp), we saw that the exact Boolean dynamic-programming methods from [Supplement A, Ch. 38](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559) apply straight away to pure QUBO benchmarks and can be extended further.
Applied directly, they prove optimality for all 11 QPLIB tournament instances that still lacked a proof in our reference data set (`QUBOLib.jl`) and pair naturally with our QUBO preprocessing tools across thousands of benchmark instances.

On [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[9]](#ref-koch2025qoblib), exact dynamic programming (DP) solved all 64 ten-asset portfolio instances in **2.84 s total**, including 38 that the baseline solver left open after an hour.
We used floating-point dual bounds from [HiGHS](https://highs.dev/) 1.16.1 to certify optimality for 24 of 64 instances with 50 assets and all 8 instances with 200 assets at λ = 10⁻⁶ ([Figure 4](#qoblib-spotlight)).
Even after rounding down, the bounds exceeded the integer just below the optimum by at least 0.8508 and 0.8576, respectively.

On `07-independentset`, exact state-merged DP with clique-cover pruning solved 30 of 50 graphs.
For four large unsolved graphs, we tightened the upper bounds using a certified linear programming (LP) relaxation with clique and odd-cycle cuts.

Our [code and technical report](https://github.com/SECQUOIA/qubo-dp-qoblib) cover both QOBLIB submissions.
[PR #120](https://github.com/ZIB-AOPT/QOBLIB/pull/120) includes the 10- and 50-asset portfolios and the independent-set solutions.
[PR #121](https://github.com/ZIB-AOPT/QOBLIB/pull/121) adds the portfolios with 3, 4, 5, 200, and 400 assets.

<figure id="qoblib-spotlight" class="article-figure">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-en.png' | relative_url }}" title="Open the QOBLIB follow-up chart at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-en.webp' | relative_url }}" alt="Two-panel QOBLIB follow-up chart. Left: certified portfolio optima rise from 26 to 64 of 64 on 10-asset instances, from 16 to 24 of 64 on 50-asset instances (tightening bounds on all 48 previously open instances, leaving 40 open), and from 0 to 8 of 8 on 200-asset instances with lambda=1e-6. Right: certified LP upper bounds drop archived 2-hour bounds on four unsolved independent-set graphs (frb100-40 from 328 to 100, keller6 from 243 to 63, C4000-5 from 4,000 to 403, sorrell7 from 268 to 237)." width="1600" height="736" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 4.</strong> The left panel compares certified optima on <code>06-portfolio</code> with the archived one-hour runs and <a href="https://github.com/ZIB-AOPT/QOBLIB/pull/105">QIcing (PR #105)</a>. The right panel compares certified LP upper bounds on four unsolved graphs with the archived two-hour runs. We computed all 382 solutions submitted to QOBLIB on Dantzig. Only the LP bounds for the unsolved graphs came from an 18-core Xeon workstation. The archived runs used different hardware.</figcaption>
</figure>

<h2 class="unnumbered" id="acknowledgments">Acknowledgments</h2>

This work builds on the open-source [SCIP](https://www.scipopt.org/), [Discopt](https://github.com/jkitchin/discopt), [HiGHS](https://highs.dev/), and [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) communities.
We thank [Can Li](https://canli1.github.io/) for sharing Purdue's 96-CPU Linux server **Dantzig**, and we thank John Kitchin, Gioni Mexi, João Gonçalves, and Stefan Vigerske for their helpful earlier comments.

<h2 class="unnumbered" id="full-topic-catalog">Full topic catalog</h2>

The collapsible tables below mirror the complete measured and theoretical catalogs in the manuscript.
Each chapter link opens directly to the corresponding section in [Supplement A](https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf) or [Supplement B](https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf).

<p class="catalog-key"><strong>Status key:</strong> <code>on</code> = passed benchmark bar, enabled by default; <code>off</code> = merged behind a manual switch (helps on targets without meeting the default-on bar); <code>not merged</code> = mathematically valid, left out after showing no practical gain on MINLPLib; <code>–</code> = not implemented in that solver.</p>

<details class="catalog-drawer" id="catalog-measured">
  <summary>Measured solver topics (56, Supplement A)</summary>
  <div class="catalog-body">
    <div class="catalog-scroll" role="region" aria-label="Catalog of 56 measured MINLP solver topics" tabindex="0">
      <table class="catalog-table catalog-measured-table">
        <thead>
          <tr>
            <th scope="col">Topic</th>
            <th scope="col">Novelty</th>
            <th scope="col">SCIP</th>
            <th scope="col">Discopt</th>
            <th scope="col">Supp. A</th>
          </tr>
        </thead>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Reformulation</th></tr>
          <tr>
            <td>Certified integer-square pedigree lifting</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=80">Ch. 4</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Domain reduction</th></tr>
          <tr>
            <td>Acceptance-containing mixing delivery bounds</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=94">Ch. 5</a></td>
          </tr>
          <tr>
            <td>Binary aliases from endpoint rows and strict objective dominance</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=108">Ch. 6</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Relaxation strengthening</th></tr>
          <tr>
            <td>Allocation projection and source-preserving on/off separation</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=123">Ch. 7</a></td>
          </tr>
          <tr>
            <td>Certified pump flow floors and station loss tangents</td>
            <td>Extension</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=146">Ch. 8</a></td>
          </tr>
          <tr>
            <td>Positive monomials in log coordinates</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=161">Ch. 9</a></td>
          </tr>
          <tr>
            <td>Projected hulls of affine operating alternatives</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=173">Ch. 10</a></td>
          </tr>
          <tr>
            <td>Rounded deep-pedigree lattice lifting</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=187">Ch. 11</a></td>
          </tr>
          <tr>
            <td>Termwise joint curvature of rational-log and entropy blocks</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=200">Ch. 12</a></td>
          </tr>
          <tr>
            <td>Finite images of nonlinear expressions and bounded products</td>
            <td>New combination</td>
            <td class="status-cell">off</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=214">Ch. 13</a></td>
          </tr>
          <tr>
            <td>Integer aggregate rows</td>
            <td>Known method</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=230">Ch. 14</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Cutting planes</th></tr>
          <tr>
            <td>Conditional shared-service perspective cuts</td>
            <td>Known method, new model class</td>
            <td class="status-cell">on</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">Not implemented in this solver</span></td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=243">Ch. 15</a></td>
          </tr>
          <tr>
            <td>Shared polar products and cone supports</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=251">Ch. 16</a></td>
          </tr>
          <tr>
            <td>Perspective cuts for exclusive shared service</td>
            <td>Known method, new model class</td>
            <td class="status-cell">off</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=265">Ch. 17</a></td>
          </tr>
          <tr>
            <td>Targeted RLT across packing and partition rows</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=278">Ch. 18</a></td>
          </tr>
          <tr>
            <td>Shared-scalar cubic moment hull cuts</td>
            <td>Known method</td>
            <td class="status-cell">off</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=291">Ch. 19</a></td>
          </tr>
          <tr>
            <td>Written perspectives and private-copy disjunctions</td>
            <td>Known method</td>
            <td class="status-cell">off</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=305">Ch. 20</a></td>
          </tr>
          <tr>
            <td>Book cuts for bounded quadratic stars</td>
            <td>New result</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">Not implemented in this solver</span></td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=317">Ch. 21</a></td>
          </tr>
          <tr>
            <td>Quadratic path cuts</td>
            <td>New combination</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=327">Ch. 22</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Certified bound</th></tr>
          <tr>
            <td>Bounds from exclusive geometric regions</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=339">Ch. 23</a></td>
          </tr>
          <tr>
            <td>Certified chordal Shor root bounds</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=354">Ch. 24</a></td>
          </tr>
          <tr>
            <td>Certified frustrated-cycle bounds and rows</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=373">Ch. 25</a></td>
          </tr>
          <tr>
            <td>Certified lower bounds for fixed-outline block layouts</td>
            <td>Known method</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">Not implemented in this solver</span></td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=391">Ch. 26</a></td>
          </tr>
          <tr>
            <td>Fractional objectives and certified homogenization</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=402">Ch. 27</a></td>
          </tr>
          <tr>
            <td>Nuclear-model eigenvalue bound</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=417">Ch. 28</a></td>
          </tr>
          <tr>
            <td>Packing floors from consecutive windows and subset chains</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=430">Ch. 29</a></td>
          </tr>
          <tr>
            <td>Tours through ellipsoidal neighborhoods</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=449">Ch. 30</a></td>
          </tr>
          <tr>
            <td>Integer graph-square infeasibility</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=463">Ch. 31</a></td>
          </tr>
          <tr>
            <td>Whole-expression composite bounds</td>
            <td>New result</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=473">Ch. 32</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="5">Specialized exact algorithm</th></tr>
          <tr>
            <td>Certified dual-gap budgets for integer quadratics</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=490">Ch. 33</a></td>
          </tr>
          <tr>
            <td>Certified facility Lagrangian root bounds</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=504">Ch. 34</a></td>
          </tr>
          <tr>
            <td>Certified low-dimensional box bounds</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=519">Ch. 35</a></td>
          </tr>
          <tr>
            <td>Certified partition pattern proofs</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=531">Ch. 36</a></td>
          </tr>
          <tr>
            <td>Conditioned assignment floors and DAG path search</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=546">Ch. 37</a></td>
          </tr>
          <tr>
            <td>Exact Boolean optimization</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=559">Ch. 38</a></td>
          </tr>
          <tr>
            <td>Exact objective cells for interchangeable integer patterns</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=575">Ch. 39</a></td>
          </tr>
          <tr>
            <td>Exact search on finite images and rational fibers</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=591">Ch. 40</a></td>
          </tr>
          <tr>
            <td>Objective-grid optimality certificate for pedigree selection</td>
            <td>Known method</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">Not implemented in this solver</span></td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=605">Ch. 41</a></td>
          </tr>
          <tr>
            <td>One-hot Potts elimination</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=612">Ch. 42</a></td>
          </tr>
          <tr>
            <td>Ordered-grid assignment counts</td>
            <td>New result</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=624">Ch. 43</a></td>
          </tr>
          <tr>
            <td>Rectangle layouts with separable costs</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=633">Ch. 44</a></td>
          </tr>
          <tr>
            <td>Reflection sections and wider-window exact search</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=647">Ch. 45</a></td>
          </tr>
          <tr>
            <td>Small integer quadratic optimization</td>
            <td>Known method</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=657">Ch. 46</a></td>
          </tr>
          <tr>
            <td>Station-pattern certificates for shared-service assignment</td>
            <td>New combination</td>
            <td class="status-cell">on</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=668">Ch. 47</a></td>
          </tr>
          <tr>
            <td>Diagonal attainment</td>
            <td>Known method, new model class</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=684">Ch. 48</a></td>
          </tr>
          <tr>
            <td>Rectilinear location-allocation floors and partition certificates</td>
            <td>New combination</td>
            <td class="status-cell">off</td>
            <td class="status-cell">on</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=693">Ch. 49</a></td>
          </tr>
          <tr>
            <td>Binary quadratic optimization on interaction-count forests</td>
            <td>New combination</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=709">Ch. 50</a></td>
          </tr>
          <tr>
            <td>Cardinality residual core</td>
            <td>Extension</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=720">Ch. 51</a></td>
          </tr>
          <tr>
            <td>Complete finite covers from integer energy rows and binary flows</td>
            <td>Known method</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=730">Ch. 52</a></td>
          </tr>
          <tr>
            <td>Concave rank-one cardinality</td>
            <td>Known method</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=741">Ch. 53</a></td>
          </tr>
          <tr>
            <td>Constrained ordered counts</td>
            <td>Extension</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=752">Ch. 54</a></td>
          </tr>
          <tr>
            <td>Count-frontier dynamic programming</td>
            <td>Extension</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=762">Ch. 55</a></td>
          </tr>
          <tr>
            <td>Dense resource bands</td>
            <td>New result</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=772">Ch. 56</a></td>
          </tr>
          <tr>
            <td>Determinant and permanent matching certificates</td>
            <td>Known method</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=782">Ch. 57</a></td>
          </tr>
          <tr>
            <td>Reciprocal resource certificates</td>
            <td>Known method</td>
            <td class="status-cell"><span aria-hidden="true">–</span><span class="sr-only">Not implemented in this solver</span></td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=792">Ch. 58</a></td>
          </tr>
          <tr>
            <td>Uniform-clique assignment flow</td>
            <td>Known method</td>
            <td class="status-cell">not merged</td>
            <td class="status-cell">not merged</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-a.pdf#page=800">Ch. 59</a></td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</details>

<details class="catalog-drawer" id="catalog-theory">
  <summary>Unmeasured theoretical results (27, Supplement B)</summary>
  <div class="catalog-body">
    <div class="catalog-scroll" role="region" aria-label="Catalog of 27 unmeasured theoretical results" tabindex="0">
      <table class="catalog-table catalog-theory-table">
        <thead>
          <tr>
            <th scope="col">Proved result</th>
            <th scope="col">Supp. B</th>
          </tr>
        </thead>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Reformulation</th></tr>
          <tr>
            <td>Convex reformulation from jointly reachable recourse curvature</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=9">Ch. 2</a></td>
          </tr>
          <tr>
            <td>Exact one-sided relaxation of cyclic convex graph equalities</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=13">Ch. 3</a></td>
          </tr>
          <tr>
            <td>Exact small-block lifts for PSD constraints with bordered Z-matrix structure</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=17">Ch. 4</a></td>
          </tr>
          <tr>
            <td>Removing unneeded primes from integer monomial systems</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=20">Ch. 5</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Domain reduction</th></tr>
          <tr>
            <td>Cutoff bounds for every real root of triangular kinetic collocation models</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=25">Ch. 6</a></td>
          </tr>
          <tr>
            <td>Division-free propagation around cycles of bilinear equalities</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=29">Ch. 7</a></td>
          </tr>
          <tr>
            <td>Integer bound-tightening closure for every incumbent cutoff</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=32">Ch. 8</a></td>
          </tr>
          <tr>
            <td>One-pass optimum-preserving caps on parallel-unit counts</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=35">Ch. 9</a></td>
          </tr>
          <tr>
            <td>Upper caps for critical positive feedback loops</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=38">Ch. 10</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Relaxation strengthening</th></tr>
          <tr>
            <td>Compatible scalar laws for affine inputs and coupled leaves</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=43">Ch. 11</a></td>
          </tr>
          <tr>
            <td>Envelopes of real-exponent monomials on a ratio wedge</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=48">Ch. 12</a></td>
          </tr>
          <tr>
            <td>Exact and approximate hulls of signed quadratic stars</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=51">Ch. 13</a></td>
          </tr>
          <tr>
            <td>Exact sparse product hulls on low-rank allocation polytopes</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=55">Ch. 14</a></td>
          </tr>
          <tr>
            <td>Joint hulls of a scalar, a convex anchor and its common-factor products</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=58">Ch. 15</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Cutting planes</th></tr>
          <tr>
            <td>Column-area rows for rectangle layouts in a fixed container</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=63">Ch. 16</a></td>
          </tr>
          <tr>
            <td>Path-history cuts for mixing networks with linear treatment units</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=67">Ch. 17</a></td>
          </tr>
          <tr>
            <td>Projecting source-flow provenance onto mixing-network columns by one circulation</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=72">Ch. 18</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Certified bound</th></tr>
          <tr>
            <td>Ceilings on the gain from bound tightening restricted to selected coordinates</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=77">Ch. 19</a></td>
          </tr>
          <tr>
            <td>Convex lower models from quadratic equality defects</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=81">Ch. 20</a></td>
          </tr>
          <tr>
            <td>Exact ranges of translated radial pairs and stencils</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=84">Ch. 21</a></td>
          </tr>
        </tbody>
        <tbody>
          <tr class="catalog-group"><th scope="rowgroup" colspan="2">Specialized exact algorithm</th></tr>
          <tr>
            <td>Exact budget-star support with few weight types</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=90">Ch. 22</a></td>
          </tr>
          <tr>
            <td>Exact indicator quadratics through activation-mask value covers</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=93">Ch. 23</a></td>
          </tr>
          <tr>
            <td>Exact indicator quadratics with one positive interaction through Schur submodularity</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=98">Ch. 24</a></td>
          </tr>
          <tr>
            <td>Exact one-core quadratic optimization by maximal min cuts</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=101">Ch. 25</a></td>
          </tr>
          <tr>
            <td>Exact optimization of common-factor products under a few linking rows</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=104">Ch. 26</a></td>
          </tr>
          <tr>
            <td>Exact unequal-disk packing in a narrow strip using the Supnick tour</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=107">Ch. 27</a></td>
          </tr>
          <tr>
            <td>Prefix-additivity criterion and subset DP for nonlinear ordering objectives</td>
            <td class="chapter-cell"><a href="https://sergey-gusev94.github.io/minlp-bench/supplement-b.pdf#page=110">Ch. 28</a></td>
          </tr>
        </tbody>
      </table>
    </div>
  </div>
</details>
<h2 class="unnumbered" id="references">References</h2>

<div id="refs" class="references csl-bib-body" data-entry-spacing="0" role="list" lang="en">
<div id="ref-openai2026math" class="csl-entry" role="listitem">
<div class="csl-left-margin">[1] </div><div class="csl-right-inline">OpenAI, <span>“Sharing AI progress in mathematics,”</span> blog post, Oct. 6, 2026, <a href="https://openai.com/index/sharing-ai-progress-in-mathematics/">openai.com/index/sharing-ai-progress-in-mathematics</a>. Repository: <a href="https://github.com/openai/math">github.com/openai/math</a>.</div>
</div>
<div id="ref-alpoge2026rh" class="csl-entry" role="listitem">
<div class="csl-left-margin">[2] </div><div class="csl-right-inline">L. Alpöge, <span>“Announcement and Lean formalization of a proof of the Riemann Hypothesis,”</span> note, Nov. 20, 2026, <a href="https://alpo.ge/remark.pdf">alpo.ge/remark.pdf</a>.</div>
</div>
<div id="ref-leanfro2026rh" class="csl-entry" role="listitem">
<div class="csl-left-margin">[3] </div><div class="csl-right-inline">Lean FRO and Mathlib Initiative, <span>“Lean verification of the Riemann Hypothesis,”</span> Lean community blog, Nov. 21, 2026, <a href="https://leanprover-community.github.io/blog/posts/riemann-hypothesis/">leanprover-community.github.io/blog/posts/riemann-hypothesis</a>.</div>
</div>
<div id="ref-gusev2026swarms" class="csl-entry" role="listitem">
<div class="csl-left-margin">[4] </div><div class="csl-right-inline">S. Gusev and D. E. Bernal Neira, <span>“AI agent swarms as researchers: Progress, challenges, and open questions,”</span> arXiv preprint <a href="https://arxiv.org/abs/2609.35719">arXiv:2609.35719</a>, 2026.</div>
</div>
<div id="ref-gusev2026minlp" class="csl-entry" role="listitem">
<div class="csl-left-margin">[5] </div><div class="csl-right-inline">S. Gusev and D. E. Bernal Neira, <span>“Automated research on the mathematics and algorithms of MINLP solvers with agent swarms,”</span> <a href="https://sergey-gusev94.github.io/minlp-bench/">preprint</a>, Purdue University, Dec. 2026.</div>
</div>
<div id="ref-hojny2025scip" class="csl-entry" role="listitem">
<div class="csl-left-margin">[6] </div><div class="csl-right-inline">C. Hojny <em>et al.</em>, <span>“The SCIP optimization suite 10.0,”</span> arXiv preprint <a href="https://arxiv.org/abs/2511.18580">arXiv:2511.18580</a>, 2025. Website: <a href="https://www.scipopt.org/">scipopt.org</a>.</div>
</div>
<div id="ref-kitchin2026discopt" class="csl-entry" role="listitem">
<div class="csl-left-margin">[7] </div><div class="csl-right-inline">J. R. Kitchin, <span>“discopt: a hybrid MINLP solver with a Rust core,”</span> GitHub repository, <a href="https://github.com/jkitchin/discopt">github.com/jkitchin/discopt</a>, 2026.</div>
</div>
<div id="ref-bussieck2003minlplib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[8] </div><div class="csl-right-inline">M. R. Bussieck, A. S. Drud, and A. Meeraus, <span>“MINLPLib: A collection of test models for mixed-integer nonlinear programming,”</span> <em>INFORMS Journal on Computing</em>, vol. 15, no. 1, pp. 114–119, 2003, doi: <a href="https://doi.org/10.1287/ijoc.15.1.114.15159">10.1287/ijoc.15.1.114.15159</a>. Library: <a href="https://www.minlplib.org">minlplib.org</a>.</div>
</div>
<div id="ref-koch2025qoblib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[9] </div><div class="csl-right-inline">T. Koch, D. E. Bernal Neira, <em>et al.</em>, <span>“The Quantum Optimization Benchmarking Library,”</span> <em>Nature Computational Science</em>, vol. 6, pp. 653–671, 2026, doi: <a href="https://doi.org/10.1038/s43588-026-00991-1">10.1038/s43588-026-00991-1</a>. Repository: <a href="https://github.com/ZIB-AOPT/QOBLIB">github.com/ZIB-AOPT/QOBLIB</a>.</div>
</div>
<div id="ref-bernal2018mindtpy" class="csl-entry" role="listitem">
<div class="csl-left-margin">[10] </div><div class="csl-right-inline">D. E. Bernal Neira, Q. Chen, F. Gong, and I. E. Grossmann, <span>“Mixed-Integer Nonlinear Decomposition Toolbox for Pyomo (MindtPy),”</span> <em>Computer Aided Chemical Engineering</em>, vol. 44, pp. 895–900, 2018, doi: <a href="https://doi.org/10.1016/B978-0-444-64241-7.50144-0">10.1016/B978-0-444-64241-7.50144-0</a>.</div>
</div>
<div id="ref-kronqvist2026fifty" class="csl-entry" role="listitem">
<div class="csl-left-margin">[11] </div><div class="csl-right-inline">J. Kronqvist, D. E. Bernal Neira, and I. E. Grossmann, <span>“50 years of mixed-integer nonlinear and disjunctive programming,”</span> <em>European Journal of Operational Research</em>, vol. 331, no. 3, pp. 687–705, 2026, doi: <a href="https://doi.org/10.1016/j.ejor.2025.07.016">10.1016/j.ejor.2025.07.016</a>.</div>
</div>
<div id="ref-furini2019qplib" class="csl-entry" role="listitem">
<div class="csl-left-margin">[12] </div><div class="csl-right-inline">F. Furini <em>et al.</em>, <span>“QPLIB: a library of quadratic programming instances,”</span> <em>Mathematical Programming Computation</em>, vol. 11, no. 2, pp. 237–265, 2019, doi: <a href="https://doi.org/10.1007/s12532-018-0147-4">10.1007/s12532-018-0147-4</a>.</div>
</div>
<div id="ref-elf2003breaks" class="csl-entry" role="listitem">
<div class="csl-left-margin">[13] </div><div class="csl-right-inline">M. Elf, M. Jünger, and G. Rinaldi, <span>“Minimizing breaks by maximizing cuts,”</span> <em>Operations Research Letters</em>, vol. 31, no. 5, pp. 343–349, 2003, doi: <a href="https://doi.org/10.1016/S0167-6377(03)00025-7">10.1016/S0167-6377(03)00025-7</a>.</div>
</div>
<div id="ref-mittelmann2026qubo" class="csl-entry" role="listitem">
<div class="csl-left-margin">[14] </div><div class="csl-right-inline">H. Mittelmann, <span>“Nonconvex QUBO-QPLIB benchmark,”</span> <a href="https://plato.asu.edu/ftp/qubo.html">plato.asu.edu/ftp/qubo.html</a>, benchmark table dated Dec. 2, 2026.</div>
</div>
</div>
