# Regression test for issue #228 (Wave 3B):
# 1. Legacy jQuery/Skel template scripts (jquery.min.js, jquery.scrolly.min.js,
#    jquery.scrollex.min.js, skel.min.js, util.js) are removed from source and
#    never shipped or referenced anywhere in built _site/ text outputs or sw.js,
#    and built JS assets do not invoke legacy jQuery/skel runtime globals.
# 2. Every non-redirect built HTML page loads deferred /assets/js/main.js and
#    built sw.js precaches /assets/js/main.js.
# 3. Zero inline <style> blocks remain inside <body> across all built HTML pages,
#    source 1-bernalde.md / 5-research.md / 6-software.md contain no <style> tags,
#    and their extracted page selectors and CSS min() rules compile cleanly into
#    assets/css/main.css.
# 4. Dead layout _layouts/allposts.html and retired unreferenced duplicate image
#    pairs are removed from source and _site/, and obsolete _config.yml exclude
#    entries are pruned.
# 5. When Node is available (and required in CI), executes test/main_js_test.js
#    against the built _site/assets/js/main.js and built site HTML.
require "nokogiri"
require "open3"
require "yaml"

root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
site = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(root, "_site")
errors = []

RETIRED_JS = %w[
  jquery.min.js
  jquery.scrolly.min.js
  jquery.scrollex.min.js
  skel.min.js
  util.js
].freeze

