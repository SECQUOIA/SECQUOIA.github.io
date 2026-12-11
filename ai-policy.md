---
layout: mdpage
title: AI-Use Policy
permalink: /ai-policy/
description: 'Responsible, transparent, and verifiable use of AI tools in SECQUOIA research and group work'
image: assets/images/ideas.webp
nav-menu: false
show_tile: false
banner_color: style4
---

<!-- markdownlint-disable MD033 -->

SECQUOIA studies and builds AI-assisted methods for mathematical optimization, process systems engineering, and scientific software. Because AI tools are part of our research landscape, we expect group members to use them deliberately, transparently, and rigorously—never as a substitute for scientific understanding or human accountability.

**Precedence rule:** Whenever a stricter rule applies—from **Purdue University**, an academic **course** or instructor, a **funding sponsor**, an external **collaborator** or NDA/data-use agreement, a **conference/journal venue**, or a **publisher**—that stricter rule always takes precedence over this policy without exception.

## Appropriate Uses of AI Tools

AI assistants, coding agents, and language models may be used to support research and group workflows when permitted by applicable external rules, including:

- **Software engineering and experimentation:** drafting boilerplate, refactoring, writing unit tests, debugging, profiling, and automating benchmark harnesses.
- **Mathematical and modeling exploration:** brainstorming proof strategies, testing counterexamples, checking algebraic derivations, and exploring formulations—subject to independent verification.
- **Writing, editing, and translation:** improving grammar, clarity, structure, and accessibility of human-authored prose, slides, documentation, and multilingual translations, as well as supporting early brainstorming and outlining when transparently disclosed.
- **Literature and synthesis aids:** organizing notes, generating reading summaries, and finding candidate references—provided every cited paper is read and verified directly from the primary source.

AI tools must **not** be used to fabricate or alter data, experimental results, solver outputs, or citations, nor to bypass coursework assessments or institutional policies. In peer review, referee judgments must be the reviewer's own; AI tools must not be used to draft or evaluate confidential referee critiques or grant reviews unless explicitly permitted by the venue or funding agency.

## Human Responsibility and Verification

Human authors and researchers remain **fully accountable** for every mathematical statement, experimental number, line of code, figure, and reference produced with AI assistance:

- **Mathematical claims and proofs:** verify every assumption, bound, edge case, and proof step independently (or via a formal proof checker).
- **Generated code and benchmarks:** review, test, and benchmark AI-generated code with the same rigor applied to human-written code; do not merge code you do not understand or cannot defend.
- **Citations and factual claims:** verify every bibliographic record, DOI/arXiv identifier, and attributed claim directly against the original source; never rely on unverified model memory.

## Reproducibility and Provenance

When AI tools materially participate in generating research code, experimental pipelines, proofs, or empirical benchmarks (including studies in which AI models or agent systems are themselves the object of evaluation), record sufficient provenance to support audit and replication:

- **Model and tool identity:** record the AI tool/model name, provider, version or snapshot identifier, date of use, and key configuration settings (such as temperature, sampling parameters, random seeds, or agent harness/workflow configuration).
- **Execution context:** preserve prompts or instructions (when non-confidential), scripts, software environments, solver versions, and pinned repository commits.

## Confidentiality and Sensitive Information

Do **not** enter restricted or sensitive material into external or third-party AI services unless the service is explicitly approved for that data classification and permitted by all governing agreements. Locally hosted or self-hosted models remain bound by all applicable data-use agreements, IRB, FERPA, and export-control terms.

- **Confidential peer-review materials:** **never** upload manuscripts under confidential peer review or grant proposals under merit review to any external AI tool unless the venue or funding agency explicitly permits it.
- **Unpublished manuscripts and collaborator drafts:** do not upload unpublished group manuscripts or collaborator drafts to tools that retain or train on user inputs, and obtain co-author consent before sharing collaborative drafts with any external AI service.
- **Proprietary, IP, and sponsor data:** never share industrial partner datasets, unfiled patentable inventions, trade secrets, licensed solver internals, or export-controlled material with unapproved AI tools.
- **Private, educational, and security-sensitive data:** never input student records or student coursework submissions (FERPA), human-subjects/clinical data (IRB/HIPAA), credentials, API keys, or private personnel information into unapproved AI tools. When using agentic coding tools with terminal or filesystem access, scope workspace permissions carefully and keep secrets (such as `.env` files or tokens) and restricted datasets out of agent-accessible directories.

When unsure whether data or a tool is approved, ask Prof. Bernal Neira or check Purdue's institutional guidance before uploading anything.

## Disclosure, Attribution, and Authorship

- **Authorship:** AI tools do not meet scholarly authorship criteria and must **not** be listed as co-authors on papers, theses, or proposals.
- **Transparent disclosure:** when AI tools play a substantive role in research ideation, proof exploration, code generation, analysis, or writing, disclose the AI tool/model name and version (where appropriate) along with its role and scope in the manuscript, appendix, grant proposal, sponsor progress report, or repository documentation in accordance with venue, publisher, and funding-agency guidelines.
- **Internal group transparency:** be candid with Prof. Bernal Neira, collaborators, and labmates about where AI assistance was used—especially during code review, paper drafting, and group meetings—so reviewers know where extra verification is warranted.
- **Licensing and attribution:** ensure AI-assisted code and text respect open-source licenses and properly attribute prior human work.

## External and Institutional Compliance

Before using AI tools on any project, verify and follow all governing requirements, including:

- **Purdue University** academic integrity, data-security, intellectual-property, and IT/AI guidance;
- **Course syllabi and instructor rules:** for coursework, exams, and teaching assignments, the course instructor's rules always govern—AI assistance permitted for research above is not permitted in a course unless affirmatively allowed by the syllabus or instructor, and teaching assistants or graders must never upload student submissions to unapproved AI tools or grade with AI without instructor approval;
- **Sponsors and collaborators** (federal agencies, national laboratories, and industrial partners);
- **Publishers, conferences, funding agencies, and peer-review venues** (both as an author and as a referee/panelist—confidential review manuscripts and grant proposals must not be uploaded to unapproved external AI tools).

As stated in the precedence rule above, whenever any governing requirement is stricter than this document, follow the stricter requirement.

## Review and Evolution

AI capabilities, benchmark standards, and institutional policies evolve rapidly. SECQUOIA reviews this policy at least **annually** (and sooner when Purdue, sponsor, or major venue policies change) with input from lab members. Suggestions and revisions are welcome through group discussion or a pull request on the [SECQUOIA website repository](https://github.com/SECQUOIA/SECQUOIA.github.io).

<ul class="actions">
  <li><a href="/join/" class="button">Join Us</a></li>
  <li><a href="/mission/" class="button">Mission &amp; Vision</a></li>
  <li><a href="/#launch" class="button icon fa-arrow-left">Go back to launch page</a></li>
</ul>
