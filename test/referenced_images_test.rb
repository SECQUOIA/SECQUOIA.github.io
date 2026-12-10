# Regression test for scripts/check_referenced_images.sh.
# Pins all referenced-image guard invariants with exact stderr diagnostics:
# 1. Non-WebP extensions (.png/.jpg/.jpeg/.gif/.avif and uppercase) fail,
#    including when a WebP twin coexists (guarding against pipeline precedence bugs).
# 2. Disguised non-WebP bytes (JPEG/JFIF, PNG, or truncated <12B files) fail.
# 3. Missing referenced .webp files and site-escaping '..' paths fail.
# 4. Exact size budgets (300,000 B member portraits, 600,000 B general WebP),
#    including canonicalized '..' portrait-budget checks.
# 5. Multiline <img> tags, single-quoted src, data-src exclusion, third-party URL
#    exemption vs same-site enforcement, and valid .webp/.svg passes.
require "fileutils"
require "open3"
require "tmpdir"

repo_root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
script = File.join(repo_root, "scripts/check_referenced_images.sh")
abort "guard script not found: #{script}" unless File.file?(script)

def run_guard(script, site_dir)
  Open3.capture3("bash", script, site_dir)
end

def valid_webp_bytes(total_bytes = 84)
  # 12-byte RIFF/WEBP header + 8-byte VP8 chunk header = 20 bytes overhead.
  payload_size = [total_bytes - 20, 0].max
  vp8_body = "VP8 ".b + [payload_size].pack("V") + ("\x00".b * payload_size)
  "RIFF".b + [4 + vp8_body.bytesize].pack("V") + "WEBP".b + vp8_body
end

def with_site(html, files = {})
  Dir.mktmpdir do |dir|
    site = File.join(dir, "_site")
    FileUtils.mkdir_p(site)
    File.write(File.join(site, "index.html"), html)
    files.each do |rel_path, content|
      full = File.join(site, rel_path)
      FileUtils.mkdir_p(File.dirname(full))
      File.binwrite(full, content)
    end
    yield site
  end
end

def assert_fails(script, site, expected_err, label)
  _out, err, status = run_guard(script, site)
  if status.success?
    abort "Expected FAIL for #{label}, but guard passed."
  end
  unless err.include?(expected_err)
    abort "Expected stderr for #{label} to include #{expected_err.inspect}, got:\n#{err}"
  end
end

def assert_passes(script, site, label)
  _out, err, status = run_guard(script, site)
  unless status.success?
    abort "Expected PASS for #{label}, but guard failed:\n#{err}"
  end
end

# 1. Every non-WebP raster reference (including uncommon and uppercase extensions) must fail.
%w[png jpg jpeg gif avif bmp PNG].each do |ext|
  with_site(%(<img src="/assets/images/posts/test.#{ext}" alt="x" />)) do |site|
    assert_fails(script, site, "non-WebP extension", ".#{ext} reference")
  end
end

# Guard against pipeline-precedence regressions even when a valid WebP twin coexists.
with_site(
  %(<img src="/assets/images/posts/test.png" alt="x" />\n) +
  %(<img src="/assets/images/posts/test.webp" alt="y" />),
  "assets/images/posts/test.webp" => valid_webp_bytes
) do |site|
  assert_fails(script, site, "non-WebP extension", ".png alongside .webp")
end

# Single-quoted src and multiline <img> tags must be caught.
with_site(%(<img\n  alt="x"\n  src='/assets/images/posts/multiline.jpg'\n/>)) do |site|
  assert_fails(script, site, "non-WebP extension", "multiline single-quoted .jpg")
end

# 2. Disguised JPEG/JFIF, PNG, and truncated (<12B) bytes renamed .webp must fail.
jpeg_bytes = "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01\x01\x01\x00H\x00H\x00\x00\xFF\xD9".b
with_site(
  %(<img src="/assets/images/members/disguised.webp" alt="x" />),
  "assets/images/members/disguised.webp" => jpeg_bytes
) do |site|
  assert_fails(script, site, "invalid WebP header", "JPEG bytes named .webp")
