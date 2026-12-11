# Regression test for issue #227 (Wave 3A):
# 1. All 8 top-level pages build at clean canonical permalinks (/bernalde/ .. /diversity/)
#    with canonical + og:url tags and aria-current="page" active navigation indicators,
#    while keeping source filenames 1-bernalde.md..8-diversity.md intact for Git history.
# 2. All 8 legacy /1-bernalde.html../8-diversity.html URLs and pre-existing redirect
#    aliases build as working jekyll-redirect-from stubs pointing to canonical targets.
# 3. Person JSON-LD renders on /bernalde/ with canonical URL and zero broken relative
#    links remain on /bernalde/ or /teaching/.
# 4. Homepage tiles render all 8 canonical pages in _data/navigation.yml order.
# 5. sitemap.xml parses strictly, includes all 8 canonical URLs, and excludes all
#    redirect stubs.
# 6. Zero non-redirect built HTML pages link to deprecated /[1-8]-*.html paths, and
#    posts do not emit duplicate Back to News buttons.
require "json"
require "nokogiri"
require "rexml/document"
require "yaml"

root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
site = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(root, "_site")

config = YAML.load_file(File.join(root, "_config.yml"))
site_url = config.fetch("url").to_s.sub(%r{/\z}, "")
nav = YAML.load_file(File.join(root, "_data/navigation.yml"))

CANONICAL_PAGES = [
  { source: "1-bernalde.md", slug: "bernalde", legacy: "1-bernalde.html", in_header: false },
  { source: "2-members.md", slug: "members", legacy: "2-members.html", in_header: true },
  { source: "3-news.md", slug: "news", legacy: "3-news.html", in_header: true },
  { source: "4-publications.md", slug: "publications", legacy: "4-publications.html", in_header: true },
  { source: "5-research.md", slug: "research", legacy: "5-research.html", in_header: true },
  { source: "6-software.md", slug: "software", legacy: "6-software.html", in_header: true },
  { source: "7-teaching.md", slug: "teaching", legacy: "7-teaching.html", in_header: true },
  { source: "8-diversity.md", slug: "diversity", legacy: "8-diversity.html", in_header: false }
].freeze

EXTRA_REDIRECTS = {
  "publications/articles.html" => "#{site_url}/publications/",
  "publications/conferences.html" => "#{site_url}/publications/",
  "publications/others.html" => "#{site_url}/publications/",
  "files/diversity.html" => "#{site_url}/diversity/",
  "files/teaching.html" => "#{site_url}/teaching/philosophy.html",
  "ifors2026-tutorial/index.html" => "#{site_url}/cbctq2026-tutorial/"
}.freeze

