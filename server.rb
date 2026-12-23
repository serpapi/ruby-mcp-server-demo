# Runs the rank tracker over stdio, the transport desktop hosts use when they
# launch an MCP server as a subprocess.
#
#   SERPAPI_API_KEY=your_key bundle exec ruby server.rb
require_relative "rank_server"

MCP::Server::Transports::StdioTransport.new(RANK_SERVER).open
