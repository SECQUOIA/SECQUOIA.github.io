# Regression test for issue #222:
# 1. No built page may place <link rel="stylesheet"> inside <body>; article pages
#    load article.css and reference-previews.js in <head> and ai-agents-research.css
#    remains built as a compatibility shim.
# 2. BlogPosting JSON-LD must preserve page.author as exact Person entries on authored
#    articles and fall back to ResearchOrganization (SECQUOIA) when omitted.
# 3. Translated articles must emit exact og:locale and og:locale:alternate tags in
#    ll_CC format, and non-translated pages (index.html) emit en_US with zero alternates.
# 4. Default og:image on index.html must be <= 400 KB and ResearchOrganization.logo
#    must reference a dedicated logo asset rather than the group photo.
# 5. Atom feed _site/feed.xml must exist, use the Atom namespace, parse strictly,
#    cover all built posts with valid ISO8601 timestamps/authors/summaries, and be
#    advertised in <head>.
require "json"
require "nokogiri"
require "rexml/document"
require "time"
require "uri"

site_dir = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("../_site", __dir__)
html_files = Dir.glob(File.join(site_dir, "**/*.html")).sort
abort "No HTML files found in #{site_dir}" if html_files.empty?

errors = []
built_post_paths = []

# 1. No <link rel~="stylesheet"> inside <body>, every JSON-LD block parses cleanly,
#    and collect built non-translation post URLs for feed parity.
html_files.each do |path|
  rel = path.sub("#{site_dir}/", "")
  doc = Nokogiri::HTML(File.read(path))
  next if doc.at_css('meta[http-equiv="refresh"]')

  body_css = doc.css('body link[rel~="stylesheet"]')
  unless body_css.empty?
    hrefs = body_css.map { |el| el["href"] }.join(", ")
    errors << "#{rel}: found <link rel=\"stylesheet\"> inside <body> (#{hrefs})"
  end

  ld_blocks = []
  doc.css('script[type="application/ld+json"]').each_with_index do |script, idx|
    ld_blocks << JSON.parse(script.text)
  rescue JSON::ParserError => e
    errors << "#{rel}: invalid JSON-LD block ##{idx + 1}: #{e.message}"
  end

  blog = ld_blocks.find { |b| b["@type"] == "BlogPosting" }
  if blog
    # Translated copies under /es/, /ru/, /ko/ are Jekyll pages, not site.posts.
    url_path = URI(blog["url"].to_s).path
    unless url_path.match?(%r{\A/(?:es|ru|ko)/})
      built_post_paths << url_path
    end
  end
end

# Compatibility shim ai-agents-research.css and shared article.css must both be built.
%w[assets/css/article.css assets/css/ai-agents-research.css].each do |css_rel|
  css_path = File.join(site_dir, css_rel)
  if !File.file?(css_path) || File.size(css_path).zero?
    errors << "#{css_rel}: expected non-empty built stylesheet"
  end
end

# 2. BlogPosting JSON-LD honors page.author with exact Person splitting,
#    loads head article assets, and falls back to SECQUOIA when omitted.
authored_expectations = {
  "ai-agents-can-already-do-research/index.html" => {
    authors: ["Sergey Gusev", "David E. Bernal Neira"],
    mathjax: true
  },
  "es/ai-agents-can-already-do-research/index.html" => {
    authors: ["Sergey Gusev", "David E. Bernal Neira"],
    mathjax: true
  },
  "ru/ai-agents-can-already-do-research/index.html" => {
    authors: ["Сергей Гусев", "Давид Э. Бернал Нейра"],
    mathjax: true
  },
  "gdp-configuration-search/index.html" => {
    authors: ["Albert Joon Lee", "Woosik Kim", "David E. Bernal Neira"],
    mathjax: false
  },
  "es/gdp-configuration-search/index.html" => {
    authors: ["Albert Joon Lee", "Woosik Kim", "David E. Bernal Neira"],
    mathjax: false
  },
  "ko/gdp-configuration-search/index.html" => {
    authors: ["Albert Joon Lee", "Woosik Kim", "David E. Bernal Neira"],
    mathjax: false
  }
}
authored_expectations.each do |rel, spec|
  doc = Nokogiri::HTML(File.read(File.join(site_dir, rel)))
  unless doc.at_css('head link[rel="stylesheet"][href$="/assets/css/article.css"]')
    errors << "#{rel}: expected /assets/css/article.css stylesheet in <head>"
  end
  unless doc.at_css('head script[defer][src$="/assets/js/reference-previews.js"]')
    errors << "#{rel}: expected deferred /assets/js/reference-previews.js in <head>"
  end
  if spec[:mathjax] && doc.at_css('head script#MathJax-script').nil?
    errors << "#{rel}: expected MathJax script in <head>"
  end
  unless doc.css("body style").empty?
    errors << "#{rel}: unexpected <style> block inside <body>"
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
  unless author_names == spec[:authors]
    errors << "#{rel}: expected exact BlogPosting authors #{spec[:authors].inspect}, got #{author_names.inspect}"
  end
