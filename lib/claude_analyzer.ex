defmodule ClaudeAnalyzer do
  @moduledoc """
  Client to analyze content with Claude API
  """

  @api_url "https://api.anthropic.com/v1/messages"

  @haiku_model "claude-3-haiku-20240307"
  @sonnet_model "claude-sonnet-4-5-20250929"

  def analyze_opportunities(api_key, posts_and_comments) do
    prompt = build_analysis_prompt(posts_and_comments)

    headers = [
      {"x-api-key", api_key},
      {"anthropic-version", "2023-06-01"},
      {"content-type", "application/json"}
    ]

    body =
      Jason.encode!(%{
        "model" => @haiku_model,
        "max_tokens" => 4096,
        "messages" => [
          %{
            "role" => "user",
            "content" => prompt
          }
        ]
      })

    case HTTPoison.post(@api_url, body, headers, timeout: 60_000, recv_timeout: 60_000) do
      {:ok, %{status_code: 200, body: response_body}} ->
        {:ok, parsed} = Jason.decode(response_body)
        content = get_in(parsed, ["content", Access.at(0), "text"])
        {:ok, content}

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, "Claude API failed: #{status_code} - #{body}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp build_analysis_prompt(posts_and_comments) do
    content = format_content(posts_and_comments)

    """
    Analyze the following posts and comments from Reddit communities of entrepreneurs and startups.

    Your task is to identify:
    1. Specific problems mentioned by users
    2. Tools or solutions that users would like to exist
    3. Frustrations with current software or processes
    4. Business opportunities to create a SaaS B2B or B2C

    For each opportunity identified, provide:
    - Description of the problem (maximum 200 characters)
    - Frequency/relevance (based on how many times it is mentioned): 1-10
    - Potential solution type (B2B or B2C)
    - Estimated implementation complexity (Low/Medium/High)

    Content to analyze:

    #{content}

    Provide your analysis in structured format and prioritize the most promising opportunities.
    Focus on specific and actionable problems, not general complaints.
    """
  end

  defp format_content(posts_and_comments) do
    posts_and_comments
    # Limit to not exceed tokens
    |> Enum.take(100)
    |> Enum.map(fn item ->
      case item do
        %{title: title, selftext: text, score: score} ->
          "POST [Score: #{score}]: #{title}\n#{String.slice(text || "", 0..500)}\n---"

        %{body: body, score: score} ->
          "COMMENT [Score: #{score}]: #{String.slice(body, 0..500)}\n---"
      end
    end)
    |> Enum.join("\n\n")
  end
end
