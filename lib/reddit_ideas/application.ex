defmodule RedditIdeas.Application do
  use Application

  def start(_type, _args) do
    children = [
      RedditIdeas.Repo,
      {Oban, Application.fetch_env!(:reddit_ideas, Oban)}
    ]

    opts = [strategy: :one_for_one, name: RedditIdeas.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