end

png_bytes = "\x89PNG\r\n\x1A\n\x00\x00\x00\rIHDR".b
with_site(
  %(<img src="/assets/images/posts/disguised.webp" alt="x" />),
  "assets/images/posts/disguised.webp" => png_bytes
) do |site|
  assert_fails(script, site, "invalid WebP header", "PNG bytes named .webp")
end

with_site(
  %(<img src="/assets/images/posts/truncated.webp" alt="x" />),
  "assets/images/posts/truncated.webp" => "RIFF".b
) do |site|
  assert_fails(script, site, "invalid WebP header", "4-byte truncated .webp")
end

# 3. Missing referenced .webp (including same-site absolute URL) and site-escaping paths must fail.
with_site(%(<img src="/assets/images/posts/missing.webp" alt="x" />)) do |site|
  assert_fails(script, site, "missing referenced WebP", "missing local .webp")
end

with_site(%(<img src="https://secquoia.github.io/assets/images/posts/missing.webp" alt="x" />)) do |site|
  assert_fails(script, site, "missing referenced WebP", "missing same-site absolute .webp")
end

with_site(%(<img src="/assets/images/../../../etc/escape.webp" alt="x" />)) do |site|
  assert_fails(script, site, "path escapes site root", "site-escaping '..' path")
end

# 4. Exact size boundaries (300,000 B portraits; 600,000 B general) and '..' portrait canonicalization.
with_site(
  %(<img src="/assets/images/members/exact.webp" alt="x" />\n) +
  %(<img src="/assets/images/posts/exact.webp" alt="y" />),
  "assets/images/members/exact.webp" => valid_webp_bytes(300_000),
  "assets/images/posts/exact.webp" => valid_webp_bytes(600_000)
) do |site|
  assert_passes(script, site, "exact 300,000 B portrait and 600,000 B general boundaries")
end

with_site(
  %(<img src="/assets/images/members/over.webp" alt="x" />),
  "assets/images/members/over.webp" => valid_webp_bytes(300_001)
) do |site|
  assert_fails(script, site, "oversized member portrait", "300,001 B member portrait")
end

with_site(
  %(<img src="/assets/images/posts/../members/over.webp" alt="x" />),
  "assets/images/members/over.webp" => valid_webp_bytes(300_001)
) do |site|
  assert_fails(script, site, "oversized member portrait", "canonicalized '..' member portrait budget")
end

with_site(
  %(<img src="/assets/images/posts/over.webp" alt="x" />),
  "assets/images/posts/over.webp" => valid_webp_bytes(600_001)
) do |site|
  assert_fails(script, site, "oversized general WebP", "600,001 B general WebP")
end

# 5. Valid RIFF/WEBP (including uppercase .WEBP, query string, single quotes), .svg,
#    data-src ignored, and third-party external/protocol-relative URLs skipped.
with_site(
  %(<img src="/assets/images/members/ok.webp" data-src="/assets/images/posts/ignored.png" alt="x" />\n) +
  %(<img src='assets/images/posts/OK.WEBP?v=1' alt="y" />\n) +
  %(<img src="/assets/images/icon.svg" alt="logo" />\n) +
  %(<img src="https://example.com/assets/images/diagram.png" alt="ext1" />\n) +
  %(<img src="//cdn.example.com/assets/images/diagram.webp" alt="ext2" />),
  "assets/images/members/ok.webp" => valid_webp_bytes(100_000),
  "assets/images/posts/OK.WEBP" => valid_webp_bytes(350_000)
) do |site|
  assert_passes(script, site, "valid WebP, SVG, data-src exclusion, and external hosts")
end

puts "referenced-images guard enforces WebP extensions, RIFF/WEBP headers, canonical paths, existence, and exact size budgets"
