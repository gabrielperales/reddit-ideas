defmodule RedditIdeas.Schemas.Opportunity do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @fields ~w(problem_description solution_type business_type complexity frequency_score analysis_text scraping_run_id)a
  @required_fields ~w(problem_description)a

  schema "opportunities" do
    field(:problem_description, :string)
    field(:solution_type, :string)
    field(:business_type, :string)
    field(:complexity, :string)
    field(:frequency_score, :integer)
    field(:analysis_text, :string)

    belongs_to(:scraping_run, RedditIdeas.Schemas.ScrapingRun)

    timestamps()
  end

  def changeset(opportunity, attrs) do
    opportunity
    |> cast(attrs, @fields)
    |> validate_required(@required_fields)
  end
end
