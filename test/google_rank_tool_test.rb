# Runs offline: the SerpApi call is replaced with canned results.
#
#   bundle exec ruby test/google_rank_tool_test.rb
require "minitest/autorun"
require "minitest/mock"
require_relative "../rank_server"

class GoogleRankToolTest < Minitest::Test
  FAKE_RESULTS = [
    { position: 1, link: "https://github.com/modelcontextprotocol/ruby-sdk", title: "Ruby SDK" },
    { position: 4, link: "https://serpapi.com/blog/ruby-mcp-server/", title: "Ruby MCP server" },
  ].freeze

  def test_finds_the_position_of_a_domain
    Serp.stub(:organic_results, FAKE_RESULTS) do
      response = GoogleRankTool.call(query: "ruby mcp server", domain: "serpapi.com", server_context: nil)

      refute response.error?
      assert_equal 4, response.structured_content[:position]
    end
  end

  def test_reports_api_failures_as_tool_errors
    Serp.stub(:organic_results, ->(**) { raise "Invalid API key" }) do
      response = GoogleRankTool.call(query: "ruby mcp server", domain: "serpapi.com", server_context: nil)

      assert response.error?
      assert_includes response.content.first[:text], "Invalid API key"
    end
  end

  def test_server_lists_the_tool
    response = RANK_SERVER.handle({ jsonrpc: "2.0", id: 1, method: "tools/list" })

    assert_equal ["google_rank"], response[:result][:tools].map { |tool| tool[:name] }
  end
end
