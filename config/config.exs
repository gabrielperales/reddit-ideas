import Config

# Load environment variables from .env file in development
if Mix.env() in [:dev, :test] do
  if Code.ensure_loaded?(EnvLoader) do
    EnvLoader.load(".env")
  end
end

config :reddit_ideas, RedditIdeas.Repo,
  database: "reddit_ideas_dev",
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  port: 5432,
  pool_size: 10

config :reddit_ideas,
  ecto_repos: [RedditIdeas.Repo]

config :reddit_ideas, Oban,
  repo: RedditIdeas.Repo,
  plugins: [Oban.Plugins.Pruner],
  queues: [
    scraping: 3,
    analysis: 2
  ]

# Reddit API Configuration
config :reddit_ideas,
  reddit_client_id: System.get_env("REDDIT_CLIENT_ID"),
  reddit_client_secret: System.get_env("REDDIT_CLIENT_SECRET"),
  reddit_redirect_uri: System.get_env("REDDIT_REDIRECT_URI"),
  subreddits: String.split(System.get_env("SUBREDDITS", "SaaS,startups"), ","),
  posts_limit: String.to_integer(System.get_env("POSTS_LIMIT", "10")),
  comments_limit: String.to_integer(System.get_env("COMMENTS_LIMIT", "10")),
  claude_api_key: System.get_env("CLAUDE_API_KEY")

import_config "#{config_env()}.exs"
