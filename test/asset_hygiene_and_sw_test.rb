# Regression test for issue #221:
# 1. scripts/check_referenced_images.sh must reject disguised non-WebP bytes and oversized portraits
#    with specific diagnostics, and pass on valid WebP fixtures.
# 2. assets/images/banner.webp and assets/images/banner-mobile.webp must stay within hero budgets.
# 3. Built sw.js must not unconditionally precache banner.webp or hardcode static 'secquoia-v3',
#    must keep caches.delete cleanup, and every built urlsToCache entry must exist in _site.
# 4. .github/workflows/link-checker.yml must declare issues: write and auto-close bot-authored
#    link-checker alert issues on passing scheduled runs.
require "fileutils"
require "open3"
require "tmpdir"
require "yaml"

repo_root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
site_dir = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(repo_root, "_site")
script = File.join(repo_root, "scripts/check_referenced_images.sh")
abort "guard script not found: #{script}" unless File.file?(script)

errors = []

def run_guard(script, dir)
  Open3.capture3("bash", script, dir)
end

def valid_webp_bytes(total_bytes)
  # 12-byte RIFF/WEBP header + 8-byte VP8 chunk header = 20 bytes overhead.
  payload_size = [total_bytes - 20, 0].max
  vp8_body = "VP8 ".b + [payload_size].pack("V") + ("\x00".b * payload_size)
  "RIFF".b + [4 + vp8_body.bytesize].pack("V") + "WEBP".b + vp8_body
end

# 1a. A JPEG/JFIF file renamed .webp must FAIL with an invalid-header diagnostic.
Dir.mktmpdir do |dir|
  fake_site = File.join(dir, "_site")
  img_dir = File.join(fake_site, "assets/images/members")
  FileUtils.mkdir_p(img_dir)
  File.binwrite(File.join(img_dir, "disguised.webp"), "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01\x01\x01\x00H\x00H\x00\x00\xFF\xD9".b)
  File.write(File.join(fake_site, "index.html"), '<img src="/assets/images/members/disguised.webp" alt="x" />')
  _out, err, status = run_guard(script, fake_site)
  if status.success? || !err.include?("invalid WebP header")
    errors << "scripts/check_referenced_images.sh failed to reject JPEG bytes named .webp cleanly (exit=#{status.exitstatus}, stderr=#{err.strip.inspect})"
  end
end

# 1b. An oversized (>300 KB) WebP member portrait must FAIL with an oversized-portrait diagnostic.
Dir.mktmpdir do |dir|
  fake_site = File.join(dir, "_site")
  img_dir = File.join(fake_site, "assets/images/members")
  FileUtils.mkdir_p(img_dir)
  File.binwrite(File.join(img_dir, "oversized.webp"), valid_webp_bytes(350_000))
  File.write(File.join(fake_site, "index.html"), '<img src="/assets/images/members/oversized.webp" alt="x" />')
  _out, err, status = run_guard(script, fake_site)
  if status.success? || !err.include?("oversized member portrait")
    errors << "scripts/check_referenced_images.sh failed to reject a 350 KB member portrait cleanly (exit=#{status.exitstatus}, stderr=#{err.strip.inspect})"
  end
end

# 1c. A valid in-budget WebP member portrait must PASS.
Dir.mktmpdir do |dir|
  fake_site = File.join(dir, "_site")
  img_dir = File.join(fake_site, "assets/images/members")
  FileUtils.mkdir_p(img_dir)
  File.binwrite(File.join(img_dir, "valid.webp"), valid_webp_bytes(100_000))
  File.write(File.join(fake_site, "index.html"), '<img src="/assets/images/members/valid.webp" alt="x" />')
  _out, err, status = run_guard(script, fake_site)
  unless status.success?
    errors << "scripts/check_referenced_images.sh unexpectedly failed on a valid member portrait (stderr=#{err.strip.inspect})"
  end
end

# 2. Desktop and mobile hero banners must be valid RIFF/WEBP within their size budgets.
{
  "assets/images/banner.webp" => 350_000,
  "assets/images/banner-mobile.webp" => 200_000
}.each do |rel_banner, max_bytes|
  banner_path = File.join(repo_root, rel_banner)
  if File.file?(banner_path)
    banner_bytes = File.binread(banner_path)
    unless banner_bytes.byteslice(0, 4) == "RIFF".b && banner_bytes.byteslice(8, 4) == "WEBP".b
      errors << "#{rel_banner} does not have a valid RIFF/WEBP header"
    end
    if banner_bytes.bytesize > max_bytes
      errors << "#{rel_banner} is #{banner_bytes.bytesize} bytes (expected <= #{max_bytes} bytes)"
    end
  else
    errors << "#{rel_banner} not found"
  end
