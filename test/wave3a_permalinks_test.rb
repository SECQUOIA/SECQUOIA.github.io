# Regression test for issue #227 (Wave 3A):
# 1. All 8 top-level pages build at clean canonical permalinks (/bernalde/ .. /diversity/)
#    with canonical + og:url tags and aria-current="page" active navigation indicators,
#    while keeping source filenames 1-bernalde.md..8-diversity.md intact for Git history.
# 2. All 8 legacy /1-bernalde.html../8-diversity.html URLs and all pre-existing redirect
#    aliases build as working jekyll-redirect-from stubs pointing to canonical targets
#    and preserving query strings and fragments via _layouts/redirect.html.
# 3. Person JSON-LD renders on /bernalde/ with canonical URL, and every relative link/asset
#    reference across all 8 moved canonical pages resolves cleanly in _site/.
# 4. Homepage tiles render all 8 canonical pages in _data/navigation.yml order.
# 5. sitemap.xml parses strictly, includes all 8 canonical URLs, and dynamically excludes
#    every redirect stub in _site/ (none of which may target a deprecated /[1-8]-*.html URL).
# 6. Zero non-redirect built text files (.html, .js, .xml, .json) reference deprecated
#    /[1-8]-*.html paths; every built post emits exactly 1 Back to News button; and
#    _layouts/post.html does not suppress the button on external .../news/... links.
require "jekyll"
require "json"
require "nokogiri"
require "open3"
require "rexml/document"
require "uri"
require "yaml"

root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
site = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(root, "_site")

config = YAML.load_file(File.join(root, "_config.yml"))
site_url = config.fetch("url").to_s.sub(%r{/\z}, "")
baseurl = config["baseurl"].to_s.sub(%r{/\z}, "")
site_root_url = "#{site_url}#{baseurl}"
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
  "publications/articles.html" => "#{site_root_url}/publications/",
  "publications/conferences.html" => "#{site_root_url}/publications/",
  "publications/others.html" => "#{site_root_url}/publications/",
  "files/diversity.html" => "#{site_root_url}/diversity/",
  "files/teaching.html" => "#{site_root_url}/teaching/philosophy.html",
  "ifors2026-tutorial/index.html" => "#{site_root_url}/cbctq2026-tutorial/",
  "qubo-notebooks/index.html" => "https://github.com/SECQUOIA/QUBONotebooks"
}.freeze

