# Runs the rank tracker over Streamable HTTP.
#
#   SERPAPI_API_KEY=your_key bundle exec rackup -p 9292
require_relative "rank_server"

transport = MCP::Server::Transports::StreamableHTTPTransport.new(RANK_SERVER, stateless: true)

run transport
