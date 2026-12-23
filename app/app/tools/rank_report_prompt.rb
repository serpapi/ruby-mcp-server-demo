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
