# Regression test for issue #221:
# 1. scripts/check_referenced_images.sh must reject disguised non-WebP bytes and oversized portraits.
# 2. assets/images/banner.webp must stay within desktop hero size budget.
# 3. Built sw.js must not unconditionally precache banner.webp or hardcode static 'secquoia-v3',
#    and source sw.js must use Jekyll relative_url for precached paths.
# 4. .github/workflows/link-checker.yml must auto-close stale link-checker issues on passing scheduled runs.
require "tmpdir"
require "fileutils"
require "yaml"

repo_root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
site_dir = ARGV[1] ? File.expand_path(ARGV[1]) : File.join(repo_root, "_site")
script = File.join(repo_root, "scripts/check_referenced_images.sh")
abort "guard script not found: #{script}" unless File.file?(script)

errors = []

def guard_passes?(script, dir)
  system("bash", script, dir, out: File::NULL, err: File::NULL)
end

# 1a. A JPEG/JFIF file renamed .webp must FAIL the referenced-image guard.
Dir.mktmpdir do |dir|
  fake_site = File.join(dir, "_site")
  img_dir = File.join(fake_site, "assets/images/members")
  FileUtils.mkdir_p(img_dir)
  File.binwrite(File.join(img_dir, "disguised.webp"), "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01\x01\x01\x00H\x00H\x00\x00\xFF\xD9".b)
  File.write(File.join(fake_site, "index.html"), '<img src="/assets/images/members/disguised.webp" alt="x" />')
  if guard_passes?(script, fake_site)
    errors << "scripts/check_referenced_images.sh passed on a JPEG/JFIF file named .webp"
  end
end

# 1b. An oversized (>300 KB) WebP member portrait must FAIL the referenced-image guard.
Dir.mktmpdir do |dir|
  fake_site = File.join(dir, "_site")
  img_dir = File.join(fake_site, "assets/images/members")
  FileUtils.mkdir_p(img_dir)
  vp8_body = "VP8 ".b + [350_000].pack("V") + ("\x00".b * 350_000)
  payload = "RIFF".b + [4 + vp8_body.bytesize].pack("V") + "WEBP".b + vp8_body
  File.binwrite(File.join(img_dir, "oversized.webp"), payload)
  File.write(File.join(fake_site, "index.html"), '<img src="/assets/images/members/oversized.webp" alt="x" />')
  if guard_passes?(script, fake_site)
    errors << "scripts/check_referenced_images.sh passed on a 350 KB member portrait .webp"
  end
end

# 2. Desktop hero banner must be valid RIFF/WEBP and <= 350 KB.
banner_path = File.join(repo_root, "assets/images/banner.webp")
if File.file?(banner_path)
  banner_bytes = File.binread(banner_path)
  unless banner_bytes.byteslice(0, 4) == "RIFF".b && banner_bytes.byteslice(8, 4) == "WEBP".b
    errors << "assets/images/banner.webp does not have a valid RIFF/WEBP header"
  end
  if banner_bytes.bytesize > 350_000
    errors << "assets/images/banner.webp is #{banner_bytes.bytesize} bytes (expected <= 350000 bytes)"
  end
else
  errors << "assets/images/banner.webp not found"
end

# 3. Service Worker must not unconditionally precache banner.webp or hardcode 'secquoia-v3',
#    and must use Liquid relative_url for precached paths in source sw.js.
sw_src_path = File.join(repo_root, "sw.js")
if File.file?(sw_src_path)
  sw_src = File.read(sw_src_path)
  urls_block = sw_src[/urlsToCache\s*=\s*\[(.*?)\]/m, 1].to_s
  entries = urls_block.scan(/'([^']+)'|"([^"]+)"/).flatten.compact
  if entries.empty?
    errors << "source sw.js has empty urlsToCache"
  elsif entries.any? { |entry| !entry.include?("relative_url") }
    errors << "source sw.js urlsToCache contains path(s) not using relative_url"
  end
else
  errors << "Source sw.js not found at #{sw_src_path}"
end

sw_path = File.join(site_dir, "sw.js")
if File.file?(sw_path)
  sw = File.read(sw_path)
  if sw.match?(/urlsToCache\s*=\s*\[[^\]]*banner\.webp/m)
    errors << "sw.js unconditionally precaches banner.webp in urlsToCache"
  end
  if sw.include?("const CACHE_NAME = 'secquoia-v3';") || sw.include?('const CACHE_NAME = "secquoia-v3";')
    errors << "sw.js still hardcodes static CACHE_NAME 'secquoia-v3' instead of build-derived versioning"
  end
  unless sw.match?(/const CACHE_NAME = ['"]secquoia-\d{14}['"];/)
    errors << "built sw.js CACHE_NAME does not match expected build-derived timestamp pattern"
  end
else
  errors << "Built sw.js not found at #{sw_path}"
end

# 4. Periodic link checker workflow auto-closes stale link-checker issues on passing scheduled runs.
lc_path = File.join(repo_root, ".github/workflows/link-checker.yml")
if File.file?(lc_path)
  lc = YAML.load_file(lc_path)
  steps = lc.dig("jobs", "link-check", "steps") || []
  close_step = steps.find do |s|
    cond = s["if"].to_s
    cond.include?("steps.all_links.outcome == 'success'") && cond.include?("github.event_name == 'schedule'")
  end
  if close_step.nil?
    errors << ".github/workflows/link-checker.yml missing scheduled-success auto-close step"
  else
    script_body = close_step.dig("with", "script").to_s
    unless script_body.include?("link-checker") && script_body.include?("state: 'closed'")
      errors << ".github/workflows/link-checker.yml auto-close step does not close 'link-checker' issues"
    end
  end
else
  errors << ".github/workflows/link-checker.yml not found"
end

abort errors.join("\n") unless errors.empty?
puts "Verified image magic-byte/size guards, banner.webp budget, Service Worker caching, and link-checker auto-close invariants"
