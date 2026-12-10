# Regression test for issue #223: CV page must use a native PDF embed without
# the third-party Adobe Document Cloud View SDK.
require "nokogiri"

site_dir = ARGV[0] ? File.expand_path(ARGV[0]) : File.expand_path("../_site", __dir__)
repo_root = File.expand_path("..", __dir__)
cv_path = File.join(site_dir, "files/cv.html")
abort "Built CV page not found: #{cv_path}" unless File.file?(cv_path)

html = File.read(cv_path)
doc = Nokogiri::HTML(html)
errors = []

layout_path = File.join(repo_root, "_layouts/pdf.html")
if File.file?(layout_path)
  layout = File.read(layout_path)
  if layout.include?("documentservices.adobe.com") || layout.include?("AdobeDC")
    errors << "_layouts/pdf.html still references Adobe Document Cloud View SDK"
  end
else
  errors << "Expected layout file not found: #{layout_path}"
end

if html.include?("documentservices.adobe.com") || html.include?("AdobeDC")
  errors << "files/cv.html still loads third-party Adobe Document Cloud View SDK"
end

native_obj = doc.at_css('object[type="application/pdf"][data*="CV_DavidBernal.pdf"]')
native_iframe = doc.at_css('iframe[src*="CV_DavidBernal.pdf"]')
if native_obj.nil? && native_iframe.nil?
  errors << "files/cv.html missing native <object type=\"application/pdf\"> or <iframe> embed for CV_DavidBernal.pdf"
elsif native_obj
  label = native_obj["aria-label"].to_s.strip
  title = native_obj["title"].to_s.strip
  errors << "files/cv.html native <object> missing aria-label or title" if label.empty? && title.empty?
  fallback_link = native_obj.at_css('a[href*="CV_DavidBernal.pdf"]')
  errors << "files/cv.html native <object> missing inline fallback link to CV_DavidBernal.pdf" if fallback_link.nil?
elsif native_iframe
  label = native_iframe["aria-label"].to_s.strip
  title = native_iframe["title"].to_s.strip
  errors << "files/cv.html native <iframe> missing aria-label or title" if label.empty? && title.empty?
end

visible_download_buttons = doc.css('a.button[href*="CV_DavidBernal.pdf"]').select do |link|
  link.ancestors("object").empty? && !link.text.strip.empty?
end
if visible_download_buttons.empty?
  errors << "files/cv.html missing visible Download / Open PDF button outside <object>"
end

back_links = doc.css('a.button[href*="1-bernalde.html"]').select { |link| link.ancestors("object").empty? }
errors << "files/cv.html missing Go back link to /1-bernalde.html" if back_links.empty?

abort errors.join("\n") unless errors.empty?
puts "Verified files/cv.html uses a native PDF embed without Adobe View SDK"
