defmodule RedditIdeas.Repo.Migrations.CreateOpportunities do
  use Ecto.Migration

  def change do
    create table(:opportunities, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :problem_description, :text, null: false
      add :solution_type, :string
      add :business_type, :string
      add :complexity, :string
      add :frequency_score, :integer
      add :analysis_text, :text
      add :scraping_run_id, references(:scraping_runs, type: :uuid, on_delete: :delete_all)

      timestamps()
    end

    create index(:opportunities, [:scraping_run_id])
    create index(:opportunities, [:frequency_score])
    create index(:opportunities, [:business_type])
  end
end
