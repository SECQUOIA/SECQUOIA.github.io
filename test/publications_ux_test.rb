# Regression test for issue #225:
# 1. publications/index.html has no inline <style> or <script> in <body> and loads deferred
#    /assets/js/publications.js in <head> with compiled rules in assets/css/main.css.
# 2. #pub-controls stays hidden by default (no-JS graceful degradation), exposes all
#    expected category buttons, search input, reset button, and Download filtered .bib button.
# 3. Year quick-jump strip (#pub-year-nav) covers every rendered #year-YYYY heading in order.
# 4. Every .pub-item exposes data-type, data-year, and data-authors; populated Code links in
#    _data/citations.csv render as Code badges on publications/index.html.
# 5. When Node is available (and required in CI), executes test/publications_js_test.js
#    against the real assets/js/publications.js and built _site/publications/index.html.
require "csv"
require "nokogiri"
require "open3"

root = File.expand_path("..", __dir__)
site = ARGV[0] ? File.expand_path(ARGV[0]) : File.join(root, "_site")
html_path = File.join(site, "publications/index.html")
abort "Built publications page not found: #{html_path}" unless File.file?(html_path)

doc = Nokogiri::HTML(File.read(html_path))
errors = []

# 1. No inline <style> anywhere in <body> and no <script> inside <main>; deferred publications.js in <head>; CSS in main.css
unless doc.css("body style").empty?
  errors << "publications/index.html: unexpected inline <style> block inside <body>"
end
unless doc.css("main script").empty?
  errors << "publications/index.html: unexpected inline <script> block inside <main>"
end
unless doc.at_css('head script[defer][src$="/assets/js/publications.js"]')
  errors << "publications/index.html: missing deferred /assets/js/publications.js in <head>"
end
unless File.file?(File.join(site, "assets/js/publications.js"))
  errors << "Built site missing assets/js/publications.js"
end

css = File.read(File.join(site, "assets/css/main.css"))
%w[.pub-controls .pub-filter-btn .pub-year-nav .pub-export-btn].each do |selector|
  errors << "assets/css/main.css: missing compiled selector #{selector}" unless css.include?(selector)
end

# 2. Controls markup & no-JS graceful degradation
controls = doc.at_css("#pub-controls")
if controls.nil?
  errors << "publications/index.html: missing #pub-controls"
else
  errors << "publications/index.html: #pub-controls must carry hidden attribute for no-JS degradation" unless controls.key?("hidden")
  expected_filters = [
    "all",
    "Journal Article",
    "Conference Proceedings",
    "Preprint",
    "Book / Chapter",
    "Software",
    "Thesis",
    "Presentation"
  ]
  actual_filters = controls.css(".pub-filter-btn").map { |b| b["data-filter"].to_s }
  unless actual_filters == expected_filters
    errors << "publications/index.html: filter buttons #{actual_filters.inspect} != expected #{expected_filters.inspect}"
  end
  errors << "publications/index.html: missing #pub-search input" unless controls.at_css("input#pub-search")
  errors << "publications/index.html: missing #pub-export-bib button" unless controls.at_css("button#pub-export-bib")
  errors << "publications/index.html: missing #pub-reset-filters button" unless controls.at_css("button#pub-reset-filters")
  errors << "publications/index.html: missing #pub-filter-status live region" unless controls.at_css('#pub-filter-status[aria-live="polite"]')
end

# 3. Year quick-jump bar matches all rendered #year-YYYY headings
year_headings = doc.css("h3.pub-year-heading[id]")
year_nav = doc.at_css("nav#pub-year-nav")
if year_nav.nil?
  errors << "publications/index.html: missing nav#pub-year-nav year quick-jump bar"
else
  nav_hrefs = year_nav.css("a.pub-year-link[href]").map { |a| a["href"].to_s }
  heading_hrefs = year_headings.map { |h| "##{h['id']}" }
  if heading_hrefs.empty?
    errors << "publications/index.html: no .pub-year-heading elements found"
  elsif nav_hrefs != heading_hrefs
    errors << "publications/index.html: #pub-year-nav links #{nav_hrefs.inspect} != headings #{heading_hrefs.inspect}"
  end
end

# 4. Citations CSV parity: items, data-authors, and verified Code badges
rows = CSV.read(File.join(root, "_data/citations.csv"), headers: true)
items = doc.css("li.pub-item")
errors << "publications/index.html: item count #{items.length} != CSV count #{rows.length}" unless items.length == rows.length
items.each_with_index do |item, idx|
  %w[data-type data-year data-authors].each do |attr|
    errors << "publications/index.html: item ##{idx + 1} missing non-empty #{attr}" if item[attr].to_s.strip.empty?
  end
end

expected_code_urls = rows.map { |r| r["Code"].to_s.strip }.reject(&:empty?)
rendered_code_urls = doc.css("a.pub-badge").select { |a| a.text.strip == "Code" }.map { |a| a["href"].to_s.strip }
errors << "publications/index.html: expected >= 20 verified Code links, found #{expected_code_urls.length}" if expected_code_urls.length < 20
unless rendered_code_urls.sort == expected_code_urls.sort
  errors << "publications/index.html: rendered Code badges (#{rendered_code_urls.length}) do not match CSV Code column (#{expected_code_urls.length})"
end

abort errors.join("\n") unless errors.empty?
puts "Verified Publications HTML/CSS structure, #{year_headings.length} year quick-jump links, and #{rendered_code_urls.length} Code badges"

# 5. Live JS behavioral suite via Node (enforced in CI, opportunistic in minimal Ruby-only containers)
node_bin = ENV["PATH"].to_s.split(File::PATH_SEPARATOR).map { |d| File.join(d, "node") }.find { |p| File.executable?(p) }
js_test = File.join(root, "test/publications_js_test.js")
if node_bin
  out, err, status = Open3.capture3(node_bin, js_test, site)
  puts out unless out.empty?
  unless status.success?
    abort "publications_js_test.js failed (exit=#{status.exitstatus}):\n#{err}"
  end
elsif ENV["CI"] == "true" || ENV["REQUIRE_NODE"] == "1"
  abort "Node.js is required in CI to execute #{js_test}, but 'node' was not found on PATH"
else
  puts "Note: 'node' not found in this container; run `node test/publications_js_test.js _site` on host to verify live JS behavior"
end
