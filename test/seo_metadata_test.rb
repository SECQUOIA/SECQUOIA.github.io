# Regression test for issue #222:
# 1. No built page may place <link rel="stylesheet"> inside <body>; article pages
#    load article.css in <head> and ai-agents-research.css remains built as a shim.
# 2. BlogPosting JSON-LD must preserve page.author as Person entries on authored
#    articles and fall back to ResearchOrganization (SECQUOIA) when omitted.
# 3. Translated articles must emit og:locale and og:locale:alternate tags.
# 4. Default og:image on index.html must be <= 400 KB and ResearchOrganization.logo
#    must reference a dedicated logo asset rather than the group photo.
# 5. Atom feed _site/feed.xml must exist, parse as valid XML with all posts,
#    and be advertised in <head>.
require "json"
require "nokogiri"
require "rexml/document"
require "uri"

site_dir = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("../_site", __dir__)
repo_root = File.expand_path("..", __dir__)
html_files = Dir.glob(File.join(site_dir, "**/*.html")).sort
abort "No HTML files found in #{site_dir}" if html_files.empty?

errors = []

# 1. No <link rel="stylesheet"> inside <body>, and every JSON-LD block parses cleanly.
html_files.each do |path|
  rel = path.sub("#{site_dir}/", "")
  doc = Nokogiri::HTML(File.read(path))
  next if doc.at_css('meta[http-equiv="refresh"]')
  body_css = doc.css('body link[rel="stylesheet"]')
  unless body_css.empty?
    hrefs = body_css.map { |el| el["href"] }.join(", ")
    errors << "#{rel}: found <link rel=\"stylesheet\"> inside <body> (#{hrefs})"
  end
  doc.css('script[type="application/ld+json"]').each_with_index do |script, idx|
    JSON.parse(script.text)
  rescue JSON::ParserError => e
    errors << "#{rel}: invalid JSON-LD block ##{idx + 1}: #{e.message}"
  end
end

# Compatibility shim ai-agents-research.css and shared article.css must both be built.
%w[assets/css/article.css assets/css/ai-agents-research.css].each do |css_rel|
  css_path = File.join(site_dir, css_rel)
  if !File.file?(css_path) || File.size(css_path).zero?
    errors << "#{css_rel}: expected non-empty built stylesheet"
  end
end

# 2. BlogPosting JSON-LD honors page.author as Person entries on authored articles
#    and falls back to ResearchOrganization: SECQUOIA when omitted.
authored_expectations = {
  "ai-agents-can-already-do-research/index.html" => ["Sergey Gusev", "David E. Bernal Neira"],
  "es/ai-agents-can-already-do-research/index.html" => ["Sergey Gusev", "David E. Bernal Neira"],
  "ru/ai-agents-can-already-do-research/index.html" => ["Сергей Гусев", "Давид Э. Бернал Нейра"],
  "gdp-configuration-search/index.html" => ["Albert Joon Lee", "Woosik Kim", "David E. Bernal Neira"],
  "es/gdp-configuration-search/index.html" => ["Albert Joon Lee", "Woosik Kim", "David E. Bernal Neira"],
  "ko/gdp-configuration-search/index.html" => ["Albert Joon Lee", "Woosik Kim", "David E. Bernal Neira"]
}
authored_expectations.each do |rel, expected_names|
  doc = Nokogiri::HTML(File.read(File.join(site_dir, rel)))
  unless doc.at_css('head link[rel="stylesheet"][href$="/assets/css/article.css"]')
    errors << "#{rel}: expected /assets/css/article.css stylesheet in <head>"
  end
  ld_blocks = doc.css('script[type="application/ld+json"]').map { |s| JSON.parse(s.text) }
  blog = ld_blocks.find { |b| b["@type"] == "BlogPosting" }
  if blog.nil?
    errors << "#{rel}: missing BlogPosting JSON-LD"
    next
  end
  raw_author = blog["author"]
  authors = raw_author.is_a?(Array) ? raw_author : [raw_author].compact
  if authors.any? { |a| !a.is_a?(Hash) || a["@type"] != "Person" }
    errors << "#{rel}: expected Person entries for BlogPosting author, got #{raw_author.inspect}"
  end
  author_names = authors.map { |a| a.is_a?(Hash) ? a["name"].to_s : a.to_s }
  expected_names.each do |name|
    unless author_names.any? { |actual| actual.include?(name) }
      errors << "#{rel}: BlogPosting JSON-LD author #{author_names.inspect} omits #{name.inspect}"
    end
  end
end

# Post without page.author falls back to ResearchOrganization: SECQUOIA.
hda_path = File.join(site_dir, "2026/08/19/hda-revisited.html")
if File.file?(hda_path)
  hda_doc = Nokogiri::HTML(File.read(hda_path))
  hda_blog = hda_doc.css('script[type="application/ld+json"]').map { |s| JSON.parse(s.text) }.find { |b| b["@type"] == "BlogPosting" }
  if hda_blog.nil? || hda_blog.dig("author", "@type") != "ResearchOrganization" || hda_blog.dig("author", "name") != "SECQUOIA"
    errors << "2026/08/19/hda-revisited.html: expected ResearchOrganization SECQUOIA fallback author, got #{hda_blog&.fetch('author', nil).inspect}"
  end
  unless hda_doc.at_css('head script#MathJax-script')
    errors << "2026/08/19/hda-revisited.html: expected MathJax script in <head>"
  end
