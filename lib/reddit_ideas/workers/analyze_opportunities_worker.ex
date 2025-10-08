defmodule RedditIdeas.Workers.AnalyzeOpportunitiesWorker do
  use Oban.Worker, queue: :analysis, max_attempts: 2

  alias RedditIdeas.{Repo, Schemas}
  import Ecto.Query

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"run_id" => run_id, "claude_api_key" => api_key}}) do
    IO.puts("🤖 Analyzing opportunities with Claude...")

    # Get all posts and comments from the run
    posts =
      Repo.all(
        from(p in Schemas.Post,
          where: p.scraping_run_id == ^run_id,
          preload: [:comments]
        )
      )

    # Process in batches of 20 posts to not saturate Claude
    posts
    |> Enum.chunk_every(20)
    |> Enum.with_index()
    |> Enum.each(fn {batch, index} ->
      IO.puts("  📦 Processing batch #{index + 1}...")

      content = format_batch_for_analysis(batch)
      {:ok, analysis} = ClaudeAnalyzer.analyze_opportunities(api_key, content)

      # Parse and save opportunities
      parse_and_save_opportunities(analysis, run_id)

      # Wait between batches
      Process.sleep(2000)
    end)

    # Mark run as completed
    run = Repo.get!(Schemas.ScrapingRun, run_id)

    run
    |> Schemas.ScrapingRun.changeset(%{
      status: "completed",
      completed_at: DateTime.utc_now()
    })
    |> Repo.update!()

    IO.puts("✅ Analysis completed")
    {:ok, %{status: "completed"}}
  end

  defp format_batch_for_analysis(posts) do
    Enum.flat_map(posts, fn post ->
      post_item = %{
        title: post.title,
        selftext: post.selftext || "",
        score: post.score
      }

      comment_items =
        Enum.map(post.comments, fn comment ->
          %{body: comment.body, score: comment.score}
        end)

      [post_item | comment_items]
    end)
  end

  defp parse_and_save_opportunities(analysis_text, run_id) do
    # Here you can implement parsing of Claude's analysis
    # For simplicity, we save the complete analysis as an opportunity
    %Schemas.Opportunity{}
    |> Schemas.Opportunity.changeset(%{
      problem_description: "Complete analysis of the batch",
      analysis_text: analysis_text,
      scraping_run_id: run_id
    })
    |> Repo.insert()
  end
end
