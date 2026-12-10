---
layout: post
title: "When Agent Swarms Build Optimization Solvers"
description: "AI agent swarms discovered, derived, and implemented new mathematics inside two open-source optimization solvers, SCIP and Discopt"
author: "Sergey Gusev and David E. Bernal Neira"
image: assets/images/minlp-solver-agent-swarms/cover-en.webp
social_image: /assets/images/minlp-solver-agent-swarms/cover-en.png
social_image_alt: "SECQUOIA cover for “When Agent Swarms Build Optimization Solvers”: coordinated agent nodes feed structured mathematics into an optimization solver verification loop."
methodology_image_alt: "Propose, screen, and derive. Implement and cross-review. Benchmark and decide."
social_image_width: 1200
social_image_height: 630
date: 2026-12-09 08:00:00 -0500
permalink: /minlp-solver-agent-swarms/
lang: en
translation_key: minlp-solver-agent-swarms
---

<link rel="stylesheet" href="{{ '/assets/css/ai-agents-research.css' | relative_url }}">
<script id="MathJax-script" async src="https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml.js"></script>
<script defer src="{{ '/assets/js/reference-previews.js' | relative_url }}"></script>

*AI agent swarms discovered, derived, and implemented new mathematics inside two open-source optimization solvers, SCIP and Discopt*

**Sergey Gusev and David E. Bernal Neira** · Purdue University · December 2026

<p class="article-cover">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/cover-en.png' | relative_url }}" aria-label="Open the cover at full size" title="Open the cover at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/cover-en.webp' | relative_url }}" alt="{{ page.social_image_alt | escape }}" width="1200" height="630" decoding="async">
  </a>
</p>

