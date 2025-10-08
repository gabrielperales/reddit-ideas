defmodule RedditIdeas.Schemas.RedditToken do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "reddit_tokens" do
    field(:access_token, :string)
    field(:refresh_token, :string)
    field(:token_type, :string)
    field(:expires_at, :utc_datetime)
    field(:scope, :string)

    has_many(:scraping_runs, RedditIdeas.Schemas.ScrapingRun)

    timestamps()
  end

  def changeset(token, attrs) do
    token
    |> cast(attrs, [:access_token, :refresh_token, :token_type, :expires_at, :scope])
    |> validate_required([:access_token])
  end

  def is_expired?(%__MODULE__{expires_at: nil}), do: false

  def is_expired?(%__MODULE__{expires_at: expires_at}) do
    DateTime.compare(DateTime.utc_now(), expires_at) == :gt
  end
end
