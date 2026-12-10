# Regression test for issue #202: referenced member portraits must be genuine
# RIFF/WEBP files without EXIF/XMP metadata chunks, within the portrait size
# budget, and with HTML width/height attributes matching decoded pixel dimensions.
require "nokogiri"
require "uri"

site_dir = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("../_site", __dir__)
members_html = File.join(site_dir, "2-members.html")
abort "Built members page not found: #{members_html}" unless File.file?(members_html)

MAX_PORTRAIT_BYTES = 300_000 # README.md guidance: keep typical member photos < 300 KB
doc = Nokogiri::HTML(File.read(members_html))
member_imgs = doc.css('img[src*="assets/images/members/"]')
abort "No member portrait <img> tags found in #{members_html}" if member_imgs.empty?

def webp_chunks(bytes)
  chunks = []
  pos = 12
  while pos + 8 <= bytes.bytesize
    fourcc = bytes.byteslice(pos, 4)
    size = bytes.byteslice(pos + 4, 4).unpack1("V")
    chunks << [fourcc, size, pos + 8]
    pos += 8 + size + (size.odd? ? 1 : 0)
  end
  chunks
end

def webp_dimensions(bytes, chunks)
  chunks.each do |fourcc, size, offset|
    case fourcc
    when "VP8X".b
      next if size < 10
      w = 1 + bytes.getbyte(offset + 4) + (bytes.getbyte(offset + 5) << 8) + (bytes.getbyte(offset + 6) << 16)
      h = 1 + bytes.getbyte(offset + 7) + (bytes.getbyte(offset + 8) << 8) + (bytes.getbyte(offset + 9) << 16)
      return [w, h]
    when "VP8 ".b
      next if size < 10
      w = bytes.byteslice(offset + 6, 2).unpack1("v") & 0x3FFF
      h = bytes.byteslice(offset + 8, 2).unpack1("v") & 0x3FFF
      return [w, h]
    when "VP8L".b
      next if size < 5
      bits = bytes.byteslice(offset + 1, 4).unpack1("V")
      w = (bits & 0x3FFF) + 1
      h = ((bits >> 14) & 0x3FFF) + 1
      return [w, h]
    end
  end
  nil
end

errors = []
checked = 0

member_imgs.each do |img|
  src = img["src"].to_s.strip
  rel = URI(src).path.delete_prefix("/")
  path = File.join(site_dir, rel)
  unless File.file?(path)
    errors << "#{rel}: referenced portrait missing in built site"
    next
  end

  checked += 1
  bytes = File.binread(path)
  is_webp = bytes.bytesize >= 12 &&
            bytes.byteslice(0, 4) == "RIFF".b &&
            bytes.byteslice(8, 4) == "WEBP".b
  if is_webp
    chunks = webp_chunks(bytes)
    meta_chunks = chunks.select { |fourcc, _, _| fourcc == "EXIF".b || fourcc == "XMP ".b }
    unless meta_chunks.empty?
      summary = meta_chunks.map { |c, sz, _| "#{c.strip}(#{sz}B)" }.join(", ")
      errors << "#{rel}: contains embedded metadata chunks: #{summary}"
    end

    dims = webp_dimensions(bytes, chunks)
    if dims.nil?
      errors << "#{rel}: unable to decode WebP canvas dimensions"
    else
      html_w = img["width"].to_s.strip
      html_h = img["height"].to_s.strip
      unless html_w == dims[0].to_s && html_h == dims[1].to_s
        errors << "#{rel}: HTML dimensions #{html_w}x#{html_h} do not match decoded WebP #{dims[0]}x#{dims[1]}"
      end
    end
  else
    magic = bytes.byteslice(0, 12).unpack1("H*")
    errors << "#{rel}: expected RIFF/WEBP header, got magic #{magic} (#{bytes.bytesize} bytes)"
  end

  if bytes.bytesize > MAX_PORTRAIT_BYTES
    errors << "#{rel}: #{bytes.bytesize} bytes exceeds #{MAX_PORTRAIT_BYTES}-byte portrait budget"
  end
end

abort errors.join("\n") unless errors.empty?
puts "Verified #{checked} referenced member portraits are valid metadata-free WebP images <= #{MAX_PORTRAIT_BYTES} bytes with matching dimensions"
