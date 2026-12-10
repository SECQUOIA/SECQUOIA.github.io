# Regression test for issue #226:
# 1. _data/members.yml parses cleanly and renders every active member (14) and alumnus (29)
#    onto 2-members.html with zero missing people, links, bios, or #<id> anchors.
# 2. All section and alumni subgroup headings use consistent capitalization, and all
#    existing section and per-member anchors remain intact and unique.
# 3. 2-members.html has no inline <style> or <script> blocks in <body> and compiled
#    member grid/card styles exist in assets/css/main.css.
# 4. Every publications_query in _data/members.yml renders a /4-publications.html?q=...
#    cross-link on 2-members.html and matches >= 1 real entry in _data/citations.csv.
# 5. Every .webp shipped in _site/assets/images/members/ is referenced on 2-members.html
#    (preventing unreferenced alumni portraits from bloating _site/).
require "cgi"
require "csv"
require "nokogiri"
require "uri"
require "yaml"

root = File.expand_path("..", __dir__)
site = ARGV[0] ? File.expand_path(ARGV[0]) : File.join(root, "_site")
members_yml = File.join(root, "_data/members.yml")
members_html = File.join(site, "2-members.html")

abort "Missing _data/members.yml" unless File.file?(members_yml)
abort "Built members page not found: #{members_html}" unless File.file?(members_html)

data = YAML.load_file(members_yml)
doc = Nokogiri::HTML(File.read(members_html))
errors = []

def strip_diacritics_downcase(str)
  str.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase
end

# 1. No inline <style> inside <body> and no <script> inside <main>; valid HTML nesting; compiled member styles present in main.css
errors << "2-members.html: unexpected inline <style> in <body>" unless doc.css("body style").empty?
errors << "2-members.html: unexpected inline <script> in <main>" unless doc.css("main script").empty?
errors << "2-members.html: invalid HTML nesting (<ul> inside <span>)" unless doc.css("span ul").empty?
doc.css("li.alumni-item").each do |li|
  errors << "2-members.html: double period in alumni item #{li.text.strip.inspect}" if li.text.include?("..")
end

css = File.read(File.join(site, "assets/css/main.css"))
%w[.member-grid .member-card .member-pub-link .alumni-list .map-embed].each do |sel|
  errors << "assets/css/main.css: missing compiled selector #{sel}" unless css.include?(sel)
end

# 2. Section anchors, individual anchors, and heading capitalization parity
expected_group_headings = {
  "pi" => "Principal Investigator",
  "postdocs" => "Postdoctoral Associates",
  "phds" => "Doctoral Students",
  "masters" => "Master's Students",
  "undergraduate" => "Undergraduates"
}
expected_alumni_headings = {
  "alumni-postdocs" => "Postdoctoral Associates",
  "alumni-visiting-scholars" => "Visiting Scholars",
  "alumni-undergraduates" => "Undergraduates"
}

%w[member-nav pi postdocs phds masters undergraduate alumni map].each do |sec_id|
  matches = doc.css("##{sec_id}")
  errors << "2-members.html: expected exactly 1 ##{sec_id}, found #{matches.length}" unless matches.length == 1
end

expected_group_headings.each do |sec_id, expected_title|
  h2 = doc.at_css("section##{sec_id} h2")&.text.to_s.strip
  errors << "2-members.html: section ##{sec_id} heading #{h2.inspect} != #{expected_title.inspect}" unless h2 == expected_title
end

expected_alumni_headings.each do |sub_id, expected_title|
  h3 = doc.at_css("section#alumni h3##{sub_id}")&.text.to_s.strip
  errors << "2-members.html: alumni heading ##{sub_id} #{h3.inspect} != #{expected_title.inspect}" unless h3 == expected_title
end

# Verify all 14 original active member slugs & names plus 29 alumni names render completely
groups = data["groups"] || []
active_members = groups.flat_map { |g| g["members"] || [] }
alumni_groups = data["alumni"] || []
alumni_members = alumni_groups.flat_map { |g| g["members"] || [] }

expected_active_ids = %w[
  david-bernal
  bruna-araujo
  albert-lee
  anurag-ramesh
  yirang-park
  sergey-gusev
  andres-cabeza
  anja-hribljan
  mohamed-mazhar-laljee
  da-yuan-lin
  woosik-kim
  rohan-patel
  rogerio-ritto-pais
  luana-garcia
]
actual_active_ids = active_members.map { |m| m["id"].to_s }
missing_ids = expected_active_ids - actual_active_ids
errors << "_data/members.yml: missing active member IDs #{missing_ids.inspect}" unless missing_ids.empty?

