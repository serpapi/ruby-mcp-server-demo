# The MCP server and its Streamable HTTP transport are built once, at boot.
# Routes load after the application initializes, so the autoloaded classes in
# app/tools and app/models are available here.
server = MCP::Server.new(
  name: "rank_tracker",
  title: "Rank Tracker",
  version: "1.0.0",
  instructions: "Use google_rank to check where a domain ranks on Google for a query.",
  tools: [GoogleRankTool],
  resources: [TrackedKeywords],
  prompts: [RankReportPrompt],
  skills: MCP::Skill.from_directory(Rails.root.join("skills").to_s),
  configuration: MCP::Configuration.new(validate_tool_call_results: true),
)

# `stateless: true` keeps no session between requests, so any Puma worker can
# answer any request. In production, also pass `allowed_hosts: ["your.domain"]`.
transport = MCP::Server::Transports::StreamableHTTPTransport.new(server, stateless: true)

Rails.application.routes.draw do
  # The transport is a Rack app: it handles POST, GET, and DELETE on /mcp itself.
  mount transport => "/mcp"

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check
end