# Path-anchored regex so a future unrelated filename like dom-util.js does not false-positive.
RETIRED_JS_REF_RE = %r{(?:assets/js/|/|\A)(?:jquery(?:\.scroll(?:y|ex))?\.min|skel\.min|util)\.js\b}i
LEGACY_RUNTIME_RE = /(?:\bjQuery\b|\bskel\.|\$\()/

RETIRED_IMAGES = %w[
  banner-resized.jpg
  banner-resized.webp
  banner-resized-mobile.jpg
  banner-resized-mobile.webp
  writing.jpeg
  writing.webp
  group2024.jpg
  group2024.webp
  profile_new.png
  profile_new.webp
  team.jpeg
  team.webp
].freeze

# 1. Retired JS files absent from source and _site/
RETIRED_JS.each do |file|
  src_path = File.join(root, "assets/js", file)
  built_path = File.join(site, "assets/js", file)
  errors << "Retired legacy script still present in source: assets/js/#{file}" if File.exist?(src_path)
  errors << "Retired legacy script still shipped in _site: assets/js/#{file}" if File.exist?(built_path)
end

main_js_built = File.join(site, "assets/js/main.js")
errors << "Built site missing assets/js/main.js" unless File.file?(main_js_built)

# 2. Full-site text scan for any retired script path references (HTML, preload links, JS, CSS, JSON, XML)
text_extensions = %w[.html .js .css .json .xml .txt]
scanned_text_files = 0
Dir.glob(File.join(site, "**/*")).sort.each do |path|
  next unless File.file?(path)
  ext = File.extname(path).downcase
  next unless text_extensions.include?(ext)
  scanned_text_files += 1
  rel = path.sub("#{site}/", "")
  content = File.read(path, encoding: "UTF-8", invalid: :replace, undef: :replace)
  if (match = content.match(RETIRED_JS_REF_RE))
    errors << "#{rel}: still references retired script path #{match[0].inspect}"
  end
end

# Built first-party JS files must not reference jQuery, skel., or $(
Dir.glob(File.join(site, "assets/js/*.js")).sort.each do |js_path|
  rel = js_path.sub("#{site}/", "")
  js_text = File.read(js_path)
  if (match = js_text.match(LEGACY_RUNTIME_RE))
    errors << "#{rel}: references retired runtime global #{match[0].inspect}"
  end
end

# 3. Check all built HTML pages: deferred main.js present, zero body <style>, no legacy inline scripts
html_files = Dir.glob(File.join(site, "**/*.html")).sort
abort "No HTML files found in #{site}" if html_files.empty?

checked_pages = 0
html_files.each do |path|
  rel = path.sub("#{site}/", "")
  doc = Nokogiri::HTML(File.read(path))
  next if doc.at_css('meta[http-equiv="refresh"]')

  checked_pages += 1

  unless doc.css("body style").empty?
    errors << "#{rel}: unexpected inline <style> block inside <body>"
  end

  doc.css("script").each do |s|
    next if s["type"].to_s.downcase == "application/ld+json"
    if s["src"].to_s.empty? && (match = s.text.match(LEGACY_RUNTIME_RE))
      errors << "#{rel}: inline <script> references retired runtime global #{match[0].inspect}"
    end
  end

  unless doc.at_css('script[defer][src$="/assets/js/main.js"]')
    errors << "#{rel}: missing deferred /assets/js/main.js script tag"
  end
end

# 4. Built sw.js still precaches /assets/js/main.js
sw_built = File.join(site, "sw.js")
if File.file?(sw_built)
  sw_text = File.read(sw_built)
  unless sw_text.include?("/assets/js/main.js")
    errors << "built sw.js missing /assets/js/main.js precache entry"
  end
else
  errors << "Built sw.js not found at #{sw_built}"
end

# 5. Source markdown pages free of <style> blocks; compiled CSS contains extracted selectors & CSS min() values
%w[1-bernalde.md 5-research.md 6-software.md].each do |md_rel|
  md_path = File.join(root, md_rel)
  if File.file?(md_path)
    errors << "#{md_rel}: still contains inline <style> tag" if File.read(md_path).include?("<style")
  else
    errors << "Expected source page missing: #{md_rel}"
  end
end

css_path = File.join(site, "assets/css/main.css")
if File.file?(css_path)
  css = File.read(css_path)
  %w[
    .profile-image
    .profile-intro::after
    .research-grid
    .research-card
    .research-evidence
    .sponsors-grid
    .sponsor-card
    .software-meta
    .software-citation
  ].each do |selector|
    errors << "assets/css/main.css: missing compiled extracted selector #{selector}" unless css.include?(selector)
  end

  css_compact = css.gsub(/\s+/, "")
  %w[
    width:min(100%,18rem)
    minmax(min(100%,28rem),1fr)
    minmax(min(100%,22rem),1fr)
  ].each do |compiled_rule|
    unless css_compact.include?(compiled_rule)
      errors << "assets/css/main.css: missing compiled Sass min() declaration #{compiled_rule.inspect}"
    end
  end
else
  errors << "Built stylesheet missing: #{css_path}"
end

# 6. Dead layout and retired duplicate images removed; obsolete _config.yml excludes pruned
allposts_path = File.join(root, "_layouts/allposts.html")
errors << "Dead layout still present: _layouts/allposts.html" if File.exist?(allposts_path)

RETIRED_IMAGES.each do |img|
  src_img = File.join(root, "assets/images", img)
  built_img = File.join(site, "assets/images", img)
  errors << "Retired unreferenced image still present in source: assets/images/#{img}" if File.exist?(src_img)
  errors << "Retired unreferenced image still shipped in _site: assets/images/#{img}" if File.exist?(built_img)
end

config_path = File.join(root, "_config.yml")
if File.file?(config_path)
  config = YAML.load_file(config_path)
  excludes = Array(config["exclude"])
  %w[
    assets/images/banner-resized*.webp
    assets/images/group2024.jpg
    assets/images/profile_new.png
  ].each do |stale_exclude|
    if excludes.include?(stale_exclude)
      errors << "_config.yml exclude still contains obsolete entry #{stale_exclude.inspect}"
    end
  end
else
  errors << "_config.yml not found at #{config_path}"
end

abort errors.join("\n") unless errors.empty?
puts "Verified Wave 3B cleanup across #{checked_pages} built pages (#{scanned_text_files} text files scanned): zero legacy JS/globals, zero body <style>, compiled page partials & min() rules, and dead layout/image removal"

# 7. Live JS behavioral suite via Node (enforced in CI, opportunistic in minimal Ruby-only containers)
node_bin = ENV["PATH"].to_s.split(File::PATH_SEPARATOR).map { |d| File.join(d, "node") }.find { |p| File.file?(p) && File.executable?(p) }
js_test = File.join(root, "test/main_js_test.js")
if node_bin
  out, err, status = Open3.capture3(node_bin, js_test, site)
  puts out unless out.empty?
  unless status.success?
    abort "main_js_test.js failed (exit=#{status.exitstatus}):\n#{err}"
  end
elsif ENV["CI"] == "true" || ENV["REQUIRE_NODE"] == "1"
  abort "Node.js is required in CI to execute #{js_test}, but 'node' was not found on PATH"
else
  puts "Note: 'node' not found in this container; run `node test/main_js_test.js _site` on host to verify live JS behavior"
end
