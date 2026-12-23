# Ruby MCP server demo

A small rank tracker built with the official [MCP Ruby SDK](https://github.com/modelcontextprotocol/ruby-sdk) (`mcp` gem) and the official [SerpApi Ruby client](https://github.com/serpapi/serpapi-ruby) (`serpapi` gem). It is the companion code for the article [How to Build a Ruby MCP Server](https://serpapi.com/blog/how-to-build-ruby-mcp-server/).

The server exposes:

- a **tool**, `google_rank`, that finds where a domain ranks on Google for a query
- a **resource**, `rank://tracked-keywords`
- a **prompt**, `rank_report`
- a **skill**, `skill://rank-reporting/SKILL.md`

## What is in the repository

| Path | What it is |
| --- | --- |
| `rank_server.rb` | The server definition: tool, resource, prompt, skill |
| `server.rb` | Runs the server over STDIO |
| `config.ru` | Runs the server over Streamable HTTP with Rack |
| `client.rb` | A Ruby MCP client that works against all of the above |
| `skills/` | The skill the server publishes |
| `test/` | Offline tests for the tool and the server |
| `app/` | A Rails app (`rails new app --api --minimal`) with the same server mounted at `/mcp` |

## Setup

You need Ruby 3.2 or newer (the Rails app uses Rails 8.1) and a SerpApi API key. [Sign up for free](https://serpapi.com/users/sign_up) to get one.

```bash
bundle install
export SERPAPI_API_KEY=your_key
```

## 1. The server (`server.rb`)

`server.rb` speaks MCP over STDIO, which is how desktop hosts launch local servers.

```bash
bundle exec ruby server.rb
```

The server now waits for JSON-RPC on standard input. Paste a request to try it:

```json
{"jsonrpc":"2.0","id":"1","method":"tools/list"}
```

To use it from Claude Desktop or another host that launches local servers, register the command in the host's MCP configuration:

```json
{
  "mcpServers": {
    "rank-tracker": {
      "command": "bundle",
      "args": ["exec", "ruby", "/absolute/path/to/ruby-mcp-server-demo/server.rb"],
      "env": {
        "BUNDLE_GEMFILE": "/absolute/path/to/ruby-mcp-server-demo/Gemfile",
        "SERPAPI_API_KEY": "your_key"
      }
    }
  }
}
```

To serve the same server over Streamable HTTP instead:

```bash
bundle exec rackup -p 9292
```

```bash
curl -s http://localhost:9292 \
  -H "Content-Type: application/json" \
  -H "Accept: application/json, text/event-stream" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"google_rank","arguments":{"query":"ruby mcp server","domain":"serpapi.com"}}}'
```

## 2. The client (`client.rb`)

With no arguments, the client launches `server.rb` itself and talks to it over STDIO:

```bash
bundle exec ruby client.rb
```

Pass a URL to connect over HTTP instead:

```bash
bundle exec ruby client.rb http://localhost:9292       # config.ru, started with rackup
bundle exec ruby client.rb http://localhost:3000/mcp   # the Rails app
```

Either way it lists the tools, resources, and skills, then calls `google_rank`. Choose what to look up with `QUERY` and `DOMAIN`:

```bash
QUERY="web scraping api" DOMAIN=serpapi.com bundle exec ruby client.rb
```

## 3. The Rails app (`app/`)

The Rails app mounts the server's Streamable HTTP transport in `config/routes.rb`. The tool, resource, and prompt live in `app/app/tools`, the SerpApi wrapper in `app/app/models/serp.rb`, and the skill in `app/skills`.

```bash
cd app
bundle install
bin/rails server
```

The MCP endpoint is `http://localhost:3000/mcp`. From the repository root, in another terminal:

```bash
bundle exec ruby client.rb http://localhost:3000/mcp
```

The app has no database, credentials file, or `.ruby-version`. Before deploying it, pass `allowed_hosts: ["your.domain"]` to the transport in `config/routes.rb`, or every request from outside localhost is rejected with a 403.

## Tests

The tests replace the SerpApi call with canned results, so they run offline and use no searches:

```bash
bundle exec ruby test/google_rank_tool_test.rb
```

## Inspecting the server

The [MCP Inspector](https://github.com/modelcontextprotocol/inspector) gives you a browser UI for the server. Use Inspector 2 (`@latest`); the 1.x line is deprecated. It needs Node.js 22.23.4, 24.22.1, or 26.12.1 and newer.

For the STDIO server:

```bash
npx @modelcontextprotocol/inspector@latest -e SERPAPI_API_KEY=$SERPAPI_API_KEY -e BUNDLE_GEMFILE=$PWD/Gemfile -- bundle exec ruby server.rb
```

For the HTTP server started with `rackup`:

```bash
npx @modelcontextprotocol/inspector@latest --server-url http://localhost:9292 --transport http
```

For the Rails app:

```bash
npx @modelcontextprotocol/inspector@latest --server-url http://localhost:3000/mcp
```

Open the full link the Inspector prints, including its access token.