else
  errors << "2026/08/19/hda-revisited.html: missing built post"
end

# 3. Translated articles emit exact og:locale and og:locale:alternate tags.
locale_expectations = {
  "ai-agents-can-already-do-research/index.html" => ["en_US", %w[es_ES ru_RU]],
  "es/ai-agents-can-already-do-research/index.html" => ["es_ES", %w[en_US ru_RU]],
  "ru/ai-agents-can-already-do-research/index.html" => ["ru_RU", %w[en_US es_ES]],
  "gdp-configuration-search/index.html" => ["en_US", %w[es_ES ko_KR]],
  "es/gdp-configuration-search/index.html" => ["es_ES", %w[en_US ko_KR]],
  "ko/gdp-configuration-search/index.html" => ["ko_KR", %w[en_US es_ES]]
}
locale_expectations.each do |rel, (expected_locale, expected_alts)|
  doc = Nokogiri::HTML(File.read(File.join(site_dir, rel)))
  locale = doc.at_css('meta[property="og:locale"]')&.[]("content").to_s.strip
  alternates = doc.css('meta[property="og:locale:alternate"]').map { |m| m["content"].to_s.strip }.sort
  errors << "#{rel}: expected og:locale #{expected_locale.inspect}, got #{locale.inspect}" unless locale == expected_locale
  errors << "#{rel}: expected og:locale:alternate #{expected_alts.sort.inspect}, got #{alternates.inspect}" unless alternates == expected_alts.sort
end

# 4. Default og:image size <= 400 KB and ResearchOrganization.logo != group photo.
home = Nokogiri::HTML(File.read(File.join(site_dir, "index.html")))
og_img = home.at_css('meta[property="og:image"]')&.[]("content").to_s
og_rel = URI(og_img).path.delete_prefix("/")
og_file = File.join(site_dir, og_rel)
if File.file?(og_file)
  if File.size(og_file) > 400_000
    errors << "index.html: default og:image #{og_rel} is #{File.size(og_file)} bytes (expected <= 400000 bytes)"
  end
else
  errors << "index.html: default og:image asset missing at #{og_file}"
end

org_ld = home.css('script[type="application/ld+json"]').map { |s| JSON.parse(s.text) }.find { |b| b["@type"] == "ResearchOrganization" }
if org_ld.nil?
  errors << "index.html: missing ResearchOrganization JSON-LD"
else
  logo_url = org_ld["logo"].to_s
  if logo_url.end_with?("/assets/images/group2025.jpg")
    errors << "index.html: ResearchOrganization.logo points to group photo #{logo_url}"
  end
  logo_rel = URI(logo_url).path.delete_prefix("/")
  unless File.file?(File.join(site_dir, logo_rel))
    errors << "index.html: ResearchOrganization.logo asset missing at #{logo_rel}"
  end
end

# 5. Atom feed exists, parses strictly, contains all posts, and is advertised in <head>.
feed_link = home.at_css('head link[rel="alternate"][type="application/atom+xml"]')
errors << "index.html: missing <link rel=\"alternate\" type=\"application/atom+xml\"> in <head>" if feed_link.nil?

feed_path = File.join(site_dir, "feed.xml")
if File.file?(feed_path)
  feed_content = File.read(feed_path)
  xml = REXML::Document.new(feed_content)
  Nokogiri::XML(feed_content) { |config| config.strict.nonet }
  entries = xml.get_elements("//entry")
  expected_post_count = Dir.glob(File.join(repo_root, "_posts/*.md")).length
  if entries.empty?
    errors << "feed.xml: expected at least one <entry> element"
  elsif expected_post_count.positive? && entries.length != expected_post_count
    errors << "feed.xml: expected #{expected_post_count} entries matching _posts/*.md, found #{entries.length}"
  end
  entries.each_with_index do |entry, idx|
    href = entry.elements["link"]&.attributes&.[]("href").to_s
    id = entry.elements["id"]&.text.to_s.strip
    published = entry.elements["published"]&.text.to_s.strip
    summary = entry.elements["summary"]&.text.to_s.strip
    errors << "feed.xml entry ##{idx + 1}: link href not absolute https URL (#{href.inspect})" unless href.start_with?("https://")
    errors << "feed.xml entry ##{idx + 1}: id not absolute https URL (#{id.inspect})" unless id.start_with?("https://")
    errors << "feed.xml entry ##{idx + 1}: missing <published> date" if published.empty?
    errors << "feed.xml entry ##{idx + 1}: missing <summary>" if summary.empty?
  end
else
  errors << "feed.xml: missing built Atom feed at #{feed_path}"
end

abort errors.join("\n") unless errors.empty?
puts "Verified head/body stylesheet placement, BlogPosting authors, og:locale tags, OG image/logo, and Atom feed"
