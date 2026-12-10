---
title: Members
layout: page
description: "SECQUOIA Group Members."
image: assets/images/group2025.webp
nav-menu: true
banner_color: style2
---

<!-- markdownlint-disable MD033 -->

<section id="member-nav">
  <div class="inner">
    <nav class="toc member-toc" aria-label="Member categories">
      <h2>Jump to Section</h2>
      <ul class="member-toc__list">
        {% for group in site.data.members.groups %}
        <li><a href="#{{ group.id }}">{{ group.title }}</a></li>
        {% endfor %}
        <li><a href="#alumni">Alumni</a></li>
        <li><a href="#map">Locations</a></li>
      </ul>
      <p>Interested in joining or collaborating with SECQUOIA? See <a href="/join/">Join Us</a>.</p>
    </nav>
  </div>
</section>

{% for group in site.data.members.groups %}
{% assign member_count = group.members | size %}
{% assign use_featured = false %}
{% if group.featured or member_count == 1 %}
  {% assign use_featured = true %}
{% endif %}
<section id="{{ group.id }}" class="member-section">
  <div class="inner">
    <header class="major">
      <h2>{{ group.title }}</h2>
    </header>
    <div class="member-grid{% if use_featured %} member-grid--single{% elsif member_count == 2 %} member-grid--pair{% endif %}">
      {% for member in group.members %}
        {% include member-card.html member=member featured=use_featured %}
      {% endfor %}
    </div>
  </div>
</section>
{% endfor %}

<section id="alumni" class="member-section">
  <div class="inner">
    <header class="major">
      <h2>Alumni</h2>
    </header>
    {% for group in site.data.members.alumni %}
    <h3 class="alumni-subheading" id="{{ group.id }}">{{ group.title }}</h3>
    <ul class="alumni-list">
      {% for person in group.members %}
      {% assign has_alumni_links = false %}
      {% if person.links and (person.links.scholar or person.links.linkedin or person.links.github or person.links.orcid or person.links.website) %}
        {% assign has_alumni_links = true %}
      {% endif %}
      {% assign name_tail = person.name | slice: -1 %}
      {% assign aff_tail = person.affiliation | to_s | slice: -1 %}
      <li class="alumni-item">
        {{ person.year }}. {{ person.name }}{% unless name_tail == "." %}.{% endunless %}{% if person.affiliation %} {% if person.affiliation_url %}<a href="{{ person.affiliation_url }}" target="_blank" rel="noopener noreferrer">{{ person.affiliation }}</a>{% else %}{{ person.affiliation }}{% endif %}{% unless aff_tail == "." %}.{% endunless %}{% endif %}
        {% if has_alumni_links or person.publications_query %}
        <div class="alumni-meta-links">
          {% include member-links.html member=person list_class="icons alumni-icons" %}
          {% if person.publications_query %}
          {% assign alumni_pub_q = person.publications_query | url_encode %}
          <a href="{{ '/4-publications.html?q=' | append: alumni_pub_q | relative_url }}" class="alumni-pub-link" aria-label="Publications by {{ person.name | escape }}">Publications</a>
          {% endif %}
        </div>
        {% endif %}
      </li>
      {% endfor %}
    </ul>
    {% endfor %}
  </div>
</section>

<section id="map" class="member-section">
  <div class="inner">
    <header class="major">
      <h2>Our Members' Locations</h2>
    </header>
    <div class="map-embed">
      <iframe
        src="https://www.google.com/maps/d/u/0/embed?mid=1ZXM37lZ9Srrh5txcAA3a-oaURN0XbCw"
        width="100%"
        height="450"
        allowfullscreen=""
        loading="lazy"
        referrerpolicy="no-referrer-when-downgrade"
        title="Map of SECQUOIA Group Members' Locations">
      </iframe>
    </div>
  </div>
</section>
