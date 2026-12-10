# Regression test for scripts/check_referenced_images.sh.
# Pins all referenced-image guard invariants:
# 1. Non-WebP raster extensions (.png/.jpg/.jpeg/.gif) fail, including when a
#    WebP twin coexists (guarding against the historical grep/pipe precedence bug).
# 2. Disguised non-WebP bytes (JPEG/JFIF or PNG renamed .webp) fail.
# 3. Missing referenced .webp files fail.
# 4. Oversized .webp files (>300 KB under assets/images/members/, >600 KB
#    elsewhere) fail.
# 5. Valid RIFF/WEBP images within their budgets pass.
require "tmpdir"
require "fileutils"

repo_root = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("..", __dir__)
script = File.join(repo_root, "scripts/check_referenced_images.sh")
abort "guard script not found: #{script}" unless File.file?(script)

def guard_passes?(script, site_dir)
  system("bash", script, site_dir, out: File::NULL, err: File::NULL)
end

def valid_webp_bytes(payload_size = 64)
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

# 1. Every non-WebP raster reference under assets/images must fail the guard.
%w[png jpg jpeg gif].each do |ext|
  with_site(%(<img src="/assets/images/posts/test.#{ext}" alt="x" />)) do |site|
    if guard_passes?(script, site)
      abort "Expected the guard to FAIL for a .#{ext} reference, but it passed."
    end
  end
end

# Guard against pipeline-precedence regressions even when a valid WebP twin coexists.
with_site(
  %(<img src="/assets/images/posts/test.png" alt="x" />\n) +
  %(<img src="/assets/images/posts/test.webp" alt="y" />),
  "assets/images/posts/test.webp" => valid_webp_bytes
) do |site|
  if guard_passes?(script, site)
    abort "Expected the guard to FAIL when a .png is referenced alongside a .webp, but it passed."
  end
end

# 2. Disguised JPEG/JFIF or PNG bytes renamed .webp must fail.
jpeg_bytes = "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00\x01\x01\x01\x00H\x00H\x00\x00\xFF\xD9".b
with_site(
  %(<img src="/assets/images/members/disguised.webp" alt="x" />),
  "assets/images/members/disguised.webp" => jpeg_bytes
) do |site|
  if guard_passes?(script, site)
    abort "Expected the guard to FAIL for JPEG bytes named .webp, but it passed."
  end
end

png_bytes = "\x89PNG\r\n\x1A\n\x00\x00\x00\rIHDR".b
with_site(
  %(<img src="/assets/images/posts/disguised.webp" alt="x" />),
  "assets/images/posts/disguised.webp" => png_bytes
) do |site|
  if guard_passes?(script, site)
    abort "Expected the guard to FAIL for PNG bytes named .webp, but it passed."
  end
end

# 3. A missing referenced .webp file must fail rather than skipping header/size validation.
with_site(%(<img src="/assets/images/posts/missing.webp" alt="x" />)) do |site|
  if guard_passes?(script, site)
    abort "Expected the guard to FAIL for a missing .webp file, but it passed."
  end
end

# 4. Oversized .webp assets must fail (300 KB portrait budget, 600 KB general budget).
with_site(
  %(<img src="/assets/images/members/too-large.webp" alt="x" />),
  "assets/images/members/too-large.webp" => valid_webp_bytes(310_000)
) do |site|
  if guard_passes?(script, site)
    abort "Expected the guard to FAIL for a >300 KB member portrait .webp, but it passed."
  end
end

with_site(
  %(<img src="/assets/images/posts/too-large.webp" alt="x" />),
  "assets/images/posts/too-large.webp" => valid_webp_bytes(620_000)
) do |site|
  if guard_passes?(script, site)
    abort "Expected the guard to FAIL for a >600 KB general .webp, but it passed."
  end
end

# 5. Valid RIFF/WEBP references within their budgets must pass.
with_site(
  %(<img src="/assets/images/members/ok.webp" alt="x" />\n) +
  %(<img src="assets/images/posts/ok.webp?v=1" alt="y" />),
  "assets/images/members/ok.webp" => valid_webp_bytes(100_000),
  "assets/images/posts/ok.webp" => valid_webp_bytes(350_000)
) do |site|
  unless guard_passes?(script, site)
    abort "Expected the guard to PASS for valid in-budget .webp references, but it failed."
  end
end

puts "referenced-images guard enforces WebP extensions, RIFF/WEBP headers, existence, and size budgets"
