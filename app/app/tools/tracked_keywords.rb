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
