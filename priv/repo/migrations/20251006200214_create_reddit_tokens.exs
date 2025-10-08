defmodule RedditIdeas.Repo.Migrations.CreateRedditTokens do
  use Ecto.Migration

  def change do
    create table(:reddit_tokens, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :access_token, :text, null: false
      add :refresh_token, :text
      add :token_type, :string
      add :expires_at, :utc_datetime
      add :scope, :string

      timestamps()
    end

    create index(:reddit_tokens, [:expires_at])
  end
end
