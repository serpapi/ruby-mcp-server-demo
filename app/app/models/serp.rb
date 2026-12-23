# Thin wrapper around the official SerpApi client.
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
