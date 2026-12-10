# Regression test for issue #224 (Wave 2B):
# 1. Homepage (index.html) displays a dynamic Featured Research Articles & Latest News
#    section between #one and #launch with valid heading order, dates, descriptions,
#    reading times, multilingual links, recent non-featured updates, and WebP thumbnails.
# 2. News & Articles hub (3-news.html) loads deferred /assets/js/news.js in <head>,
#    keeps #news-controls hidden by default for no-JS degradation, renders accurate
#    category badges/counts and multilingual links, and preserves existing permalinks.
# 3. Long-form posts and translated articles render localized reading times without
#    duplicating author/date metadata on translated articles, plus accessible collapsible
#    Tables of Contents whose fragment links match rendered <h2 id="..."> headings.
# 4. When Node is available (and required in CI), executes test/news_js_test.js against
#    the built _site/assets/js/news.js and _site/3-news.html.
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

# 1. Homepage Featured Research Articles & Latest News
home_path = File.join(site, "index.html")
abort "Built homepage not found: #{home_path}" unless File.file?(home_path)
home = Nokogiri::HTML(File.read(home_path))

errors << "index.html: unexpected inline <style> inside <body>" unless home.css("body style").empty?
errors << "index.html: unexpected <script> inside <main>" unless home.css("main script").empty?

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
    img = card.at_css(".home-highlight-card__media img")
    errors << "index.html: featured card ##{idx + 1} missing WebP thumbnail" if img.nil? || !img["src"].to_s.end_with?(".webp")
  end

  latest_items = featured.css(".home-latest__item")
  if latest_items.empty?
    errors << "index.html: expected non-empty recent updates strip (.home-latest__item)"
  else
    latest_hrefs = latest_items.map { |li| li.at_css("a[href]")&.[]("href").to_s }
    overlap = latest_hrefs & featured_hrefs
    errors << "index.html: recent updates strip duplicates featured cards: #{overlap.inspect}" unless overlap.empty?
  end
end

# 2. News & Articles hub (3-news.html)
news_path = File.join(site, "3-news.html")
abort "Built news page not found: #{news_path}" unless File.file?(news_path)
news = Nokogiri::HTML(File.read(news_path))

errors << "3-news.html: unexpected inline <style> inside <body>" unless news.css("body style").empty?
errors << "3-news.html: unexpected <script> inside <main>" unless news.css("main script").empty?
unless news.at_css('head script[defer][src$="/assets/js/news.js"]')
  errors << "3-news.html: missing deferred /assets/js/news.js in <head>"
end
unless File.file?(File.join(site, "assets/js/news.js"))
  errors << "Built site missing assets/js/news.js"
end

news_controls = news.at_css("#news-controls")
if news_controls.nil?
  errors << "3-news.html: missing #news-controls"
else
  errors << "3-news.html: #news-controls must carry hidden attribute for no-JS degradation" unless news_controls.key?("hidden")
  expected_filters = %w[all article tutorial news]
  actual_filters = news_controls.css(".news-filter-btn").map { |b| b["data-filter"].to_s }
  unless actual_filters == expected_filters
    errors << "3-news.html: filter buttons #{actual_filters.inspect} != expected #{expected_filters.inspect}"
  end
  errors << "3-news.html: missing #news-filter-status[aria-live=\"polite\"]" unless news_controls.at_css('#news-filter-status[aria-live="polite"]')
  errors << "3-news.html: missing #news-reset-filters button" unless news_controls.at_css("button#news-reset-filters")
end
errors << "3-news.html: missing #news-empty-state[hidden]" unless news.at_css("#news-empty-state[hidden]")

tiles = news.css("article.news-tile")
errors << "3-news.html: expected >= 18 news tiles, found #{tiles.length}" if tiles.length < 18
counts_by_kind = Hash.new(0)
tiles.each_with_index do |tile, idx|
  kind = tile["data-kind"].to_s
  unless %w[article tutorial news].include?(kind)
    errors << "3-news.html: tile ##{idx + 1} has invalid data-kind #{kind.inspect}"
  end
  counts_by_kind[kind] += 1
  errors << "3-news.html: tile ##{idx + 1} missing visible category badge" unless tile.at_css(".news-tile-badge--#{kind}")
  errors << "3-news.html: tile ##{idx + 1} missing <time datetime>" unless tile.at_css("time[datetime]")
end

# Server-rendered filter counts must match actual rendered tiles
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
      errors << "3-news.html: filter button #{key} count #{count_txt.inspect} != expected \"(#{count})\""
    end
  end
end

# Multilingual articles on 3-news.html expose language indicators and translation links
article_languages = YAML.load_file(File.join(root, "_data/article_languages.yml"))
multilingual_tiles = news.css('article.news-tile[data-multilingual="true"]')
unless multilingual_tiles.length >= article_languages.length
  errors << "3-news.html: expected >= #{article_languages.length} multilingual tiles, found #{multilingual_tiles.length}"
end
multilingual_tiles.each do |tile|
  errors << "3-news.html: multilingual tile missing language count badge" unless tile.at_css(".news-tile-badge--multilingual")
  lang_links = tile.css(".news-tile-lang-link[href][lang][hreflang]")
  errors << "3-news.html: multilingual tile expected >= 2 language links, found #{lang_links.length}" if lang_links.length < 2
end

# Existing post permalinks remain intact (kind: must not alter Jekyll URLs)
%w[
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
    min_h2: 9
  },
  "ai-agents-can-already-do-research/index.html" => {
    lang: "en",
    translated: true,
    rt_re: /\A\d+\s+min read\z/,
    toc_label: "Table of contents",
    min_h2: 11
  },
  "es/ai-agents-can-already-do-research/index.html" => {
    lang: "es",
    translated: true,
    rt_re: /\A\d+\s+min de lectura\z/,
    toc_label: "Tabla de contenidos",
    min_h2: 11
  },
  "ru/ai-agents-can-already-do-research/index.html" => {
    lang: "ru",
    translated: true,
    rt_re: /\AВремя чтения:\s+\d+\s+мин\z/,
    toc_label: "Содержание",
    min_h2: 11
  },
  "gdp-configuration-search/index.html" => {
    lang: "en",
    translated: true,
    rt_re: /\A\d+\s+min read\z/,
    toc_label: "Table of contents",
    min_h2: 10
  },
  "es/gdp-configuration-search/index.html" => {
    lang: "es",
    translated: true,
    rt_re: /\A\d+\s+min de lectura\z/,
    toc_label: "Tabla de contenidos",
    min_h2: 10
  },
  "ko/gdp-configuration-search/index.html" => {
    lang: "ko",
    translated: true,
    rt_re: /\A읽는 시간 약 \d+분\z/,
    toc_label: "목차",
    min_h2: 10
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
  doc = Nokogiri::HTML(File.read(File.join(site, rel)))
  meta = doc.at_css(".post-meta")
  rt = meta&.at_css(".post-reading-time")&.text.to_s.strip
  errors << "#{rel}: short post missing reading time (#{rt.inspect})" unless rt.match?(/\A\d+\s+min read\z/)
  errors << "#{rel}: short post missing <time datetime>" unless meta&.at_css("time[datetime]")
  errors << "#{rel}: short post should not render collapsible TOC" unless doc.at_css("nav.post-toc").nil?
end

abort errors.join("\n") unless errors.empty?
puts "Verified Wave 2B homepage highlights, 3-news.html category hub (#{tiles.length} posts), and reading aids across #{long_form_specs.length} long-form pages"

# 4. Live JS behavioral suite via Node (enforced in CI, opportunistic in minimal Ruby-only containers)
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
