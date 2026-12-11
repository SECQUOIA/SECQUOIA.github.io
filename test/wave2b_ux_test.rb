# Regression test for issue #224 (Wave 2B):
# 1. Homepage (index.html) displays a dynamic Featured Research Articles & Latest News
#    section between #one and #launch with valid heading order, dates, descriptions,
#    reading times, multilingual links, recent non-featured updates, WebP thumbnails,
#    and preserved /assets/images/group2025.jpg OG/Twitter image.
# 2. News & Articles hub (news/index.html) loads deferred /assets/js/news.js in <head>,
#    keeps #news-controls hidden by default for no-JS degradation, renders accurate
#    category badges/counts and multilingual links, and preserves existing permalinks.
# 3. Long-form posts and translated articles render localized reading times without
#    duplicating author/date metadata on translated articles, plus accessible collapsible
#    Tables of Contents whose fragment links match rendered <h2 id="..."> headings,
#    while 404.html omits post metadata and TOC.
# 4. Liquid include fixtures verify featured-post deterministic fallback (0 and 1 featured),
#    TOC threshold/override branches (< 4, >= 4, toc: true, toc: false), and Korean reading
#    speed calibration.
# 5. When Node is available (and required in CI), executes test/news_js_test.js against
#    the built _site/assets/js/news.js and _site/news/index.html.
require "jekyll"
require "nokogiri"
require "open3"
require "yaml"

root = File.expand_path("..", __dir__)
site = ARGV[0] ? File.expand_path(ARGV[0]) : File.join(root, "_site")
errors = []

css_path = File.join(site, "assets/css/main.css")
abort "Built stylesheet not found: #{css_path}" unless File.file?(css_path)
css = File.read(css_path)

%w[
  .home-highlights
  .home-highlight-card
  .news-controls
  .news-filter-btn
  .news-tile-badge
  .post-toc
  .post-reading-time
].each do |selector|
  errors << "assets/css/main.css: missing compiled selector #{selector}" unless css.include?(selector)
end

