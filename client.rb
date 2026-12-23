# A Ruby MCP client for the rank tracker.
#
#   bundle exec ruby client.rb                             # launches server.rb over stdio
#   bundle exec ruby client.rb http://localhost:9292       # config.ru (rackup)
#   bundle exec ruby client.rb http://localhost:3000/mcp   # the Rails app in app/
#
# Optional: QUERY and DOMAIN environment variables choose what to look up.
require "mcp"

url = ARGV[0]
query = ENV.fetch("QUERY", "ruby mcp server")
domain = ENV.fetch("DOMAIN", "serpapi.com")

transport =
  if url
    MCP::Client::HTTP.new(url: url)
  else
    # The spawned server does not inherit this process's environment,
    # so everything it needs is passed explicitly.
    MCP::Client::Stdio.new(
      command: "bundle",
      args: ["exec", "ruby", File.expand_path("server.rb", __dir__)],
      env: {
        "BUNDLE_GEMFILE" => File.expand_path("Gemfile", __dir__),
        "SERPAPI_API_KEY" => ENV.fetch("SERPAPI_API_KEY"),
      },
      read_timeout: 60
    )
  end

client = MCP::Client.new(transport: transport)
client.connect

puts "Tools"
client.tools.each { |tool| puts "  #{tool.name}: #{tool.description}" }

puts "\nResources"
client.resources.each { |resource| puts "  #{resource["uri"]}" }
keywords = client.read_resource(uri: "rank://tracked-keywords").first["text"]
puts "  tracked keywords: #{keywords.split("\n").join(", ")}"

if client.skills_capability
  puts "\nSkills"
  client.list_skills.skills.each do |skill|
    puts "  #{skill.uri}: #{skill.frontmatter["description"]}"
  end
end

puts "\nCalling google_rank for #{query.inspect} and #{domain}"
response = client.call_tool(name: "google_rank", arguments: { query: query, domain: domain })
result = response["result"]

if result["isError"]
  puts "  #{result["content"].first["text"]}"
else
  data = result["structuredContent"]
  if data["position"]
    puts "  ##{data["position"]}: #{data["title"]} (#{data["url"]})"
  else
    puts "  #{domain} is not on the first page"
  end
end

transport.close
