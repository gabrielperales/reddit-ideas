defmodule RedditIdeas.Repo.Migrations.CreatePosts do
  use Ecto.Migration

  def change do
    create table(:posts, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :reddit_id, :string, null: false
      add :subreddit, :string, null: false
      add :title, :text, null: false
      add :selftext, :text
      add :author, :string
      add :score, :integer
      add :num_comments, :integer
      add :url, :text
      add :created_utc, :bigint
      add :scraping_run_id, references(:scraping_runs, type: :uuid, on_delete: :delete_all)

      timestamps()
    end

    create unique_index(:posts, [:reddit_id])
    create index(:posts, [:subreddit])
    create index(:posts, [:scraping_run_id])
    create index(:posts, [:created_utc])
  end
end
