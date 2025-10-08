defmodule RedditIdeas.Schemas.Comment do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @fields ~w(reddit_id body author score post_id)a
  @required_fields ~w(reddit_id body)a

  schema "comments" do
    field(:reddit_id, :string)
    field(:body, :string)
    field(:author, :string)
    field(:score, :integer)

    belongs_to(:post, RedditIdeas.Schemas.Post)

    timestamps()
  end

  def changeset(comment, attrs) do
    comment
    |> cast(attrs, @fields)
    |> validate_required(@required_fields)
    |> unique_constraint(:reddit_id)
    |> foreign_key_constraint(:post_id, name: :comments_post_id_fkey)
  end
end