DEPRECATED_URL_RE = %r{(?:\A|["'(\s=/])[1-8]-(?:bernalde|members|news|publications|research|software|teaching|diversity)\.html(?:[?#"'&)\s]|\z)}i
SCHEME_RE = /\A[a-z][a-z0-9+.-]*:/i

errors = []

def extract_refresh_target(doc)
  refresh = doc.at_css('meta[http-equiv="refresh"]')
  return nil if refresh.nil?
  refresh["content"].to_s[/url=(.+)\z/i, 1].to_s.strip.gsub(/\A['"]|['"]\z/, "")
end

def verify_redirect_stub(site, rel_path, expected_target, errors)
  full = File.join(site, rel_path)
  unless File.file?(full)
    errors << "Missing redirect stub: #{rel_path}"
    return
  end
  doc = Nokogiri::HTML(File.read(full))
  refresh_url = extract_refresh_target(doc)
  if refresh_url.nil?
    errors << "#{rel_path}: expected meta[http-equiv=\"refresh\"] redirect stub"
    return
  end
  unless refresh_url == expected_target
    errors << "#{rel_path}: meta refresh target #{refresh_url.inspect} != expected #{expected_target.inspect}"
  end
  canonical = doc.at_css('link[rel="canonical"]')&.[]("href").to_s
  unless canonical == expected_target
    errors << "#{rel_path}: redirect canonical #{canonical.inspect} != expected #{expected_target.inspect}"
  end
  script_node = doc.at_css("head script")
  refresh_node = doc.at_css('head meta[http-equiv="refresh"]')
  script_text = script_node&.text.to_s
  unless script_text.include?("window.location.search") &&
         script_text.include?("window.location.hash") &&
         script_text.include?("window.location.replace")
    errors << "#{rel_path}: redirect stub script missing query/hash-preserving window.location.replace logic"
  end
  if script_node && refresh_node
    head_children = doc.css("head > *")
    script_idx = head_children.index(script_node)
    refresh_idx = head_children.index(refresh_node)
    if script_idx.nil? || refresh_idx.nil? || script_idx > refresh_idx
      errors << "#{rel_path}: redirect <script> must precede <meta http-equiv=\"refresh\"> in <head>"
    end
  end
end

def resolve_relative_target(site, page_rel_dir, raw_ref)
  ref = raw_ref.to_s.strip
  return nil if ref.empty? || ref.start_with?("/", "#", "?", "//") || ref.match?(SCHEME_RE)
  clean_ref = ref.split(/[?#]/, 2).first.to_s
  return nil if clean_ref.empty?
  candidate = File.expand_path(URI::DEFAULT_PARSER.unescape(clean_ref), File.join(site, page_rel_dir))
  return candidate if File.file?(candidate)
  return File.join(candidate, "index.html") if File.file?(File.join(candidate, "index.html"))
  false
end

# 1 & 2. Canonical pages, source filename preservation, active nav state, relative-asset safety, and redirect stubs
CANONICAL_PAGES.each do |spec|
  src_file = File.join(root, spec[:source])
  errors << "Source file missing (expected preserved for Git history): #{spec[:source]}" unless File.file?(src_file)

  canonical_rel = "#{spec[:slug]}/index.html"
  canonical_path = File.join(site, canonical_rel)
  expected_url = "#{site_root_url}/#{spec[:slug]}/"
  expected_rel_url = "#{baseurl}/#{spec[:slug]}/"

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

    # Generalized depth-sensitive relative reference check across all 8 moved pages
    [
      ["a[href]", "href"],
      ["img[src]", "src"],
      ["object[data]", "data"]
    ].each do |selector, attr|
      doc.css(selector).each do |node|
        val = node[attr].to_s.strip
        resolved = resolve_relative_target(site, spec[:slug], val)
        if resolved == false
          errors << "#{canonical_rel}: unresolved relative #{selector} #{val.inspect}"
        elsif selector == "a[href]" && resolved == canonical_path
          errors << "#{canonical_rel}: depth-sensitive self-referencing relative link #{val.inspect} must be root-relative"
        end
      end
    end
    doc.css("source[srcset], img[srcset]").each do |node|
      node["srcset"].to_s.split(",").each do |candidate|
        url_part = candidate.strip.split(/\s+/, 2).first.to_s
        if resolve_relative_target(site, spec[:slug], url_part) == false
          errors << "#{canonical_rel}: unresolved relative srcset entry #{url_part.inspect}"
        end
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

# 3. Person JSON-LD on /bernalde/
bernalde_path = File.join(site, "bernalde/index.html")
if File.file?(bernalde_path)
  bdoc = Nokogiri::HTML(File.read(bernalde_path))
  person_ld = bdoc.css('script[type="application/ld+json"]').filter_map do |s|
    parsed = JSON.parse(s.text)
    parsed.is_a?(Hash) ? parsed : nil
  rescue JSON::ParserError
    nil
  end.find { |obj| obj["@type"] == "Person" }

  if person_ld.nil?
    errors << "bernalde/index.html: missing Person JSON-LD"
  elsif person_ld["url"] != "#{site_root_url}/bernalde/"
    errors << "bernalde/index.html: Person JSON-LD url #{person_ld['url'].inspect} != #{(site_root_url + '/bernalde/').inspect}"
  end
end

# 4. Homepage tiles resolve all 8 canonical pages in _data/navigation.yml order
home_path = File.join(site, "index.html")
if File.file?(home_path)
  hdoc = Nokogiri::HTML(File.read(home_path))
  expected_tiles = Array(nav["tiles"]).map { |u| "#{baseurl}#{u}" }
  actual_tiles = hdoc.css("section#launch.tiles article h3 a.link[href]").map { |a| a["href"].to_s }
  unless actual_tiles == expected_tiles
    errors << "index.html: homepage tiles #{actual_tiles.inspect} != _data/navigation.yml #{expected_tiles.inspect}"
  end
else
  errors << "Built homepage missing: #{home_path}"
end

# 5. Parse sitemap.xml strictly and collect <loc> URLs
sitemap_path = File.join(site, "sitemap.xml")
sitemap_locs = []
if File.file?(sitemap_path)
  sitemap_content = File.read(sitemap_path)
  Nokogiri::XML(sitemap_content) { |cfg| cfg.strict.nonet }
  xml = REXML::Document.new(sitemap_content)
  sitemap_locs = xml.get_elements("//url/loc").map { |el| el.text.to_s.strip }

  CANONICAL_PAGES.each do |spec|
    canon_loc = "#{site_root_url}/#{spec[:slug]}/"
    errors << "sitemap.xml: missing canonical URL #{canon_loc}" unless sitemap_locs.include?(canon_loc)
  end
else
  errors << "Built sitemap.xml missing: #{sitemap_path}"
end

# 6. Full-site HTML & text-artifact scan:
#    - Every discovered redirect stub must be absent from sitemap.xml and must not chain to a deprecated URL
#    - Zero non-redirect built text files (.html, .js, .xml, .json) may reference deprecated /[1-8]-*.html URLs
#    - Every built post (BlogPosting) must emit exactly 1 Back to News button linking to #{baseurl}/news/
html_files = Dir.glob(File.join(site, "**/*.html")).sort
abort "No HTML files found in #{site}" if html_files.empty?

redirect_rel_paths = {}
redirect_targets = {}
checked_pages = 0
checked_posts = 0
expected_news_href = "#{baseurl}/news/"

html_files.each do |path|
  rel = path.sub("#{site}/", "")
  raw_html = File.read(path)
  doc = Nokogiri::HTML(raw_html)
  refresh_target = extract_refresh_target(doc)

  if refresh_target
    redirect_rel_paths[rel] = true
    redirect_targets[rel] = refresh_target
    if refresh_target.match?(DEPRECATED_URL_RE)
      errors << "#{rel}: redirect stub targets deprecated numbered URL #{refresh_target.inspect} (multi-hop chain)"
    end
    stub_url_path = "/#{rel}".sub(%r{/index\.html\z}, "/")
    stub_loc = "#{site_root_url}#{stub_url_path}"
    if sitemap_locs.include?(stub_loc)
      errors << "sitemap.xml: must omit discovered redirect stub #{stub_loc}"
    end
    next
  end

  checked_pages += 1

  doc.css("a[href]").each do |a|
    href = a["href"].to_s.strip
    if href.match?(DEPRECATED_URL_RE)
      errors << "#{rel}: anchor still targets deprecated numbered URL #{href.inspect}"
    end
  end

  ld_objects = doc.css('script[type="application/ld+json"]').filter_map do |s|
    parsed = JSON.parse(s.text)
    parsed.is_a?(Hash) ? parsed : nil
  rescue JSON::ParserError
    nil
  end
  if ld_objects.any? { |obj| obj["@type"] == "BlogPosting" }
    checked_posts += 1
    back_news_btns = doc.css("main a.button[href=\"#{expected_news_href}\"]")
    unless back_news_btns.length == 1
      errors << "#{rel}: expected exactly 1 Back to News button pointing to #{expected_news_href.inspect}, found #{back_news_btns.length}"
    end
  end
end

errors << "Expected >= 20 built post/translation pages with BlogPosting JSON-LD, found #{checked_posts}" if checked_posts < 20

# General 2-hop redirect-chain guard: no same-site redirect stub may target another redirect stub
redirect_targets.each do |rel, target|
  next unless target.start_with?("#{site_root_url}/")
  target_path = target.delete_prefix("#{site_root_url}/").split(/[?#]/, 2).first.to_s
  target_rel = target_path.empty? || target_path.end_with?("/") ? "#{target_path}index.html" : target_path
  if redirect_rel_paths[target_rel]
    errors << "#{rel}: redirect stub chains to another redirect stub #{target_rel.inspect} (#{target.inspect})"
  end
end

# Raw-text scan across all non-redirect .html, .js, .xml, .json files in _site/
text_extensions = %w[.html .js .xml .json]
scanned_text_files = 0
Dir.glob(File.join(site, "**/*")).sort.each do |path|
  next unless File.file?(path)
  ext = File.extname(path).downcase
  next unless text_extensions.include?(ext)
  rel = path.sub("#{site}/", "")
  next if redirect_rel_paths[rel]
  scanned_text_files += 1
  content = File.read(path, encoding: "UTF-8", invalid: :replace, undef: :replace)
  if rel == "redirects.json"
    begin
      rmap = JSON.parse(content)
      if rmap.is_a?(Hash)
        rmap.each do |src_key, dst_val|
          if dst_val.to_s.match?(DEPRECATED_URL_RE)
            errors << "redirects.json: target for #{src_key.inspect} points to deprecated URL #{dst_val.inspect}"
          end
        end
      else
        errors << "redirects.json: expected JSON object"
      end
    rescue JSON::ParserError => e
      errors << "redirects.json: invalid JSON (#{e.message})"
    end
  elsif (match = content.match(DEPRECATED_URL_RE))
    errors << "#{rel}: built text output still references deprecated numbered URL #{match[0].strip.inspect}"
  end
end

# 7. Liquid fixture verification of _layouts/post.html Back to News exact-href heuristic
#    and _layouts/redirect.html </script> escape & query/hash handling.
jekyll_site = Jekyll::Site.new(Jekyll.configuration("source" => root, "quiet" => true))
post_layout_src = File.read(File.join(root, "_layouts/post.html"))
footer_snippet = post_layout_src[/\{\%-?\s*assign canonical_news_href.*?\{\%\s*endunless\s*\%\}/m]
if footer_snippet.nil?
  errors << "_layouts/post.html: expected canonical_news_href exact-href Back to News guard"
else
  tpl = jekyll_site.liquid_renderer.file("post-back-to-news-fixture").parse(footer_snippet)
  ext_content = "<p>Read more at <a href=\"https://engineering.purdue.edu/ChE/news/2026-story\">Purdue News</a> or <a href=\"#{expected_news_href}?category=tutorial\">tutorials</a>.</p>"
  rendered_ext = tpl.render!({ "content" => ext_content, "page" => { "url" => "/sample-post/", "lang" => "en" } }, registers: { site: jekyll_site })
  unless rendered_ext.include?("href=\"#{expected_news_href}\"")
    errors << "_layouts/post.html: external .../news/... or /news/?category=... link falsely suppressed Back to News button"
  end

  manual_content = "<p><a href=\"#{expected_news_href}\" class=\"button icon fa-arrow-left\">Back to News</a></p>"
  rendered_manual = tpl.render!({ "content" => manual_content, "page" => { "url" => "/sample-post/", "lang" => "en" } }, registers: { site: jekyll_site })
  if rendered_manual.include?("Back to News")
    errors << "_layouts/post.html: explicit href=#{expected_news_href.inspect} failed to deduplicate Back to News button"
  end
end

redirect_layout_src = File.read(File.join(root, "_layouts/redirect.html"))
redirect_tpl = jekyll_site.liquid_renderer.file("redirect-layout-fixture").parse(redirect_layout_src)
escaped_html = redirect_tpl.render!(
  { "page" => { "redirect" => { "to" => "https://example.org/a</script>b" } } },
  registers: { site: jekyll_site }
)
escaped_script = Nokogiri::HTML(escaped_html).at_css("head script")&.text.to_s
if escaped_script.include?("<\\\\/") || !escaped_script.include?('<\/script>')
  errors << "_layouts/redirect.html: expected single-backslash <\\/ escape for '</script>', got #{escaped_script.inspect}"
end

# 8. Runtime JS execution of built redirect stub script via Node (when available / enforced in CI)
node_bin = ENV["PATH"].to_s.split(File::PATH_SEPARATOR).map { |d| File.join(d, "node") }.find { |p| File.file?(p) && File.executable?(p) }
node_verified = false
if node_bin
  pub_stub = File.read(File.join(site, "4-publications.html"))
  pub_script = Nokogiri::HTML(pub_stub).at_css("head script")&.text.to_s
  pre_query_script = Nokogiri::HTML(
    redirect_tpl.render!({ "page" => { "redirect" => { "to" => "#{site_root_url}/publications/?type=Preprint#year-2026" } } }, registers: { site: jekyll_site })
  ).at_css("head script")&.text.to_s
  pre_hash_script = Nokogiri::HTML(
    redirect_tpl.render!({ "page" => { "redirect" => { "to" => "#{site_root_url}/software/#mindtpy" } } }, registers: { site: jekyll_site })
  ).at_css("head script")&.text.to_s
  node_check = <<~'JS'
    const assert = require('node:assert/strict');
    const vm = require('node:vm');
    const [pubScript, preQueryScript, preHashScript, escapedScript, siteRoot] = process.argv.slice(1);
    function runWith(src, search, hash) {
      let replaced = null;
      const sandbox = { window: { location: { search, hash, replace(u) { replaced = u; } } } };
      vm.runInNewContext(src, sandbox);
      return replaced;
    }
    assert.equal(runWith(pubScript, '', ''), `${siteRoot}/publications/`);
    assert.equal(runWith(pubScript, '?q=Peng', ''), `${siteRoot}/publications/?q=Peng`);
    assert.equal(runWith(pubScript, '?q=Peng', '#year-2026'), `${siteRoot}/publications/?q=Peng#year-2026`);
    assert.equal(runWith(pubScript, '', '#year-2026'), `${siteRoot}/publications/#year-2026`);
    // Target already carrying ? and # takes precedence without duplicating delimiters
    assert.equal(runWith(preQueryScript, '?q=other', '#other'), `${siteRoot}/publications/?type=Preprint#year-2026`);
    // Target carrying only # inserts inbound query before # and keeps target's #
    assert.equal(runWith(preHashScript, '?src=old', '#other'), `${siteRoot}/software/?src=old#mindtpy`);
    // Escaped </script> decodes cleanly to the exact target string
    assert.equal(runWith(escapedScript, '', ''), 'https://example.org/a</script>b');
  JS
  _out, err, status = Open3.capture3(node_bin, "-e", node_check, pub_script, pre_query_script, pre_hash_script, escaped_script, site_root_url)
  if status.success?
    node_verified = true
  else
    errors << "redirect stub runtime JS check failed: #{err.strip}"
  end
elsif ENV["CI"] == "true" || ENV["REQUIRE_NODE"] == "1"
  errors << "Node.js is required in CI to verify redirect stub query/hash preservation"
end

abort errors.join("\n") unless errors.empty?
puts "Verified Wave 3A canonical permalinks (8 pages), #{redirect_rel_paths.length} redirect stubs (query/hash preserving, node_vm=#{node_verified}), Person JSON-LD, sitemap.xml hygiene, #{checked_posts} post Back-to-News buttons, and zero deprecated links across #{checked_pages} HTML pages (#{scanned_text_files} text files scanned)"
