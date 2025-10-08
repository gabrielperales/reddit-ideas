defmodule RedditIdeas.Workers.ScrapeSubredditWorker do
  use Oban.Worker, queue: :scraping, max_attempts: 3

  alias RedditIdeas.{Repo, Schemas}

  @impl Oban.Worker
  def perform(%Oban.Job{
        args: %{"run_id" => run_id, "subreddit" => subreddit, "config" => config}
      }) do
    IO.puts("🔄 Scraping r/#{subreddit}...")

    # Get valid token (refreshes automatically if expired)
    {:ok, token} =
      RedditClient.get_valid_token(
        config["reddit_client_id"],
        config["reddit_client_secret"]
      )

    # Get posts
    {:ok, posts} =
      RedditClient.get_subreddit_posts(token.access_token, subreddit, config["posts_limit"])

    IO.puts("🔄 Scraped #{length(posts)} posts")

    # Save posts and get comments
    Enum.each(posts, fn post_data ->
      data =
        post_data
        |> Map.put(:scraping_run_id, run_id)
        |> Map.put(:subreddit, subreddit)

      # Save post
      {:ok, post} =
        %Schemas.Post{}
        |> Schemas.Post.changeset(data)
        |> Repo.insert(on_conflict: :nothing, conflict_target: :reddit_id)

      IO.puts("🔄 Saved post #{post.id}")

      # Get and save comments
      {:ok, comments} =
        RedditClient.get_post_comments(
          token.access_token,
          subreddit,
          post.reddit_id,
          config["comments_limit"]
        )

      IO.puts("🔄 Scraped #{length(comments)} comments")

      Enum.each(comments, fn comment_data ->
        {:ok, comment} = %Schemas.Comment{}
        |> Schemas.Comment.changeset(Map.put(comment_data, :post_id, post.id))
        |> Repo.insert(on_conflict: :nothing, conflict_target: :reddit_id)

        IO.puts("🔄 Saved comment #{comment.id}")
      end)

      # Rate limiting
      Process.sleep(1000)
    end)

    # Update counter in scraping_run
    run = Repo.get!(Schemas.ScrapingRun, run_id)
    posts_count = length(posts)
    comments_count = Enum.reduce(posts, 0, fn p, acc -> acc + p.num_comments end)

    run
    |> Schemas.ScrapingRun.changeset(%{
      posts_scraped: run.posts_scraped + posts_count,
      comments_scraped: run.comments_scraped + comments_count
    })
    |> Repo.update!()

    {:ok, %{posts: posts_count, comments: comments_count}}
  end
end