DEPRECATED_HREF_RE = %r{(?:\A|/)[1-8]-(?:bernalde|members|news|publications|research|software|teaching|diversity)\.html(?:[?#]|\z)}i

errors = []

def verify_redirect_stub(site, rel_path, expected_target, errors)
  full = File.join(site, rel_path)
  unless File.file?(full)
    errors << "Missing redirect stub: #{rel_path}"
    return
  end
  doc = Nokogiri::HTML(File.read(full))
  refresh = doc.at_css('meta[http-equiv="refresh"]')
  if refresh.nil?
    errors << "#{rel_path}: expected meta[http-equiv=\"refresh\"] redirect stub"
    return
  end
  content = refresh["content"].to_s
  refresh_url = content[/url=(.+)\z/i, 1].to_s.strip.gsub(/\A['"]|['"]\z/, "")
  unless refresh_url == expected_target
    errors << "#{rel_path}: meta refresh target #{refresh_url.inspect} != expected #{expected_target.inspect}"
  end
  canonical = doc.at_css('link[rel="canonical"]')&.[]("href").to_s
  unless canonical == expected_target
    errors << "#{rel_path}: redirect canonical #{canonical.inspect} != expected #{expected_target.inspect}"
  end
end

# 1 & 2. Canonical pages, source filename preservation, active nav state, and redirect stubs
CANONICAL_PAGES.each do |spec|
  src_file = File.join(root, spec[:source])
  errors << "Source file missing (expected preserved for Git history): #{spec[:source]}" unless File.file?(src_file)

  canonical_rel = "#{spec[:slug]}/index.html"
  canonical_path = File.join(site, canonical_rel)
  expected_url = "#{site_url}/#{spec[:slug]}/"
  expected_rel_url = "/#{spec[:slug]}/"

  if File.file?(canonical_path)
    doc = Nokogiri::HTML(File.read(canonical_path))
    if doc.at_css('meta[http-equiv="refresh"]')
      errors << "#{canonical_rel}: canonical page unexpectedly rendered as a redirect stub"
    end
    canonical_href = doc.at_css('link[rel="canonical"]')&.[]("href").to_s
    errors << "#{canonical_rel}: canonical href #{canonical_href.inspect} != #{expected_url.inspect}" unless canonical_href == expected_url

    og_url = doc.at_css('meta[property="og:url"]')&.[]("content").to_s
    errors << "#{canonical_rel}: og:url #{og_url.inspect} != #{expected_url.inspect}" unless og_url == expected_url

    menu_active = doc.at_css("#menu a[aria-current=\"page\"]")
    if menu_active.nil? || menu_active["href"] != expected_rel_url
      errors << "#{canonical_rel}: expected #menu active link for #{expected_rel_url.inspect}, got #{menu_active&.[]('href').inspect}"
    end
    if spec[:in_header]
      header_active = doc.at_css("#header .desktop-nav a[aria-current=\"page\"]")
      if header_active.nil? || header_active["href"] != expected_rel_url
        errors << "#{canonical_rel}: expected desktop nav active link for #{expected_rel_url.inspect}, got #{header_active&.[]('href').inspect}"
      end
    end
  else
    errors << "Missing canonical built page: #{canonical_rel}"
  end

  verify_redirect_stub(site, spec[:legacy], expected_url, errors)
end

EXTRA_REDIRECTS.each do |rel_path, expected_target|
  verify_redirect_stub(site, rel_path, expected_target, errors)
end

# 3. Person JSON-LD on /bernalde/ and root-relative link safety on /bernalde/ and /teaching/
bernalde_path = File.join(site, "bernalde/index.html")
if File.file?(bernalde_path)
  bdoc = Nokogiri::HTML(File.read(bernalde_path))
  person_ld = bdoc.css('script[type="application/ld+json"]').filter_map do |s|
    JSON.parse(s.text)
  rescue JSON::ParserError
    nil
  end.find { |obj| obj["@type"] == "Person" }

  if person_ld.nil?
    errors << "bernalde/index.html: missing Person JSON-LD"
  elsif person_ld["url"] != "#{site_url}/bernalde/"
    errors << "bernalde/index.html: Person JSON-LD url #{person_ld['url'].inspect} != #{(site_url + '/bernalde/').inspect}"
  end

  bdoc.css("a[href]").each do |a|
    href = a["href"].to_s.strip
    if href == "index.html" || href.start_with?("files/")
      errors << "bernalde/index.html: depth-sensitive relative link #{href.inspect} must be root-relative"
    end
  end
end

teaching_path = File.join(site, "teaching/index.html")
if File.file?(teaching_path)
  tdoc = Nokogiri::HTML(File.read(teaching_path))
  tdoc.css("a[href]").each do |a|
    href = a["href"].to_s.strip
    if href.start_with?("teaching/")
      errors << "teaching/index.html: depth-sensitive relative link #{href.inspect} must be root-relative"
    end
  end
end

# 4. Homepage tiles resolve all 8 canonical pages in _data/navigation.yml order
home_path = File.join(site, "index.html")
if File.file?(home_path)
  hdoc = Nokogiri::HTML(File.read(home_path))
  expected_tiles = Array(nav["tiles"])
  actual_tiles = hdoc.css("section#launch.tiles article h3 a.link[href]").map { |a| a["href"].to_s }
  unless actual_tiles == expected_tiles
    errors << "index.html: homepage tiles #{actual_tiles.inspect} != _data/navigation.yml #{expected_tiles.inspect}"
  end
else
  errors << "Built homepage missing: #{home_path}"
end

# 5. sitemap.xml parses strictly, includes all 8 canonical URLs, and omits all redirect stubs
sitemap_path = File.join(site, "sitemap.xml")
if File.file?(sitemap_path)
  sitemap_content = File.read(sitemap_path)
  Nokogiri::XML(sitemap_content) { |cfg| cfg.strict.nonet }
  xml = REXML::Document.new(sitemap_content)
  locs = xml.get_elements("//url/loc").map { |el| el.text.to_s.strip }

  CANONICAL_PAGES.each do |spec|
    canon_loc = "#{site_url}/#{spec[:slug]}/"
    legacy_loc = "#{site_url}/#{spec[:legacy]}"
    errors << "sitemap.xml: missing canonical URL #{canon_loc}" unless locs.include?(canon_loc)
    errors << "sitemap.xml: must omit legacy redirect stub #{legacy_loc}" if locs.include?(legacy_loc)
  end

  forbidden_stubs = [
    "#{site_url}/publications/articles.html",
    "#{site_url}/publications/conferences.html",
    "#{site_url}/publications/others.html",
    "#{site_url}/files/diversity.html",
    "#{site_url}/files/teaching.html",
    "#{site_url}/ifors2026-tutorial/",
    "#{site_url}/qubo-notebooks/"
  ]
  forbidden_stubs.each do |stub_url|
    errors << "sitemap.xml: must omit redirect stub #{stub_url}" if locs.include?(stub_url)
  end
else
  errors << "Built sitemap.xml missing: #{sitemap_path}"
end

# 6. Full-site scan: zero deprecated /[1-8]-*.html links on non-redirect pages and no duplicate Back to News buttons
html_files = Dir.glob(File.join(site, "**/*.html")).sort
abort "No HTML files found in #{site}" if html_files.empty?

checked_pages = 0
html_files.each do |path|
  rel = path.sub("#{site}/", "")
  doc = Nokogiri::HTML(File.read(path))
  next if doc.at_css('meta[http-equiv="refresh"]')

  checked_pages += 1

  doc.css("a[href]").each do |a|
    href = a["href"].to_s.strip
    if href.match?(DEPRECATED_HREF_RE)
      errors << "#{rel}: link still targets deprecated numbered URL #{href.inspect}"
    end
  end

  # Guard against duplicate Back to News buttons in post layout
  back_news_btns = doc.css('main a.button[href="/news/"]')
  if back_news_btns.length > 1
    errors << "#{rel}: duplicate Back to News buttons (#{back_news_btns.length}) found in <main>"
  end
end

abort errors.join("\n") unless errors.empty?
puts "Verified Wave 3A canonical permalinks (8 pages), #{CANONICAL_PAGES.length + EXTRA_REDIRECTS.length} redirect stubs, Person JSON-LD, sitemap.xml hygiene, and zero deprecated links across #{checked_pages} built pages"
