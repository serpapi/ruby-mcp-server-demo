class GoogleRankTool < MCP::Tool
  tool_name "google_rank"
  title "Google rank checker"
  description "Finds where a domain ranks in Google's organic results for a search query"

  input_schema(
    properties: {
      query: { type: "string", description: "The search query to check" },
      domain: { type: "string", description: "Domain to look for, e.g. serpapi.com" },
      location: { type: "string", description: "Optional location, e.g. Austin, Texas" },
    },
    required: ["query", "domain"]
  )

  output_schema(
    properties: {
      query: { type: "string" },
      domain: { type: "string" },
      position: { anyOf: [{ type: "integer" }, { type: "null" }] },
      url: { anyOf: [{ type: "string" }, { type: "null" }] },
      title: { anyOf: [{ type: "string" }, { type: "null" }] },
    },
    required: ["query", "domain", "position"]
  )

  annotations(
    read_only_hint: true,
    destructive_hint: false,
    idempotent_hint: true,
    open_world_hint: true
  )

  class << self
    def call(query:, domain:, location: nil, server_context:)
      results = Serp.organic_results(query: query, location: location)
      hit = results.find { |r| URI(r[:link]).host.to_s.end_with?(domain) }

      data = {
        query: query,
        domain: domain,
        position: hit && hit[:position],
        url: hit && hit[:link],
        title: hit && hit[:title],
      }

      MCP::Tool::Response.new(
        [{ type: "text", text: data.to_json }],
        structured_content: data
      )
    rescue StandardError => e
      MCP::Tool::Response.new(
        [{ type: "text", text: "Rank check failed: #{e.message}" }],
        error: true
      )
    end
  end
end