active_members.each do |member|
  mid = member["id"].to_s
  card = doc.at_css("article##{mid}.member-card")
  if card.nil?
    errors << "2-members.html: missing member card article##{mid}.member-card"
    next
  end
  rendered_name = card.at_css("h3")&.text.to_s.strip
  errors << "2-members.html: card ##{mid} name #{rendered_name.inspect} != #{member['name'].inspect}" unless rendered_name == member["name"]

  (member["bio"] || []).each do |bullet|
    unless card.text.include?(bullet)
      errors << "2-members.html: card ##{mid} missing bio line #{bullet.inspect}"
    end
  end
  if member["research_topics"] && !card.text.include?(member["research_topics"])
    errors << "2-members.html: card ##{mid} missing research_topics #{member['research_topics'].inspect}"
  end
  (member["links"] || {}).each do |platform, url|
    next if url.to_s.strip.empty?
    unless card.at_css("a[href='#{url}']")
      errors << "2-members.html: card ##{mid} missing #{platform} link #{url}"
    end
  end
end

alumni_section = doc.at_css("section#alumni")
if alumni_section.nil?
  errors << "2-members.html: missing #alumni section"
else
  rendered_alumni = alumni_section.css("li.alumni-item")
  errors << "2-members.html: rendered alumni count #{rendered_alumni.length} != YAML count #{alumni_members.length}" unless rendered_alumni.length == alumni_members.length
  errors << "_data/members.yml: expected >= 29 alumni entries, found #{alumni_members.length}" if alumni_members.length < 29

  alumni_members.each do |person|
    item = rendered_alumni.find { |li| li.text.include?(person["name"].to_s) && li.text.include?(person["year"].to_s) }
    if item.nil?
      errors << "2-members.html: missing alumni entry #{person['year']} #{person['name']}"
      next
    end
    if person["affiliation"] && !item.text.include?(person["affiliation"].to_s)
      errors << "2-members.html: alumni #{person['name']} missing affiliation #{person['affiliation'].inspect}"
    end
    if person["affiliation_url"] && item.at_css("a[href='#{person['affiliation_url']}']").nil?
      errors << "2-members.html: alumni #{person['name']} missing affiliation link #{person['affiliation_url']}"
    end
    (person["links"] || {}).each do |platform, url|
      next if url.to_s.strip.empty?
      unless item.at_css("a[href='#{url}']")
        errors << "2-members.html: alumni #{person['name']} missing #{platform} link #{url}"
      end
    end
  end
end

# 3. Every publications_query renders a valid /4-publications.html?q=... link and matches >= 1 citation
citations = CSV.read(File.join(root, "_data/citations.csv"), headers: true)
normalized_authors = citations.map { |r| strip_diacritics_downcase(r["Authors"]) }

pub_links = doc.css('a[href*="/4-publications.html?q="]')
errors << "2-members.html: expected member publication cross-links, found none" if pub_links.empty?

expected_queries = (active_members + alumni_members).filter_map { |p| p["publications_query"]&.to_s&.strip }.reject(&:empty?)
if pub_links.length != expected_queries.length
  errors << "2-members.html: rendered publication cross-links (#{pub_links.length}) != YAML publications_query count (#{expected_queries.length})"
end

pub_links.each do |link|
  href = link["href"].to_s
  parsed = URI.parse(href)
  params = CGI.parse(parsed.query.to_s)
  q = params["q"]&.first.to_s.strip
  if q.empty?
    errors << "2-members.html: empty ?q= parameter in #{href.inspect}"
    next
  end
  norm_q = strip_diacritics_downcase(q)
  match_count = normalized_authors.count { |a| a.include?(norm_q) }
  if match_count.zero?
    errors << "2-members.html: publications cross-link #{href.inspect} (q=#{q.inspect}) matches 0 entries in _data/citations.csv"
  end
end

# 4. Built _site/assets/images/members/ ships only portraits actively referenced on 2-members.html
referenced_files = doc.css('img[src*="assets/images/members/"]').map do |img|
  clean = img["src"].to_s.split(/[?#]/, 2).first.to_s
  URI::DEFAULT_PARSER.unescape(clean.split("assets/images/members/", 2)[1].to_s)
end.uniq.sort

built_member_assets = Dir.glob(File.join(site, "assets/images/members/*")).map { |p| File.basename(p) }.sort
unreferenced_built = built_member_assets - referenced_files
unless unreferenced_built.empty?
  errors << "_site/assets/images/members/ contains unreferenced assets: #{unreferenced_built.inspect}"
end

abort errors.join("\n") unless errors.empty?
puts "Verified #{active_members.length} active members, #{alumni_members.length} alumni, #{pub_links.length} publication cross-links, and #{built_member_assets.length} built member portraits"
