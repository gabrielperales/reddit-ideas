defmodule RedditIdeas.Repo do
  use Ecto.Repo,
    otp_app: :reddit_ideas,
    adapter: Ecto.Adapters.Postgres
end
