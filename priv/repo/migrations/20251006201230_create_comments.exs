defmodule RedditIdeas.Repo.Migrations.CreateComments do
  use Ecto.Migration

  def change do
    create table(:comments, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :reddit_id, :string, null: false
      add :body, :text, null: false
      add :author, :string
      add :score, :integer
      add :created_utc, :bigint
      add :post_id, references(:posts, type: :uuid, on_delete: :delete_all)

      timestamps()
    end

    create unique_index(:comments, [:reddit_id])
    create index(:comments, [:post_id])
    create index(:comments, [:created_utc])
  end
end
