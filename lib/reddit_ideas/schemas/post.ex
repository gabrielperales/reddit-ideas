defmodule RedditIdeas.Schemas.Post do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @fields ~w(reddit_id subreddit title selftext author score num_comments url scraping_run_id)a
  @required_fields ~w(reddit_id subreddit title)a

  schema "posts" do
    field(:reddit_id, :string)
    field(:subreddit, :string)
    field(:title, :string)
    field(:selftext, :string)
    field(:author, :string)
    field(:score, :integer)
    field(:num_comments, :integer)
    field(:url, :string)

    belongs_to(:scraping_run, RedditIdeas.Schemas.ScrapingRun)
    has_many(:comments, RedditIdeas.Schemas.Comment)

    timestamps()
  end

  def changeset(post, attrs) do
    post
    |> cast(attrs, @fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:reddit_id)
  end
end
