# The rank tracker MCP server: one tool, one resource, one prompt, and one skill.
# server.rb (stdio) and config.ru (Streamable HTTP) both load this file.
require "mcp"
require "serpapi"
require "json"
require "uri"

module Serp
  # One client for every search. `persistent: false` opens a connection per
  # request, so the client is safe to share between threads.
  def self.client
    @client ||= SerpApi::Client.new(
      engine: "google",
      api_key: ENV.fetch("SERPAPI_API_KEY"),
      persistent: false
    )
  end

  def self.organic_results(query:, location: nil)
    params = { q: query }
    params[:location] = location if location

    client.search(params).fetch(:organic_results, [])
  end
end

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

class TrackedKeywords < MCP::Resource
  uri "rank://tracked-keywords"
  resource_name "tracked-keywords"
  title "Tracked keywords"
  description "The keywords this project tracks, one per line"
  mime_type "text/plain"

  KEYWORDS = ["ruby mcp server", "rails mcp server", "ruby mcp client"].freeze

  class << self
    def contents
      [MCP::Resource::TextContents.new(uri: uri, mime_type: mime_type, text: KEYWORDS.join("\n"))]
    end
  end
end

class RankReportPrompt < MCP::Prompt
  prompt_name "rank_report"
  title "Rank report"
  description "Checks every tracked keyword for a domain and summarizes the results"
  arguments [
    MCP::Prompt::Argument.new(name: "domain", description: "Domain to report on", required: true),
  ]

  class << self
    def template(args, server_context:)
      MCP::Prompt::Result.new(
        description: "Rank report for #{args["domain"]}",
        messages: [
          MCP::Prompt::Message.new(
            role: "user",
            content: MCP::Content::Text.new(
              "Read rank://tracked-keywords, call google_rank for each keyword with the domain " \
              "#{args["domain"]}, then summarize the positions in a table and flag anything outside the top 10."
            )
          ),
        ]
      )
    end
  end
end

RANK_SERVER = MCP::Server.new(
  name: "rank_tracker",
  title: "Rank Tracker",
  version: "1.0.0",
  instructions: "Use google_rank to check where a domain ranks on Google for a query.",
  tools: [GoogleRankTool],
  resources: [TrackedKeywords],
  prompts: [RankReportPrompt],
  skills: MCP::Skill.from_directory(File.expand_path("skills", __dir__)),
  configuration: MCP::Configuration.new(validate_tool_call_results: true),
)
