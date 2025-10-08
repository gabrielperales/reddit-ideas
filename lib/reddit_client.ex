defmodule RedditClient do
  @moduledoc """
  Client to interact with the Reddit API
  """
  alias RedditIdeas.{Repo, Schemas}

  @base_url "https://oauth.reddit.com"
  @auth_url "https://www.reddit.com/api/v1/access_token"
  @authorize_url "https://www.reddit.com/api/v1/authorize"

  @doc """
  Generates the authorization URL for the user to authorize the app
  """
  def get_authorization_url(client_id, redirect_uri, state \\ nil) do
    state = state || generate_state()

    params =
      URI.encode_query(%{
        "client_id" => client_id,
        "response_type" => "code",
        "state" => state,
        "redirect_uri" => redirect_uri,
        "duration" => "permanent",
        "scope" => "read submit identity"
      })

    "#{@authorize_url}?#{params}"
  end

  @doc """
  Exchanges the authorization code for an access token
  """
  def exchange_code_for_token(client_id, client_secret, code, redirect_uri) do
    auth = Base.encode64("#{client_id}:#{client_secret}")

    headers = [
      {"Authorization", "Basic #{auth}"},
      {"User-Agent", "ElixirRedditIdeas/1.0"},
      {"Content-Type", "application/x-www-form-urlencoded"}
    ]

    body =
      URI.encode_query(%{
        "grant_type" => "authorization_code",
        "code" => code,
        "redirect_uri" => redirect_uri
      })

    case HTTPoison.post(@auth_url, body, headers) do
      {:ok, %{status_code: 200, body: response_body}} ->
        {:ok, token_data} = Jason.decode(response_body)
        save_token(token_data)

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, "Reddit auth failed with status #{status_code}: #{body}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Refreshes an access token using the refresh token
  """
  def refresh_access_token(client_id, client_secret, refresh_token) do
    auth = Base.encode64("#{client_id}:#{client_secret}")

    headers = [
      {"Authorization", "Basic #{auth}"},
      {"User-Agent", "ElixirRedditIdeas/1.0"},
      {"Content-Type", "application/x-www-form-urlencoded"}
    ]

    body =
      URI.encode_query(%{
        "grant_type" => "refresh_token",
        "refresh_token" => refresh_token
      })

    case HTTPoison.post(@auth_url, body, headers) do
      {:ok, %{status_code: 200, body: response_body}} ->
        {:ok, token_data} = Jason.decode(response_body)
        # Keep the original refresh token if no new one is provided
        token_data = Map.put_new(token_data, "refresh_token", refresh_token)
        save_token(token_data)

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, "Token refresh failed with status #{status_code}: #{body}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Gets a valid token from the database, refreshing it if necessary
  """
  def get_valid_token(client_id, client_secret) do
    import Ecto.Query

    token =
      Repo.one(
        from(t in Schemas.RedditToken,
          order_by: [desc: t.inserted_at],
          limit: 1
        )
      )

    case token do
      nil ->
        {:error, "No token found. Please authorize first."}

      token ->
        if Schemas.RedditToken.is_expired?(token) do
          IO.puts("🔄 Token expired, refreshing...")
          refresh_access_token(client_id, client_secret, token.refresh_token)
        else
          {:ok, token}
        end
    end
  end

  @doc """
  Gets an access token using the authorization code
  """
  def get_access_token(client_id, client_secret, code, redirect_uri) do
    auth = Base.encode64("#{client_id}:#{client_secret}")

    headers = [
      {"Authorization", "Basic #{auth}"},
      {"User-Agent", "ElixirRedditIdeas/1.0"},
      {"Content-Type", "application/x-www-form-urlencoded"}
    ]

    body =
      URI.encode_query(%{
        "grant_type" => "authorization_code",
        "code" => code,
        "redirect_uri" => redirect_uri
      })

    case HTTPoison.post(@auth_url, body, headers) do
      {:ok, %{status_code: 200, body: response_body}} ->
        Jason.decode(response_body)

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, "Reddit auth failed with status #{status_code}: #{body}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Gets the posts for a subreddit
  """
  def get_subreddit_posts(access_token, subreddit, limit \\ 25) do
    url = "#{@base_url}/r/#{subreddit}/hot?limit=#{limit}"

    headers = [
      {"Authorization", "Bearer #{access_token}"},
      {"User-Agent", "ElixirRedditScraper/1.0"}
    ]

    case HTTPoison.get(url, headers) do
      {:ok, %{status_code: 200, body: body}} ->
        {:ok, parsed} = Jason.decode(body)
        posts = extract_posts(parsed)
        {:ok, posts}

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, "Failed to get posts: #{status_code} - #{body}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc """
  Gets the comments for a post
  """
  def get_post_comments(access_token, subreddit, post_id, limit \\ 50) do
    url = "#{@base_url}/r/#{subreddit}/comments/#{post_id}?limit=#{limit}&depth=1"

    headers = [
      {"Authorization", "Bearer #{access_token}"},
      {"User-Agent", "ElixirRedditScraper/1.0"}
    ]

    case HTTPoison.get(url, headers) do
      {:ok, %{status_code: 200, body: body}} ->
        {:ok, parsed} = Jason.decode(body)
        comments = extract_comments(parsed)
        {:ok, comments}

      {:ok, %{status_code: status_code, body: body}} ->
        {:error, "Failed to get comments: #{status_code} - #{body}"}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp extract_posts(response) do
    response
    |> get_in(["data", "children"])
    |> Enum.filter(fn child -> child["kind"] == "t3" end)
    |> Enum.map(fn post ->
      data = post["data"]

      %{
        id: data["id"],
        reddit_id: data["id"],
        title: data["title"],
        selftext: data["selftext"],
        author: data["author"],
        score: data["score"],
        num_comments: data["num_comments"],
        created_utc: data["created_utc"],
        url: data["url"]
      }
    end)
  end

  defp save_token(token_data) do
    expires_in = token_data["expires_in"]

    expires_at =
      if expires_in do
        DateTime.utc_now() |> DateTime.add(expires_in, :second)
      else
        nil
      end

    attrs = %{
      access_token: token_data["access_token"],
      refresh_token: token_data["refresh_token"],
      token_type: token_data["token_type"],
      expires_at: expires_at,
      scope: token_data["scope"]
    }

    token =
      %Schemas.RedditToken{}
      |> Schemas.RedditToken.changeset(attrs)
      |> Repo.insert!()

    {:ok, token}
  end

  defp generate_state do
    :crypto.strong_rand_bytes(32) |> Base.encode64()
  end

  defp extract_comments(response) do
    case response do
      [_post_data, comments_data] ->
        comments_data
        |> get_in(["data", "children"])
        |> Enum.filter(fn child -> child["kind"] == "t1" end)
        |> Enum.map(fn comment ->
          data = comment["data"]

          %{
            id: data["id"],
            reddit_id: data["id"],
            body: data["body"],
            author: data["author"],
            score: data["score"],
            created_utc: data["created_utc"]
          }
        end)

      _ ->
        []
    end
  end
end
