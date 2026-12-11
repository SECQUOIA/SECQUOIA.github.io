---
layout: page
title: Teaching
image: assets/images/teaching.webp
description: 'Courses and Philosophy'
nav-menu: true
banner_color: style6
permalink: /teaching/
redirect_from:
  - /7-teaching.html
---

<!-- markdownlint-disable MD033 -->

<!-- One -->
<section id="overview">
 <div class="inner">
  <header class="major">
   <h2>Overview</h2>
  </header>
  <p>
   Teaching is one of the most effective ways research groups can shape society. It provides the foundation for training the next generation of engineers and scientists to address the pressing challenges of the 21<sup>st</sup> century, including climate change, sustainable energy, food security, and improved healthcare. Motivated by a strong commitment to mentorship and education, our group actively shares knowledge through courses, symposia, conferences, and outreach.
  </p>
 </div>
</section>

<!-- Two -->
<section id="topics" class="spotlights">
 <section id="philosophy">
  <a href="/teaching/philosophy.html" class="image" aria-label="Read Teaching Philosophy">
   <img src="{% link assets/images/notebook.webp %}" alt="" width="1920" height="1442" loading="lazy" decoding="async" data-position="bottom center" />
  </a>
  <div class="content">
   <div class="inner">
    <header class="major">
     <h3>Teaching Philosophy</h3>
    </header>
    <p>
     Our teaching philosophy emphasizes a <b>growth mindset</b>, fosters <b>active learning</b>, and strives to create an <b>inclusive</b> environment for all students.
    </p>
    <ul class="actions">
     <li><a href="/teaching/philosophy.html" class="button">Learn more</a></li>
    </ul>
   </div>
  </div>
 </section>

 <section id="courses">
  <a href="/teaching/courses.html" class="image" aria-label="Explore Courses">
   <img src="{% link assets/images/books2.webp %}" alt="" width="1920" height="1272" loading="lazy" decoding="async" data-position="center center" />
  </a>
  <div class="content">
   <div class="inner">
    <header class="major">
     <h3>Courses</h3>
    </header>
    <p>
     Explore the courses we currently offer and have taught in the past.
    </p>
    <ul class="actions">
     <li><a href="/teaching/courses.html" class="button">Learn more</a></li>
    </ul>
   </div>
  </div>
 </section>
</section>

<!-- Three -->
<section id="talks">
 <div class="inner">
  <header class="major">
   <h2>Talks and Tutorials</h2>
  </header>
  <p>
   Slides and material from tutorials and invited talks given by the group. Each entry links to a
   page with the abstract, the slides, and any hands-on material.
  </p>
  <ul>
   {% assign talks = site.data.talks | sort: "date" | reverse %}
   {% for talk in talks %}
   <li>
    {% if talk.kind %}<strong>{{ talk.kind }}:</strong>{% endif %}
    {% if talk.page %}<a href="{{ site.baseurl }}{{ talk.page }}">{{ talk.title }}</a>{% else %}{{ talk.title }}{% endif %}.
    {% if talk.event_url %}<a href="{{ talk.event_url }}" target="_blank" rel="noopener noreferrer">{{ talk.event }}</a>{% else %}{{ talk.event }}{% endif %},
    {% if talk.location %}{{ talk.location }}, {% endif %}{{ talk.date | date: "%-d %B %Y" }}.
    {% if talk.slides %}<a href="{{ site.baseurl }}{{ talk.slides }}" target="_blank" rel="noopener noreferrer">Slides (PDF)</a>{% endif %}{% if talk.note %} <em>({{ talk.note }})</em>{% endif %}
   </li>
   {% endfor %}
  </ul>
 </div>
</section>

<section>
 <div class="inner">
  <ul class="actions">
   <li><a href="/#launch" class="button icon fa-arrow-left">Go back to launch page</a></li>
  </ul>
 </div>
</section>
