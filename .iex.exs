import Ecto.Query

alias RedditIdeas.{Repo, Schemas}
alias RedditIdeas.Schemas.RedditToken
alias RedditIdeas.Schemas.ScrapingRun
alias RedditIdeas.Schemas.Post
alias RedditIdeas.Schemas.Comment

# Load configuration from application config
config = %{
  subreddits: Application.get_env(:reddit_ideas, :subreddits),
  reddit_client_id: Application.get_env(:reddit_ideas, :reddit_client_id),
  reddit_client_secret: Application.get_env(:reddit_ideas, :reddit_client_secret),
  redirect_uri: Application.get_env(:reddit_ideas, :reddit_redirect_uri),
  posts_limit: Application.get_env(:reddit_ideas, :posts_limit),
  comments_limit: Application.get_env(:reddit_ideas, :comments_limit),
  claude_api_key: Application.get_env(:reddit_ideas, :claude_api_key)
}

last_token = Repo.one(from(t in RedditToken, order_by: [desc: t.inserted_at], limit: 1))

config = case last_token do
  nil ->
    RedditIdeas.authorize(config)

    IO.puts("1. Copy the code from the URL and execute token = RedditIdeas.complete_authorization(config, code)")
    IO.puts("2. Update the new config with the new token, config = Map.put(config, :reddit_token, token)")
    IO.puts("3. Execute RedditIdeas.start_scraping(config)")
    IO.puts("4. Wait for the scraping to complete")
    IO.puts("5. Execute RedditIdeas.get_running_runs()")

    config
  _ ->
    IO.puts("run RedditIdeas.start_scraping(config) to start scraping")
    Map.put(config, :reddit_token, last_token)
end

RedditIdeas.get_running_runs()
