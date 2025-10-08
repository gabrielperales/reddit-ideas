defmodule RedditIdeas.Repo.Migrations.CreateScrapingRuns do
  use Ecto.Migration

  def change do
    create table(:scraping_runs, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :subreddits, {:array, :string}, null: false
      add :status, :string, null: false, default: "pending"
      add :posts_scraped, :integer, default: 0
      add :comments_scraped, :integer, default: 0
      add :started_at, :utc_datetime
      add :completed_at, :utc_datetime
      add :error_message, :text
      add :reddit_token_id, references(:reddit_tokens, type: :uuid, on_delete: :nilify_all)

      timestamps()
    end

    create index(:scraping_runs, [:status])
    create index(:scraping_runs, [:inserted_at])
    create index(:scraping_runs, [:reddit_token_id])
  end
end
