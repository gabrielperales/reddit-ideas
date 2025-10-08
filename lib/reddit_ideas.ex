defmodule RedditIdeas do
  @moduledoc """
  Documentation for `RedditIdeas`.
  """
  import Ecto.Query

  alias RedditIdeas.{Repo, Schemas}
  alias RedditIdeas.Workers.ScrapeSubredditWorker
  alias RedditIdeas.Workers.AnalyzeOpportunitiesWorker

  def authorize(config) do
    url =
      RedditClient.get_authorization_url(
        config.reddit_client_id,
        config.redirect_uri
      )

    IO.puts("\n🔐 AUTHORIZATION REQUIRED")
    IO.puts("Please visit this URL and authorize the application:\n")
    IO.puts(url)

    IO.puts(
      "\nAfter authorizing, you will be redirected to your redirect_uri with a 'code' in the URL."
    )

    IO.puts("Copy that code and call: RedditIdeas.complete_authorization(config, code)\n")

    {:ok, url}
  end

  def complete_authorization(config, code) do
    IO.puts("🔄 Exchanging code for access token...")

    case RedditClient.exchange_code_for_token(
           config.reddit_client_id,
           config.reddit_client_secret,
           code,
           config.redirect_uri
         ) do
      {:ok, token} ->
        IO.puts("✅ Token saved successfully!")
        IO.puts("Expires at: #{token.expires_at}")
        IO.puts("\nNow you can execute: RedditIdeas.start_scraping(config)")
        {:ok, token}

      {:error, reason} ->
        IO.puts("❌ Error getting token: #{inspect(reason)}")
        {:error, reason}
    end
  end

  def start_scraping(config) do
    case RedditClient.get_valid_token(config.reddit_client_id, config.reddit_client_secret) do
      {:ok, token} ->
        # Create registry of scraping run
        {:ok, run} =
          %Schemas.ScrapingRun{}
          |> Schemas.ScrapingRun.changeset(%{
            subreddits: config.subreddits,
            status: "running",
            started_at: DateTime.utc_now(),
            reddit_token_id: token.id
          })
          |> Repo.insert()

        IO.puts("🚀 Starting scraping run: #{run.id}")

        # Queue jobs of scraping for each subreddit
        # Queue job of analysis (will run after scraping)
        # %{
        #   run_id: run.id,
        #   claude_api_key: config.claude_api_key
        # }
        # |>
        # Wait 1 min
        Enum.each(config.subreddits, fn subreddit ->
          %{
            run_id: run.id,
            subreddit: subreddit,
            config: %{
              "reddit_client_id" => config.reddit_client_id,
              "reddit_client_secret" => config.reddit_client_secret,
              "reddit_token_id" => token.id,
              "posts_limit" => config.posts_limit,
              "comments_limit" => config.comments_limit,
              "reddit_redirect_uri" => config.redirect_uri
            }
          }
          |> ScrapeSubredditWorker.new()
          |> Oban.insert!()
        end)

        %{
          run_id: run.id,
          claude_api_key: config.claude_api_key
        }
        |> AnalyzeOpportunitiesWorker.new(schedule_in: 60)  # Wait 1 min
        |> Oban.insert!()

        {:ok, run}

      {:error, reason} ->
        IO.puts("❌ There is no valid token. Execute first: RedditIdeas.authorize(config)")
        {:error, reason}
    end
  end

  def get_run_status(run_id) do
    run = Repo.get!(Schemas.ScrapingRun, run_id)

    %{
      id: run.id,
      status: run.status,
      subreddits: run.subreddits,
      posts_scraped: run.posts_scraped,
      comments_scraped: run.comments_scraped,
      started_at: run.started_at,
      completed_at: run.completed_at
    }
  end

  def get_running_runs do
    Repo.all(
      from(r in Schemas.ScrapingRun, where: r.status == "running", preload: [:reddit_token])
    )
  end
end