end

# Post without page.author falls back to ResearchOrganization: SECQUOIA and loads MathJax in <head>.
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
  unless hda_doc.css("body style").empty?
    errors << "2026/08/19/hda-revisited.html: unexpected <style> block inside <body>"
  end
else
  errors << "2026/08/19/hda-revisited.html: missing built post"
end

# 3. Translated articles emit exact ll_CC og:locale and og:locale:alternate tags;
#    non-translated homepage emits en_US with zero alternates.
LOCALE_RE = /\A[a-z]{2}_[A-Z]{2}\z/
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
  errors << "#{rel}: invalid og:locale format #{locale.inspect}" unless locale.match?(LOCALE_RE)
  errors << "#{rel}: expected og:locale #{expected_locale.inspect}, got #{locale.inspect}" unless locale == expected_locale
  errors << "#{rel}: expected og:locale:alternate #{expected_alts.sort.inspect}, got #{alternates.inspect}" unless alternates == expected_alts.sort
  alternates.each do |alt|
    errors << "#{rel}: invalid og:locale:alternate format #{alt.inspect}" unless alt.match?(LOCALE_RE)
  end
end

# 4. Homepage og:locale, default og:image size <= 400 KB, and ResearchOrganization.logo != group photo.
home = Nokogiri::HTML(File.read(File.join(site_dir, "index.html")))
home_locale = home.at_css('meta[property="og:locale"]')&.[]("content").to_s.strip
errors << "index.html: expected og:locale 'en_US', got #{home_locale.inspect}" unless home_locale == "en_US"
unless home.css('meta[property="og:locale:alternate"]').empty?
  errors << "index.html: non-translated page should not emit og:locale:alternate"
end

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

# 5. Atom feed exists, uses Atom namespace, parses strictly, covers all built posts, and is linked in <head>.
feed_link = home.at_css('head link[rel="alternate"][type="application/atom+xml"]')
errors << "index.html: missing <link rel=\"alternate\" type=\"application/atom+xml\"> in <head>" if feed_link.nil?

feed_path = File.join(site_dir, "feed.xml")
if File.file?(feed_path)
  feed_content = File.read(feed_path)
  xml = REXML::Document.new(feed_content)
  Nokogiri::XML(feed_content) { |config| config.strict.nonet }

  root = xml.root
  if root.nil? || root.name != "feed" || root.namespace != "http://www.w3.org/2005/Atom"
    errors << "feed.xml: root element must be <feed xmlns=\"http://www.w3.org/2005/Atom\">"
  end

  feed_id = root&.elements&.[]("id")&.text.to_s.strip
  errors << "feed.xml: <feed><id> expected to end with /feed.xml, got #{feed_id.inspect}" unless feed_id.end_with?("/feed.xml")

  feed_updated = root&.elements&.[]("updated")&.text.to_s.strip
  begin
    Time.iso8601(feed_updated)
  rescue ArgumentError
    errors << "feed.xml: invalid <feed><updated> timestamp #{feed_updated.inspect}"
  end

  entries = xml.get_elements("//entry")
  feed_entry_paths = []
  if entries.empty?
    errors << "feed.xml: expected at least one <entry> element"
  else
    entries.each_with_index do |entry, idx|
      href = entry.elements["link"]&.attributes&.[]("href").to_s
      id = entry.elements["id"]&.text.to_s.strip
      published = entry.elements["published"]&.text.to_s.strip
      updated = entry.elements["updated"]&.text.to_s.strip
      summary = entry.elements["summary"]&.text.to_s.strip
      author_names = entry.get_elements("author/name").map { |n| n.text.to_s.strip }.reject(&:empty?)

      errors << "feed.xml entry ##{idx + 1}: link href not absolute https URL (#{href.inspect})" unless href.start_with?("https://")
      errors << "feed.xml entry ##{idx + 1}: id not absolute https URL (#{id.inspect})" unless id.start_with?("https://")
      feed_entry_paths << URI(href).path if href.start_with?("https://")

      %w[published updated].each_with_index do |label, i|
        ts = i.zero? ? published : updated
        begin
          Time.iso8601(ts)
        rescue ArgumentError
          errors << "feed.xml entry ##{idx + 1}: invalid <#{label}> timestamp #{ts.inspect}"
        end
      end
      errors << "feed.xml entry ##{idx + 1}: missing <author><name>" if author_names.empty?
      errors << "feed.xml entry ##{idx + 1}: missing <summary>" if summary.empty?
    end

    unless feed_entry_paths.sort == built_post_paths.sort
      errors << "feed.xml entries #{feed_entry_paths.sort.inspect} do not match built posts #{built_post_paths.sort.inspect}"
    end
  end
else
  errors << "feed.xml: missing built Atom feed at #{feed_path}"
end

abort errors.join("\n") unless errors.empty?
puts "Verified head/body stylesheet placement, BlogPosting authors, og:locale tags, OG image/logo, and Atom feed (#{built_post_paths.length} posts)"
