defmodule RedditIdeas.Schemas.ScrapingRun do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @fields ~w(subreddits status posts_scraped comments_scraped started_at completed_at error_message reddit_token_id)a
  @required_fields ~w(subreddits)a

  schema "scraping_runs" do
    field(:subreddits, {:array, :string})
    field(:status, :string, default: "pending")
    field(:posts_scraped, :integer, default: 0)
    field(:comments_scraped, :integer, default: 0)
    field(:started_at, :utc_datetime)
    field(:completed_at, :utc_datetime)
    field(:error_message, :string)

    belongs_to(:reddit_token, RedditIdeas.Schemas.RedditToken)
    has_many(:posts, RedditIdeas.Schemas.Post)
    has_many(:opportunities, RedditIdeas.Schemas.Opportunity)

    timestamps()
  end

  def changeset(run, attrs) do
    run
    |> cast(attrs, @fields)
    |> validate_required(@required_fields)
  end
end