unless css.match?(/\.news-tile\[hidden\][^{]*\{[^}]*display:\s*none\s*!important/)
  errors << "assets/css/main.css: missing display:none !important rule for .news-tile[hidden]"
end

# 1. Homepage Featured Research Articles & Latest News
home_path = File.join(site, "index.html")
abort "Built homepage not found: #{home_path}" unless File.file?(home_path)
home = Nokogiri::HTML(File.read(home_path))

errors << "index.html: unexpected inline <style> inside <body>" unless home.css("body style").empty?
errors << "index.html: unexpected <script> inside <main>" unless home.css("main script").empty?

%w[og:image twitter:image].each do |prop|
  val = home.at_css(%(head meta[property="#{prop}"]))&.[]("content").to_s
  unless val.end_with?("/assets/images/group2025.jpg")
    errors << "index.html: expected #{prop} to end with /assets/images/group2025.jpg, got #{val.inspect}"
  end
end

main_sections = home.css("main#main > section[id]").map { |s| s["id"] }
one_idx = main_sections.index("one")
featured_idx = main_sections.index("featured")
launch_idx = main_sections.index("launch")
if featured_idx.nil?
  errors << "index.html: missing <section id=\"featured\"> inside <main>"
elsif one_idx.nil? || launch_idx.nil? || !(one_idx < featured_idx && featured_idx < launch_idx)
  errors << "index.html: expected #featured between #one and #launch, got sections #{main_sections.inspect}"
end

featured = home.at_css("section#featured")
if featured
  h2 = featured.at_css("h2")
  if h2.nil? || !h2.text.include?("Featured Research Articles")
    errors << "index.html: #featured missing expected <h2> heading"
  end

  cards = featured.css("article.home-highlight-card")
  errors << "index.html: expected 3 featured cards in #featured, found #{cards.length}" unless cards.length == 3
  featured_hrefs = []
  cards.each_with_index do |card, idx|
    link = card.at_css("h3 a[href]")
    if link.nil? || link.text.strip.empty?
      errors << "index.html: featured card ##{idx + 1} missing <h3><a href> title link"
    else
      featured_hrefs << link["href"].to_s
    end
    errors << "index.html: featured card ##{idx + 1} missing <time datetime>" unless card.at_css("time[datetime]")
    desc = card.at_css(".home-highlight-card__desc")
    errors << "index.html: featured card ##{idx + 1} missing description" if desc.nil? || desc.text.strip.empty?
    rt = card.at_css(".home-highlight-card__reading-time")
    errors << "index.html: featured card ##{idx + 1} missing reading time" if rt.nil? || !rt.text.match?(/\d+\s+min read/)
    meta_text = card.at_css(".home-highlight-card__meta")&.text.to_s
    if meta_text.match?(/Article[A-Z]|20\d\d\d+\s+min/)
      errors << "index.html: featured card ##{idx + 1} metadata concatenates adjacent tokens without whitespace (#{meta_text.inspect})"
    end
    img = card.at_css(".home-highlight-card__media img")
    errors << "index.html: featured card ##{idx + 1} missing WebP thumbnail" if img.nil? || !img["src"].to_s.end_with?(".webp")
    card.css(".post-lang-pill").each do |pill|
      aria = pill["aria-label"].to_s
      visible = pill.text.strip
      unless !aria.empty? && aria.start_with?(visible)
        errors << "index.html: featured card ##{idx + 1} language pill #{visible.inspect} missing contextual aria-label starting with visible label"
      end
    end
  end

  latest_list = featured.at_css('ul.home-latest__list[aria-labelledby="home-latest-label"]')
  errors << "index.html: missing ul.home-latest__list[aria-labelledby=\"home-latest-label\"]" unless latest_list
  latest_items = featured.css(".home-latest__item")
  if latest_items.empty?
    errors << "index.html: expected non-empty recent updates strip (.home-latest__item)"
  else
    latest_hrefs = latest_items.map { |li| li.at_css("a[href]")&.[]("href").to_s }
    overlap = latest_hrefs & featured_hrefs
    errors << "index.html: recent updates strip duplicates featured cards: #{overlap.inspect}" unless overlap.empty?
  end
end

# 2. News & Articles hub (news/index.html)
news_path = File.join(site, "news/index.html")
abort "Built news page not found: #{news_path}" unless File.file?(news_path)
news = Nokogiri::HTML(File.read(news_path))

errors << "news/index.html: unexpected inline <style> inside <body>" unless news.css("body style").empty?
errors << "news/index.html: unexpected <script> inside <main>" unless news.css("main script").empty?
unless news.at_css('head script[defer][src$="/assets/js/news.js"]')
  errors << "news/index.html: missing deferred /assets/js/news.js in <head>"
end
unless File.file?(File.join(site, "assets/js/news.js"))
  errors << "Built site missing assets/js/news.js"
end
unless news.at_css("section#two.tiles.news-tiles")
  errors << "news/index.html: missing <section id=\"two\" class=\"tiles news-tiles\">"
end

news_controls = news.at_css("#news-controls")
if news_controls.nil?
  errors << "news/index.html: missing #news-controls"
else
  errors << "news/index.html: #news-controls must carry hidden attribute for no-JS degradation" unless news_controls.key?("hidden")
  expected_filters = %w[all article tutorial news]
  filter_btns = news_controls.css(".news-filter-btn")
  actual_filters = filter_btns.map { |b| b["data-filter"].to_s }
  unless actual_filters == expected_filters
    errors << "news/index.html: filter buttons #{actual_filters.inspect} != expected #{expected_filters.inspect}"
  end
  filter_btns.each do |btn|
    errors << "news/index.html: filter button #{btn['data-filter'].inspect} missing aria-controls=\"two\"" unless btn["aria-controls"] == "two"
  end
  errors << "news/index.html: missing #news-filter-status[aria-live=\"polite\"]" unless news_controls.at_css('#news-filter-status[aria-live="polite"]')
  errors << "news/index.html: missing button#news-reset-filters[hidden]" unless news_controls.at_css("button#news-reset-filters[hidden]")
end
errors << "news/index.html: missing #news-empty-state[hidden]" unless news.at_css("#news-empty-state[hidden]")

tiles = news.css("section#two article.news-tile")
errors << "news/index.html: expected >= 18 news tiles, found #{tiles.length}" if tiles.length < 18
counts_by_kind = Hash.new(0)
tiles.each_with_index do |tile, idx|
  kind = tile["data-kind"].to_s
  unless %w[article tutorial news].include?(kind)
    errors << "news/index.html: tile ##{idx + 1} has invalid data-kind #{kind.inspect}"
  end
  counts_by_kind[kind] += 1
  errors << "news/index.html: tile ##{idx + 1} missing visible category badge" unless tile.at_css(".news-tile-badge--#{kind}")
  errors << "news/index.html: tile ##{idx + 1} missing <time datetime>" unless tile.at_css("time[datetime]")
  img = tile.at_css(".image img")
  errors << "news/index.html: decorative tile ##{idx + 1} image should use empty alt=\"\"" if img && !img["alt"].to_s.empty?
end

if news_controls
  expected_counts = {
    "all" => tiles.length,
    "article" => counts_by_kind["article"],
    "tutorial" => counts_by_kind["tutorial"],
    "news" => counts_by_kind["news"]
  }
  expected_counts.each do |key, count|
    btn = news_controls.at_css(".news-filter-btn[data-filter=\"#{key}\"]")
    count_txt = btn&.at_css(".news-filter-count")&.text.to_s.strip
    unless count_txt == "(#{count})"
      errors << "news/index.html: filter button #{key} count #{count_txt.inspect} != expected \"(#{count})\""
    end
  end
end

article_languages = YAML.load_file(File.join(root, "_data/article_languages.yml"))
multilingual_tiles = news.css('article.news-tile[data-multilingual="true"]')
unless multilingual_tiles.length >= article_languages.length
  errors << "news/index.html: expected >= #{article_languages.length} multilingual tiles, found #{multilingual_tiles.length}"
end
multilingual_tiles.each do |tile|
  errors << "news/index.html: multilingual tile missing language count badge" unless tile.at_css(".news-tile-badge--multilingual")
  lang_links = tile.css(".news-tile-lang-link[href][lang][hreflang]")
  errors << "news/index.html: multilingual tile expected >= 2 language links, found #{lang_links.length}" if lang_links.length < 2
  lang_links.each do |link|
    aria = link["aria-label"].to_s
    visible = link.text.strip
    unless !aria.empty? && aria.start_with?(visible)
      errors << "news/index.html: multilingual link #{visible.inspect} missing contextual aria-label starting with visible label"
    end
  end
end

# Existing post permalinks remain intact (kind: must not alter Jekyll URLs)
%w[
  news/index.html
  3-news.html
  2026/08/19/hda-revisited.html
  2026/09/21/CBCTQ-2026-Tutorial.html
  2026/07/14/IFORS-2026-Tutorial.html
  2026/07/14/Rising-Star-Professorship.html
  ai-agents-can-already-do-research/index.html
  gdp-configuration-search/index.html
].each do |rel|
  errors << "Expected existing permalink to remain built: #{rel}" unless File.file?(File.join(site, rel))
end

# 3. Long-form reading aids: localized reading time + collapsible TOC + non-duplicated byline
long_form_specs = {
  "2026/08/19/hda-revisited.html" => {
    lang: "en",
    translated: false,
    rt_re: /\A\d+\s+min read\z/,
    toc_label: "Table of contents",
    min_h2: 4
  },
  "ai-agents-can-already-do-research/index.html" => {
    lang: "en",
    translated: true,
    rt_re: /\A\d+\s+min read\z/,
    toc_label: "Table of contents",
    min_h2: 4
  },
  "es/ai-agents-can-already-do-research/index.html" => {
    lang: "es",
    translated: true,
    rt_re: /\A\d+\s+min de lectura\z/,
    toc_label: "Tabla de contenidos",
    min_h2: 4
  },
  "ru/ai-agents-can-already-do-research/index.html" => {
    lang: "ru",
    translated: true,
    rt_re: /\AВремя чтения:\s+\d+\s+мин\z/,
    toc_label: "Содержание",
    min_h2: 4
  },
  "gdp-configuration-search/index.html" => {
    lang: "en",
    translated: true,
    rt_re: /\A\d+\s+min read\z/,
    toc_label: "Table of contents",
    min_h2: 4
  },
  "es/gdp-configuration-search/index.html" => {
    lang: "es",
    translated: true,
    rt_re: /\A\d+\s+min de lectura\z/,
    toc_label: "Tabla de contenidos",
    min_h2: 4
  },
  "ko/gdp-configuration-search/index.html" => {
    lang: "ko",
    translated: true,
    rt_re: /\A읽는 시간 약 \d+분\z/,
    toc_label: "목차",
    min_h2: 4
  }
}

long_form_specs.each do |rel, spec|
  page_path = File.join(site, rel)
  unless File.file?(page_path)
    errors << "#{rel}: built page missing"
    next
  end
  doc = Nokogiri::HTML(File.read(page_path))

  meta = doc.at_css(".post-meta")
  rt = meta&.at_css(".post-reading-time")&.text.to_s.strip
  unless rt.match?(spec[:rt_re])
    errors << "#{rel}: reading time #{rt.inspect} did not match #{spec[:rt_re].inspect}"
  end

  if spec[:translated]
    unless meta&.css("time").nil? || meta.css("time").empty?
      errors << "#{rel}: translated article .post-meta should not duplicate publication <time>"
    end
  else
    errors << "#{rel}: non-translated post .post-meta missing <time datetime>" unless meta&.at_css("time[datetime]")
    errors << "#{rel}: non-translated post .post-meta missing .post-kind-badge" unless meta&.at_css(".post-kind-badge")
  end

  toc_nav = doc.at_css("nav.post-toc")
  if toc_nav.nil?
    errors << "#{rel}: missing collapsible TOC <nav class=\"post-toc\">"
    next
  end
  unless toc_nav["aria-label"] == spec[:toc_label]
    errors << "#{rel}: TOC aria-label #{toc_nav['aria-label'].inspect} != expected #{spec[:toc_label].inspect}"
  end
  details = toc_nav.at_css("details.post-toc__details")
  if details.nil?
    errors << "#{rel}: TOC missing <details class=\"post-toc__details\">"
    next
  end
  errors << "#{rel}: TOC <details> should start collapsed (no open attribute)" if details.key?("open")
  errors << "#{rel}: TOC missing <summary>" unless details.at_css("summary.post-toc__summary")

  toc_hrefs = details.css("ol.post-toc__list a[href]").map { |a| a["href"].to_s }
  content_h2_ids = doc.css("main#main section#one h2[id]").map { |h| "##{h['id']}" }
  if content_h2_ids.length < spec[:min_h2]
    errors << "#{rel}: expected >= #{spec[:min_h2]} <h2 id> headings, found #{content_h2_ids.length}"
  end
  unless toc_hrefs == content_h2_ids
    errors << "#{rel}: TOC hrefs #{toc_hrefs.inspect} != rendered h2 IDs #{content_h2_ids.inspect}"
  end
end

# Short posts (< 4 h2 headings) show reading time + date + kind badge, and omit TOC
%w[
  2026/09/21/CBCTQ-2026-Tutorial.html
  2026/07/14/Rising-Star-Professorship.html
].each do |rel|
  page_path = File.join(site, rel)
  unless File.file?(page_path)
    errors << "#{rel}: short post missing"
    next
  end
  doc = Nokogiri::HTML(File.read(page_path))
  meta = doc.at_css(".post-meta")
  rt = meta&.at_css(".post-reading-time")&.text.to_s.strip
  errors << "#{rel}: short post missing reading time (#{rt.inspect})" unless rt.match?(/\A\d+\s+min read\z/)
  errors << "#{rel}: short post missing <time datetime>" unless meta&.at_css("time[datetime]")
  errors << "#{rel}: short post should not render collapsible TOC" unless doc.at_css("nav.post-toc").nil?
end

# 404 utility page must never render post metadata or TOC
not_found_path = File.join(site, "404.html")
if File.file?(not_found_path)
  nf = Nokogiri::HTML(File.read(not_found_path))
  errors << "404.html: must not render .post-meta" unless nf.at_css(".post-meta").nil?
  errors << "404.html: must not render nav.post-toc" unless nf.at_css("nav.post-toc").nil?
else
  errors << "404.html: missing built 404 page"
end

# 4. Direct Liquid include fixture tests for fallback, TOC boundaries, and Korean WPM
jekyll_site = Jekyll::Site.new(Jekyll.configuration("source" => root, "quiet" => true))

$fixture_seq = 0
def render_include(jekyll_site, markup, context)
  $fixture_seq += 1
  tpl = jekyll_site.liquid_renderer.file("wave2b-fixture-#{$fixture_seq}").parse(markup)
  tpl.render!(context, registers: { site: jekyll_site })
end

sample_posts = (1..6).map do |i|
  {
    "title" => "Post #{i}",
    "url" => "/post-#{i}/",
    "description" => "Summary #{i}",
    "kind" => i == 1 ? "article" : "news",
    "featured" => false,
    "date" => Time.utc(2026, 12, 10 - i),
    "content" => "<p>#{'word ' * 120}</p>"
  }
end

# 4a. Zero featured posts -> falls back deterministically to 3 newest + next 3 in latest updates
zero_feat_html = render_include(jekyll_site, "{% include featured-highlights.html %}", { "site" => { "posts" => sample_posts, "data" => { "article_languages" => {} } } })
zero_feat_doc = Nokogiri::HTML.fragment(zero_feat_html)
zero_cards = zero_feat_doc.css("article.home-highlight-card h3 a").map { |a| a["href"] }
zero_latest = zero_feat_doc.css(".home-latest__item a").map { |a| a["href"] }
unless zero_cards == %w[/post-1/ /post-2/ /post-3/] && zero_latest == %w[/post-4/ /post-5/ /post-6/]
  errors << "featured-highlights.html 0-featured fallback unexpected: cards=#{zero_cards.inspect}, latest=#{zero_latest.inspect}"
end

# 4b. One featured post (Post 5) -> featured first, backfilled with Post 1 and Post 2
one_feat_posts = sample_posts.map { |p| p.merge("featured" => p["url"] == "/post-5/") }
one_feat_html = render_include(jekyll_site, "{% include featured-highlights.html %}", { "site" => { "posts" => one_feat_posts, "data" => { "article_languages" => {} } } })
one_feat_doc = Nokogiri::HTML.fragment(one_feat_html)
one_cards = one_feat_doc.css("article.home-highlight-card h3 a").map { |a| a["href"] }
one_latest = one_feat_doc.css(".home-latest__item a").map { |a| a["href"] }
unless one_cards == %w[/post-5/ /post-1/ /post-2/] && one_latest == %w[/post-3/ /post-4/ /post-6/]
  errors << "featured-highlights.html 1-featured backfill unexpected: cards=#{one_cards.inspect}, latest=#{one_latest.inspect}"
end

# 4c. TOC boundaries: 3 h2 (default -> omit), 4 h2 (default -> show), 2 h2 (toc: true -> show), 5 h2 (toc: false -> omit)
make_h2 = ->(n) { (1..n).map { |k| %(<h2 id="s#{k}">Section #{k}</h2><p>Body</p>) }.join }
toc_3_default = render_include(jekyll_site, '{% include post-toc.html html=page.html lang="en" toc=page.toc %}', { "page" => { "html" => make_h2.call(3), "toc" => nil } })
toc_4_default = render_include(jekyll_site, '{% include post-toc.html html=page.html lang="en" toc=page.toc %}', { "page" => { "html" => make_h2.call(4), "toc" => nil } })
toc_2_opt_in  = render_include(jekyll_site, '{% include post-toc.html html=page.html lang="en" toc=page.toc %}', { "page" => { "html" => make_h2.call(2), "toc" => true } })
toc_5_opt_out = render_include(jekyll_site, '{% include post-toc.html html=page.html lang="en" toc=page.toc %}', { "page" => { "html" => make_h2.call(5), "toc" => false } })

errors << "post-toc.html: expected no TOC for 3 h2 headings by default" unless toc_3_default.strip.empty?
errors << "post-toc.html: expected TOC with 4 links for 4 h2 headings" unless Nokogiri::HTML.fragment(toc_4_default).css(".post-toc__item a").length == 4
errors << "post-toc.html: expected TOC with 2 links for toc: true" unless Nokogiri::HTML.fragment(toc_2_opt_in).css(".post-toc__item a").length == 2
errors << "post-toc.html: expected toc: false to suppress TOC" unless toc_5_opt_out.strip.empty?

# 4d. Reading-time calibration (Korean 140 eojeols/min vs English 200 wpm, minimum 1 min)
ko_150 = render_include(jekyll_site, '{% include reading-time.html content=page.c lang="ko" %}', { "page" => { "c" => "단어 " * 150 } }).strip
en_150 = render_include(jekyll_site, '{% include reading-time.html content=page.c lang="en" %}', { "page" => { "c" => "word " * 150 } }).strip
en_min = render_include(jekyll_site, '{% include reading-time.html content=page.c lang="en" %}', { "page" => { "c" => "short" } }).strip
errors << "reading-time.html: expected 150 Korean tokens -> 2 min, got #{ko_150.inspect}" unless ko_150 == "읽는 시간 약 2분"
errors << "reading-time.html: expected 150 English words -> 1 min, got #{en_150.inspect}" unless en_150 == "1 min read"
errors << "reading-time.html: expected minimum 1 min read, got #{en_min.inspect}" unless en_min == "1 min read"

abort errors.join("\n") unless errors.empty?
puts "Verified Wave 2B homepage highlights, news/index.html category hub (#{tiles.length} posts), reading aids across #{long_form_specs.length} long-form pages, and Liquid fallback/TOC/WPM fixtures"

# 5. Live JS behavioral suite via Node (enforced in CI, opportunistic in minimal Ruby-only containers)
node_bin = ENV["PATH"].to_s.split(File::PATH_SEPARATOR).map { |d| File.join(d, "node") }.find { |p| File.executable?(p) }
js_test = File.join(root, "test/news_js_test.js")
if node_bin
  out, err, status = Open3.capture3(node_bin, js_test, site)
  puts out unless out.empty?
  unless status.success?
    abort "news_js_test.js failed (exit=#{status.exitstatus}):\n#{err}"
  end
elsif ENV["CI"] == "true" || ENV["REQUIRE_NODE"] == "1"
  abort "Node.js is required in CI to execute #{js_test}, but 'node' was not found on PATH"
else
  puts "Note: 'node' not found in this container; run `node test/news_js_test.js _site` on host to verify live JS behavior"
end