[Why MINLP solvers](#why-minlp-solvers) · [The protocol](#the-protocol) · [MINLPLib results](#minlplib-results) · [What the swarm built](#inside-one-discovery) · [Follow-up on QOBLIB](#from-loop-to-qoblib) · [Limits](#limits) · [References](#references)

Two months ago, we showed that groups of off-the-shelf AI agents, which we call swarms, could produce material for 45 potential papers in a few weeks ([*AI Agents Can Already Do Research. Now What?*]({{ '/ai-agents-can-already-do-research/' | relative_url }}) [[2]](#ref-gusev2026swarms)).
Drafting papers became cheap, while checking them stayed expensive.
That experiment also left a practical question open.
Papers and standalone theory rarely reach the people solving real problems on their own.
Useful computational tools do.
Can AI agents help build reliable tools that practitioners actually use?

So we gave the swarms a harder job: improve general optimization solvers.
An optimization solver is a computer program that takes a mathematical model of a decision (such as which pumps to run, which assets to invest in, or how to schedule a sports league) and returns the best valid answer it can find.
It can also return a mathematical guarantee of how close that answer is to the best possible one.
We focused on mixed-integer nonlinear programming (MINLP), models that mix discrete choices (yes-or-no decisions or whole numbers) with nonlinear equations describing costs or physical laws.
Inside such a solver, a single flawed mathematical rule or rounding error can cause the program to certify a wrong answer as optimal.

Our new manuscript on **arXiv** (`[PLACEHOLDER: arXiv URL]`), *Automated research on the mathematics and algorithms of MINLP solvers with agent swarms* [[1]](#ref-gusev2026minlp), reports one campaign lasting under two months at under \$2,000 a month in combined Claude and OpenAI subscriptions.
The swarms proposed mathematical ideas, wrote proofs and numerical-safety arguments, and coded each method into two open-source MINLP solvers: [SCIP](https://www.scipopt.org/) [[4]](#ref-hojny2025scip) and [Discopt](https://github.com/jkitchin/discopt) [[5]](#ref-kitchin2026discopt).
Every change was then tested across all 1,609 different problems, or models, in the field's standard public test library, [MINLPLib](https://www.minlplib.org/) [[3]](#ref-bussieck2003minlplib).
Of the **56 mathematical topics** that reached full benchmark tests, **34 features** are now on by default in SCIP and **37** in Discopt.
At a 10-minute limit across all 1,609 models, the improved SCIP **finishes** (closes the optimality gap to certify global optimality, or proves no valid solution exists) **97** models that the original left unfinished, cutting average solve time by about 26%.
The improved Discopt finishes **134** models that the original left unfinished, cutting average solve time by about 29%.
Neither adds a single new wrong result or invalid solution.

**This is not solver parameter tuning or heuristic tweaking to a benchmark library.**
Every merged feature adds mathematics that solver did not previously have (a tighter bound, a valid inequality, a reformulation, or an exact algorithm), triggered solely by the model's equations and never by its name.
Unlike David's recent [revisited thesis project](https://bernalde.github.io/thesis_ai_remake/) [[16]](#ref-bernal2021thesis) and parts of our September swarm study [[2]](#ref-gusev2026swarms), which checked proofs by computer in [Lean](https://lean-lang.org/), the proofs here are written in ordinary mathematical language and cross-checked across multiple AI models.

At the end of this post, we also share a short, separate follow-up on [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[6]](#ref-koch2025qoblib), "The Intractable Decathlon" of hard combinatorial problems for classical and quantum solvers that we helped build.
There, related exact methods resolved dozens of previously open problems with applications in investment portfolios and graphs (problems for which no solver had yet certified an optimal answer).

<h2 class="unnumbered" id="why-minlp-solvers">Why general MINLP solvers are a tough testbed</h2>

MINLP sits at the center of SECQUOIA's work and was the subject of [David's PhD thesis](https://bernalde.github.io/thesis_ai_remake/) [[16]](#ref-bernal2021thesis).
SCIP and Discopt are **general** solvers: they accept any MINLP written in a standard modeling language, regardless of application domain, without being hand-coded for one problem type.

As a general solver searches, it maintains two numbers.
The **primal value** is the objective value of the best valid decision found so far.
The **dual bound** is a mathematical limit showing that no valid decision can beat a certain objective value.
When those two numbers meet within default solver tolerances (closing the optimality gap), the solver has certified global optimality.
When a solver either closes that gap or proves that no valid decision exists (infeasibility), we say the model is **finished**.

To tighten the dual bound, solvers add **cuts**: extra inequalities that trim away parts of the search space without ever removing the true optimum.
That guarantee leaves no room for shortcuts, making solvers a harder test than two common uses of AI in research: evolving heuristic code and writing standalone proofs.
Automated code search scored on an average benchmark metric can keep a heuristic trick that fails on one edge case as long as the average rises.
A mathematical proof written only on paper never has to survive finite-precision floating-point rounding or integrate safely into a large software codebase.
Inside a general solver, both demands can be in tension: one invalid cut or rounding slip can slice off the true optimum and report a wrong answer as optimal.

Every feature added to the solver therefore has three requirements:

- **Automatic structure recognition:** inspect original algebraic equations only, never model names or family labels.
- **Numerical safety:** preserve mathematical validity for every point accepted within the solver's numerical tolerances.
- **Bounded overhead:** avoid slowing down models that lack the target structure.

Traditional MINLP solver research advances one structure, proof, implementation, and paper at a time.
We know that pace from our own work building [MindtPy](https://github.com/Pyomo/pyomo/tree/main/pyomo/contrib/mindtpy) [[9]](#ref-bernal2018mindtpy), developing regularized outer-approximation methods [[10]](#ref-kronqvist2020regularization), [[11]](#ref-bernal2022regularizations), and surveying 50 years of the field [[12]](#ref-kronqvist2026fifty).
Here, we tested whether agent swarms under one engineering protocol can run that full loop across dozens of structures and two independent solvers.

<h2 class="unnumbered" id="the-protocol">The protocol and the swarm</h2>

Each **topic** pairs a mathematical result for a class of MINLPs with a solver method.
Implementing that topic behind an on/off switch in one solver is a **feature** ([Figure 1](#research-setup)).

<figure id="research-setup" class="research-setup">
  <a class="research-diagram" href="{{ '/assets/images/minlp-solver-agent-swarms/methodology-en.png' | relative_url }}" aria-label="Open the methodology diagram at full size" title="Open the methodology diagram at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/methodology-en.webp' | relative_url }}" alt="{{ page.methodology_image_alt | escape }}" width="1200" height="630" loading="lazy" decoding="async">
  </a>
  <ol class="research-steps">
    <li>
      <span class="step-number" aria-hidden="true">01</span>
      <h3>Propose, screen, and derive.</h3>
      <p>Generate mathematical ideas, screen against slow or unfinished MINLPLib models, and write proofs with numerical-safety arguments.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">02</span>
      <h3>Implement and cross-review.</h3>
      <p>Code each feature behind a switch in SCIP and Discopt, check unchanged behavior when off, and cross-review proofs and code across models.</p>
    </li>
    <li>
      <span class="step-number" aria-hidden="true">03</span>
      <h3>Benchmark and decide.</h3>
      <p>Run paired 1,609-model MINLPLib tests with independent solution checks, require zero new wrong results, and merge on, off, or reject.</p>
    </li>
  </ol>
  <figcaption><strong>Figure 1.</strong> Three-stage topic lifecycle adapted from Figure 1 of the preprint. Ideas with too few slow targets are deferred or recorded in Supplement B; empty target lists exit as not merged; invalid math is withdrawn.</figcaption>
</figure>

Agents coordinated inside [T3 Code](https://github.com/pingdotgg/t3code), a workspace for orchestrating coding agents, using Anthropic Claude and OpenAI GPT models (exact versions appear in the preprint).
No agent session approved its own proofs, code, or borderline decisions.
Fresh agents re-derived every screened topic's proofs, numerical-safety arguments, and literature checks from scratch, and agents from a different model family reviewed proofs before coding and code before benchmarking.

Features enter our own working copies (called **forks**) of [SCIP](https://www.scipopt.org/) (a mature C solver, `[PLACEHOLDER: scip-dev URL]`) and [Discopt](https://github.com/jkitchin/discopt) (a newer Python solver with a Rust core, `[PLACEHOLDER: discopt-dev URL]`) behind on/off switches.
We are working together with the developers of both solvers to contribute these advances upstream into the main releases.
Before any benchmark runs, local tests confirm that switching a feature off reproduces the original solver identically.
Each feature also scans the algebra upfront to declare its **target** models, and heuristic tweaks without a mathematical proof are forbidden.

To evaluate each feature, we ran the unmodified baseline and the candidate build back-to-back across all 1,609 MINLPLib models (in standard AMPL format) at 1-minute and 10-minute limits on a 96-CPU Linux server at Purdue.
We thank [Can Li](https://canli1.github.io/) for sharing this machine, named **Dantzig** after [George Dantzig](https://en.wikipedia.org/wiki/George_Dantzig), inventor of the simplex method inside modern solvers and famous for solving two open problems on a blackboard after mistaking them for homework.

Running the baseline against itself measured timing noise and flagged **flaky** models, meaning instances whose outcome changes between identical runs or sits right at the time limit.
After timed runs finish, an independent checker verifies every returned solution at 17 significant digits directly against the original model file.
This matches the independent verification standard of [GAMS/Examiner](https://www.gams.com/latest/docs/S_EXAMINER.html) [[13]](#ref-gamsexaminer) expected when researchers submit new candidate solutions to MINLPLib.

Our division of labor follows the position we argued in our [September post]({{ '/ai-agents-can-already-do-research/' | relative_url }}): scientific claims should stand on transparent checks and open artifacts.
Language-model agents generated the derivations, solver code, analyses, and Supplements A and B under the protocol.
We built and revised the protocol, steered the campaign, reviewed the **83 upstream bug reports** opened across [SCIP](https://github.com/scipopt/scip/issues?q=is%3Aissue+author%3Asergey-gusev94) and [Discopt](https://github.com/jkitchin/discopt/issues?q=is%3Aissue+author%3Asergey-gusev94), and edited the paper.
We also released every proof, switch, and benchmark log openly with its verification status so anyone can inspect and use these improvements.

<h2 class="unnumbered" id="minlplib-results">What came back on MINLPLib</h2>

From many screened candidates, **56 topics** reached full benchmark decisions (52 evaluated in SCIP and 55 in Discopt).
Each feature ended in one of three states: **on by default**, **off by default** (kept in our modified solver behind an opt-in switch), or **not merged**.
Under this gate, **40 topics** are on by default in at least one solver (**34** in SCIP and **37** in Discopt), and **zero** were withdrawn for invalid mathematics.
Another **27 theoretical results with agent-checked proofs** (not yet implemented in a solver) appear in Supplement B, alongside 1,099 pages of proofs, decisions, and run records in Supplement A (`[PLACEHOLDER: minlp-bench repo URL]`).

Cross-model literature checks classified the 56 measured topics into **12** new results (10 on by default in at least one solver), **15** extensions or new combinations, and **29** known methods (including 3 applied to a new model class).
Across all 56 topics, only **2** were already running automatically in another general solver ([Figure 2](#topics-distribution)).

<figure id="topics-distribution" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-en.png' | relative_url }}" aria-label="Open the topic distribution chart at full size" title="Open the topic distribution chart at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/topics-distribution-en.webp' | relative_url }}" alt="Horizontal stacked bar charts of the 56 measured topics by primary solver mechanism and novelty label, colored by solver outcome. Specialized exact algorithms account for 27 topics and new results account for 12." width="1600" height="840" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 2.</strong> The 56 measured topics by solver mechanism (left) and novelty label (right), stacked by combined outcome (SCIP: 34 on, 5 off, 13 not merged; Discopt: 37 on, 0 off, 18 not merged). Re-rendered from Table 7 and Figure 2 of the preprint (+27 unmeasured theoretical results in Supplement B).</figcaption>
</figure>

In the paired 10-minute comparison on all 1,609 models, both final builds finish substantially more models while adding zero new wrong results or errors (Table 1).
In fact, in 1-minute combined runs on the same final commits (Supplement A, Section 3.3), both improved solvers already finish more models than their baselines finish in 10 minutes.
`SCIP-final` finishes **918** models in 1 minute (up from **800** for `SCIP-base` at 1 minute, beating its **894** at 10 minutes), and `Discopt-final` finishes **743** (up from **601** at 1 minute, beating its **662** at 10 minutes).
To compare overall speed without letting a few very long or sub-second runs dominate, solver benchmarks report a **shifted geometric mean time ratio**, where values below 1 mean faster.
At 10 minutes, `SCIP-final` reaches a ratio of **0.739** (about 26% less time) and `Discopt-final` reaches **0.708** (about 29% less time).
Many unfinished runs still find a valid feasible solution before the 10-minute limit expires; what takes longest is closing the optimality gap.
Across all 1,609 models, `SCIP-final` returns a feasible solution that passes the independent checker on **1,477** models (vs. 1,476 in `SCIP-base`, plus 3 unchanged baseline marginal cases) and `Discopt-final` on **1,322** (vs. 1,310 in `Discopt-base`), with zero checker failures in either build.

<div class="table-wrapper" role="region" aria-label="Final 600-second MINLPLib comparison" tabindex="0">
<table>
  <caption><strong>Table 1.</strong> Final 10-minute (600 s) comparison across all 1,609 MINLPLib models (Tables 1 and 6 of the preprint). <em>Finished</em> counts models proved infeasible or solved to each solver's default optimality gap (0 in SCIP within its \(10^{-9}\) numerical tolerance; \(10^{-4}\) relative or \(10^{-6}\) absolute in Discopt), split into models verified against a MINLPLib reference (<em>chk.</em>) and models where MINLPLib lacks a reference (<em>unchk.</em>). <em>Wrong / Error</em> counts are inherited unchanged from the baselines. <em>Clear losses</em> counts non-flaky baseline finishes lost or slowed by at least 2× and 5 s; <code>Discopt-final</code> finishes 795 vs. 662 (net +133) because it adds 134 new finishes and misses 1 borderline baseline finish outside the clear-loss bar. Time ratio uses a 10 s shifted geometric mean (below 1 is faster).</caption>
  <thead>
    <tr>
      <th scope="col">Solver build</th>
      <th scope="col">Finished (chk. / unchk.)</th>
      <th scope="col">Unfinished</th>
      <th scope="col">Wrong / Error</th>
      <th scope="col">New finishes</th>
      <th scope="col">Clear losses</th>
      <th scope="col">Time ratio (all / non-target)</th>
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
      <td><strong>0.739</strong> / 1.002</td>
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
      <td><strong>0.708</strong> / 1.000</td>
    </tr>
  </tbody>
</table>
</div>

Both improved solvers stay ahead of their baselines at every time budget above 1 second ([Figure 3](#minlplib-cactus)).
Per-instance runtimes show that speedups concentrate on target models, while non-target models stay right on the diagonal with time ratios of **1.002** in SCIP and **1.000** in Discopt ([Figure 4](#minlplib-scatter)).
In plain terms, 1.000 means zero slowdown and 1.002 is a 0.2% difference well inside normal timing noise, confirming that automatic structure detection adds virtually no overhead when a model lacks the target structure.

<figure id="minlplib-cactus" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus.png' | relative_url }}" aria-label="Open the MINLPLib 600-second cactus plots at full size" title="Open the MINLPLib 600-second cactus plots at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-cactus.webp' | relative_url }}" alt="Two wall-clock progress plots at a 600-second limit across 1,609 MINLPLib instances. SCIP-final finishes 991 instances compared with 894 for SCIP-base; Discopt-final finishes 795 compared with 662 for Discopt-base." width="1695" height="595" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 3.</strong> MINLPLib models finished by wall-clock time \(t\) (log scale, 600 s limit). Reproduced from Figure 3 of the preprint.</figcaption>
</figure>

<figure id="minlplib-scatter" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-scatter.png' | relative_url }}" aria-label="Open the MINLPLib per-instance scatter plots at full size" title="Open the MINLPLib per-instance scatter plots at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/minlplib-scatter.webp' | relative_url }}" alt="Two log-log scatter plots of per-instance 600-second wall-clock times for SCIP-final versus SCIP-base and Discopt-final versus Discopt-base. Filled target markers drop well below the diagonal and add 97 and 134 new finishes along the right margin, while hollow non-target markers stay close to the diagonal." width="1695" height="1000" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 4.</strong> Per-instance wall-clock times at 600 s (floored at 1 s; shaded band marks a factor of two). Filled markers are targets, hollow markers other models, and margin triangles new finishes (97 in SCIP, 134 in Discopt). Reproduced from Figure 4 of the preprint.</figcaption>
</figure>

Three patterns stand out behind those headline numbers:

- **Family concentration:** New finishes span 21 model families in `SCIP-final` and 27 in `Discopt-final`. Gains are broad, yet three structured families (`squfl`, `autocorr`, and `sssd`, together 6% of MINLPLib) supply **40%** of SCIP's and **34%** of Discopt's new finishes.
- **Dual bounds and open MINLPLib gaps:** On models still unfinished at 10 minutes, dual bounds improve more often than they worsen (**153 vs. 87** in SCIP; **286 vs. 49** in Discopt). Both default builds also certify optimality on **10** models that still listed open gaps on MINLPLib (where the best known solution and bound did not yet meet) and certify **5** unresolved models infeasible. Two newly certified optima strictly beat MINLPLib's best listed value: `tls12` (`93.8` vs. `96.8`, confirmed in exact rational arithmetic) and `sonet25v6` (`-30,820` vs. `-30,660`, adding an optimality certificate to a solution already listed in QPLIB [[7]](#ref-furini2019qplib)). On `sporttournament40`, `42`, and `44` (plus an eleventh open model, `sporttournament46`, solved by SCIP with an off-by-default switch), Mittelmann's QUBO-QPLIB benchmark [[8]](#ref-mittelmann2026qubo) already lists specialized-solver certificates, so our contribution is closing those gaps inside general solvers.
- **Architecture dependence:** Across **51** topics tested in both solvers, SCIP and Discopt reached **9** different merge outcomes. Auditing why the same mathematics behaved differently across two architectures exposed implementation bugs in both forks.

<h2 class="unnumbered" id="inside-one-discovery">What the swarm built</h2>

Consider **exact Boolean optimization** (Supplement A, Chapter 38), one of the 12 new mathematical results and now on by default in both solvers.
If you follow SECQUOIA, you know we are big fans of quadratic unconstrained binary optimization (QUBO), minimizing a quadratic cost over yes-or-no variables with no extra constraints, from building [QUBO.jl](https://github.com/JuliaQUBO/QUBO.jl) [[14]](#ref-xavier2026qubojl) to benchmarking hard binary quadratics.
In MINLPLib, the `sporttournament` models schedule a round-robin league for \(n\) teams so that as few teams as possible play two home or two away games in a row (called **breaks**).
Formulated as a max-cut problem over two decades ago by Elf, Jünger, and Rinaldi [[15]](#ref-elf2003breaks), the model uses \(N = n(n - 1)/2\) binary variables (\(N = 946\) and \(2^{946}\) possible schedules for `sporttournament44`).

The feature never reads model names.
It inspects only which pairs of binary variables multiply each other.
If the variables organize into consecutive layers where edges join only adjacent layers and each variable touches at most two neighbors per adjacent layer, those links form paths and cycles.
The solver can then optimize one layer at a time (dynamic programming) with a frontier of at most \(n/2 + 1\) variables, and a global home/away flip symmetry halves the state table to at most \(2^{n/2}\) entries.
On `sporttournament44`, the search shrinks from \(2^{946}\) combinations (vastly more than the roughly \(10^{80}\) atoms in the observable universe) to at most \(2^{22}\) (about four million) states, returning a global optimum before tree search even begins in `SCIP-final` (110.8 s) and `Discopt-final` (115.7 s).

The 56 topics span far beyond QUBOs.
Take a problem close to chemical engineering: variable-speed water pumping networks (`waterno2`, Chapter 8).
Because cubic pump-power and quadratic pressure-head equations scale together, pumping against a positive head requires power at least proportional to flow times head (\(P \ge k q H\)), yielding linear flow floors and tighter convex cuts.
Other high-impact features target facility allocation (`squfl`, Chapter 7) and shared-service queueing (`sssd`, Chapter 47).

Our method also keeps mathematically valid results out of the default build when they do not pay off in practice.
Agents derived new valid inequalities (copositive cuts for a bounded quadratic star structure, Chapter 21, labeled a new result) that tightened initial root bounds in standalone checks.
Even so, the feature stayed **not merged** in Discopt because the baseline already finished every matching model quickly.
Likewise, an exact integer-root tightening rule (Chapter 14) matched zero MINLPLib models and remained **not merged**.

<h2 class="unnumbered" id="from-loop-to-qoblib">Follow-up: taking these techniques to QOBLIB</h2>

Separately from our main manuscript on **arXiv** (`[PLACEHOLDER: arXiv URL]`) [[1]](#ref-gusev2026minlp), we applied the same style of structure-specific exact dynamic programming and iterative linear-programming relaxations to [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) [[6]](#ref-koch2025qoblib).
We submitted those results in two companion pull requests (`[PLACEHOLDER: QOBLIB PR #1 URL]`, `[PLACEHOLDER: QOBLIB PR #2 URL]`; code at `[PLACEHOLDER: SECQUOIA/qubo-dp-qoblib URL]`).

On QOBLIB's multi-period portfolio QUBOs (`06-portfolio`), symmetry across interchangeable binary copies collapses each model into exact whole-number asset counts, while a spectral lower bound rules out infeasible assignments with a wide safety margin.
Exact dynamic programming solves all **64 of 64** ten-asset models in **1.97 s combined**, closing all **38** one-hour timeouts from an archived commercial solver baseline.
For larger portfolios, a convexified linear reformulation solved with the open-source solver [HiGHS](https://highs.dev/) lifts certified optima in PR #1 from 42 to **88 of 128** (tightening all 48 open 50-asset dual bounds).
In PR #2, it also certifies **8 of 8** newly solved 200-asset optima.
In parallel, on maximum independent-set graph problems (`07-independentset`), exact dynamic programming solves **30 of 50** graphs without branch-and-bound.
On larger open graphs, a linear-programming relaxation strengthened with clique and odd-cycle cuts, verified in exact 64-bit integer arithmetic, tightens archived 2-hour dual bounds on four major graphs ([Figure 5](#qoblib-spotlight)).

<figure id="qoblib-spotlight" class="paper-results">
  <a href="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-en.png' | relative_url }}" aria-label="Open the QOBLIB follow-up results chart at full size" title="Open the QOBLIB follow-up results chart at full size">
    <img src="{{ '/assets/images/minlp-solver-agent-swarms/qoblib-spotlight-en.webp' | relative_url }}" alt="Two-panel QOBLIB follow-up chart. Left panel shows 06-portfolio certified optima rising from 42 of 128 in the archived 1-hour baseline to 88 of 128 in PR #1, plus 8 of 8 newly certified 200-asset l=1e-6 optima in PR #2. Right panel shows Certified Master LP exact int64 upper bounds tightening archived 2-hour baseline dual bounds on frb100-40, keller6, C4000-5, and sorrell7." width="1600" height="880" loading="lazy" decoding="async">
  </a>
  <figcaption><strong>Figure 5.</strong> Separate QOBLIB follow-up. Left: certified optima on <code>06-portfolio</code> (PR #1 and PR #2) vs. the archived 1-hour baseline and an earlier QOBLIB portfolio submission (PR #105). Right: exact 64-bit integer (<code>int64</code>) master LP upper bounds on four open <code>07-independentset</code> graphs vs. archived 2-hour bounds (separate hardware; cross-hardware ratios are nominal). All 382 submitted <code>.sol</code> files pass QOBLIB's Rust checkers with 0 errors (AI policy: <code>assisted</code>, audited by the authors). A separate forthcoming manuscript (<code>[PLACEHOLDER: QUBO preprocessing preprint URL]</code>) studies pairing <code>QUBOPreprocessing.jl</code> with exact DP.</figcaption>
</figure>

<h2 class="unnumbered" id="limits">Limits and what stays hard</h2>

1. **No held-out test set in MINLPLib:** Detecting structures purely from equations and verifying that unrelated models do not slow down guard against fitting parameters to specific benchmarks. Even so, all 1,609 MINLPLib models were used for screening, merge decisions, and final evaluation, with no separate held-out set and no controlled comparison against a single agent working alone. Structures absent from MINLPLib cannot earn merges here.
2. **Natural-language proofs and uncertified dual bounds:** As noted above, the MINLP proofs are cross-model natural-language checks, not Lean formalizations. Our independent checker verifies every returned primal solution against the original model file, yet general MINLP solvers still do not emit machine-checkable certificates for their dual bounds.
3. **Protocol evolution and feature interactions:** Some early 1-minute decisions predated the final baseline or solution checker, and testing features one at a time leaves combined interactions inside the final builds unmeasured.
4. **QOBLIB certification scope:** Our 10-asset dynamic programming uses exact integer arithmetic, and all 382 submitted `.sol` files pass exact-rational Rust checkers. Optimality certification on the 50- and 200-asset portfolios relies on HiGHS floating-point dual bounds (at least a 0.858-unit rounding margin on the tightest 50-asset cases). In addition, our QOBLIB runs used a single 18-core workstation (smaller than Dantzig, single-threaded for the exact DP and LP runs), while the archived commercial baselines ran on separate cluster hardware (Xeon Gold 6338), so cross-machine wall-clock comparisons are nominal.

<h2 class="unnumbered" id="what-this-changes">From single papers to usable tools</h2>

Many of the 56 measured topics in Supplement A and 27 results in Supplement B would traditionally be standalone papers.
Together, they represent years of manual research and two-solver engineering.
For us, what matters most is what leaves the page and enters usable tools for ourselves and others.
Theory and papers matter, yet on their own they rarely reach people solving real problems in energy, water, manufacturing, scheduling, finance, or other fields every day.
Our goal is for agent-driven research to ship reliable open tools that others can benefit from directly: faster solvers, upstream bug fixes, and verifiable algorithms.

The human role moves up a level toward **engineering the research system**: building broader, held-out benchmarks (our top priority), tightening verification contracts, auditing edge cases, and steering swarms toward high-impact problems.

This work was led by **Sergey Gusev** at **SECQUOIA**, built on the open-source [SCIP](https://www.scipopt.org/), [Discopt](https://github.com/jkitchin/discopt), [HiGHS](https://highs.dev/), and [QOBLIB](https://github.com/ZIB-AOPT/QOBLIB) communities.
We thank [Can Li](https://canli1.github.io/) for providing the Dantzig server, and we thank John Kitchin, Gioni Mexi, João Gonçalves, and Stefan Vigerske for their helpful earlier comments on this work.

<h2 class="unnumbered" id="links">Manuscript, code, and submissions</h2>

- **MINLP agent-swarms manuscript on arXiv:** `[PLACEHOLDER: arXiv URL]`
- **Campaign repo, protocol, run data, and Supplements A &amp; B:** `[PLACEHOLDER: minlp-bench repo URL]`
- **Solver forks:** `[PLACEHOLDER: scip-dev URL]` · `[PLACEHOLDER: discopt-dev URL]`
- **QOBLIB follow-up code and pull requests:** `[PLACEHOLDER: SECQUOIA/qubo-dp-qoblib URL]` · `[PLACEHOLDER: QOBLIB PR #1 URL]` · `[PLACEHOLDER: QOBLIB PR #2 URL]`
- **Forthcoming QUBO preprocessing manuscript:** `[PLACEHOLDER: QUBO preprocessing preprint URL]`

<h2 class="unnumbered" id="references">References</h2>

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
