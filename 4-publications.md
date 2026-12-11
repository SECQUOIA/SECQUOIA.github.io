---
layout: page
title: Publications
image: assets/images/books.webp
description: 'Journal Articles, Proceedings, Books, Preprints, and Presentations'
nav-menu: true
banner_color: style3
publications_controls: true
permalink: /publications/
redirect_from:
  - /4-publications.html
  - /publications/articles.html
  - /publications/conferences.html
  - /publications/others.html
---

<!-- markdownlint-disable MD033 -->

<section id="overview">
 <div class="inner">
  <header class="major">
   <h2>Scholarly Output</h2>
  </header>
  <p>
   Peer-reviewed journal articles, conference proceedings, books and chapters, preprints, software releases, theses, and conference presentations from SECQUOIA and Prof. David E. Bernal Neira. For live citation metrics, see <a href="https://scholar.google.com/citations?user=8s6SR7YAAAAJ&amp;hl=en" target="_blank" rel="noopener noreferrer">Google Scholar</a> and <a href="https://orcid.org/0000-0002-8308-5016" target="_blank" rel="noopener noreferrer">ORCID</a>.
  </p>

  <div class="pub-controls" id="pub-controls" hidden>
   <div class="pub-filter-buttons" role="group" aria-label="Filter publications by category">
    <button type="button" class="button small pub-filter-btn" data-filter="all" aria-pressed="true"><span class="pub-filter-label">All</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Journal Article" aria-pressed="false"><span class="pub-filter-label">Journal Articles</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Conference Proceedings" aria-pressed="false"><span class="pub-filter-label">Conference Proceedings</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Preprint" aria-pressed="false"><span class="pub-filter-label">Preprints</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Book / Chapter" aria-pressed="false"><span class="pub-filter-label">Books &amp; Chapters</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Software" aria-pressed="false"><span class="pub-filter-label">Software</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Thesis" aria-pressed="false"><span class="pub-filter-label">Theses</span> <span class="pub-filter-count"></span></button>
    <button type="button" class="button small pub-filter-btn" data-filter="Presentation" aria-pressed="false"><span class="pub-filter-label">Presentations</span> <span class="pub-filter-count"></span></button>
   </div>
   <div class="pub-search-row">
    <label for="pub-search">Search</label>
    <input type="search" id="pub-search" placeholder="Filter by title, author, journal, year, or keyword..." autocomplete="off" />
    <div class="pub-toolbar-actions">
     <button type="button" class="button small pub-reset-btn" id="pub-reset-filters" hidden>Reset filters</button>
     <button type="button" class="button small pub-export-btn" id="pub-export-bib">Download filtered .bib</button>
    </div>
   </div>
   <p class="pub-filter-status" id="pub-filter-status" aria-live="polite"></p>
  </div>

  {% include publications style="apa" link=true group_by_year=true year_nav=true %}
 </div>
</section>

<section>
 <div class="inner">
  <ul class="actions">
   <li><a href="/research/" class="button">Explore Research Themes</a></li>
   <li><a href="/software/" class="button">Open-Source Software</a></li>
   <li><a href="/#launch" class="button icon fa-arrow-left">Go back to launch page</a></li>
  </ul>
 </div>
</section>