end

# 3. Service Worker invariants (source relative_url + built cache versioning, cleanup, and existing targets).
sw_src_path = File.join(repo_root, "sw.js")
if File.file?(sw_src_path)
  sw_src = File.read(sw_src_path)
  urls_block = sw_src[/urlsToCache\s*=\s*\[(.*?)\]/m, 1].to_s
  entries = urls_block.lines.map(&:strip).reject { |l| l.empty? || l.start_with?("//") }
  if entries.empty?
    errors << "source sw.js has empty urlsToCache"
  elsif entries.any? { |entry| !entry.include?("relative_url") }
    errors << "source sw.js urlsToCache contains path(s) not using relative_url"
  end
else
  errors << "Source sw.js not found at #{sw_src_path}"
end

config_path = File.join(repo_root, "_config.yml")
baseurl = File.file?(config_path) ? YAML.load_file(config_path)["baseurl"].to_s.sub(%r{/\z}, "") : ""

sw_path = File.join(site_dir, "sw.js")
if File.file?(sw_path)
  sw = File.read(sw_path)
  if sw.include?("{{") || sw.include?("{%")
    errors << "built sw.js contains unexpanded Liquid syntax"
  end
  if sw.match?(/urlsToCache\s*=\s*\[[^\]]*banner\.webp/m)
    errors << "sw.js unconditionally precaches banner.webp in urlsToCache"
  end
  if sw.include?("const CACHE_NAME = 'secquoia-v3';") || sw.include?('const CACHE_NAME = "secquoia-v3";')
    errors << "sw.js still hardcodes static CACHE_NAME 'secquoia-v3' instead of build-derived versioning"
  end
  unless sw.match?(/const CACHE_NAME = ['"]secquoia-\d{14}['"];/)
    errors << "built sw.js CACHE_NAME does not match expected build-derived timestamp pattern"
  end
  unless sw.include?("caches.delete")
    errors << "built sw.js is missing caches.delete cleanup in activate handler"
  end

  built_urls_block = sw[/urlsToCache\s*=\s*\[(.*?)\]/m, 1].to_s
  built_urls = built_urls_block.scan(/'([^']+)'|"([^"]+)"/).flatten.compact
  if built_urls.empty?
    errors << "built sw.js has empty urlsToCache"
  else
    built_urls.each do |u|
      rel = u.delete_prefix(baseurl).delete_prefix("/")
      rel = "index.html" if rel.empty?
      target = File.join(site_dir, rel)
      unless File.file?(target)
        errors << "built sw.js precaches missing site asset #{u.inspect} (expected #{rel})"
      end
    end
  end
else
  errors << "Built sw.js not found at #{sw_path}"
end

# 4. Periodic link checker workflow declares issues: write and auto-closes bot-authored alerts.
lc_path = File.join(repo_root, ".github/workflows/link-checker.yml")
if File.file?(lc_path)
  lc = YAML.load_file(lc_path)
  issues_perm = lc.dig("permissions", "issues") || lc.dig("jobs", "link-check", "permissions", "issues")
  unless issues_perm == "write"
    errors << ".github/workflows/link-checker.yml must declare permissions.issues: write"
  end
  steps = lc.dig("jobs", "link-check", "steps") || []
  close_step = steps.find do |s|
    cond = s["if"].to_s
    cond.include?("steps.all_links.outcome == 'success'") && cond.include?("github.event_name == 'schedule'")
  end
  if close_step.nil?
    errors << ".github/workflows/link-checker.yml missing scheduled-success auto-close step"
  else
    script_body = close_step.dig("with", "script").to_s
    unless script_body.include?("link-checker,automated") &&
           script_body.include?("github-actions[bot]") &&
           script_body.include?("state: 'closed'") &&
           script_body.include?("createComment") &&
           script_body.include?("/actions/runs/")
      errors << ".github/workflows/link-checker.yml auto-close step missing bot guard, comment with run link, or close call"
    end
  end
else
  errors << ".github/workflows/link-checker.yml not found"
end

abort errors.join("\n") unless errors.empty?
puts "Verified image magic-byte/size guards, hero banner budgets, Service Worker caching, and link-checker auto-close invariants"
