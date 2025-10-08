# Reddit Ideas

A powerful Elixir application that scrapes Reddit communities to identify business opportunities using AI analysis. The system automatically collects posts and comments from entrepreneur and startup subreddits, then uses Claude AI to analyze the content and extract actionable business opportunities.

## 🚀 Features

- **Reddit API Integration**: OAuth2 authentication with automatic token refresh
- **Intelligent Scraping**: Collects posts and comments from multiple subreddits
- **AI-Powered Analysis**: Uses Claude AI to identify business opportunities
- **Background Job Processing**: Built with Oban for reliable job queuing
- **PostgreSQL Storage**: Persistent storage for all scraped data and analysis results
- **Rate Limiting**: Respects Reddit API limits with built-in delays
- **Comprehensive Tracking**: Monitors scraping runs and progress

## 🏗️ Architecture

### Core Components

#### **Workers**
- **`ScrapeSubredditWorker`**: Scrapes posts and comments from individual subreddits
- **`AnalyzeOpportunitiesWorker`**: Processes scraped content with Claude AI to identify opportunities

#### **Data Models**
- **`ScrapingRun`**: Tracks the overall scraping session and progress
- **`Post`**: Stores Reddit post data (title, content, score, etc.)
- **`Comment`**: Stores Reddit comment data with post associations
- **`Opportunity`**: Stores AI-identified business opportunities
- **`RedditToken`**: Manages OAuth2 tokens with automatic refresh

#### **External Integrations**
- **`RedditClient`**: Handles Reddit API authentication and data fetching
- **`ClaudeAnalyzer`**: Interfaces with Claude AI for content analysis

## 📋 Prerequisites

- Elixir 1.18+
- PostgreSQL 12+
- Reddit API credentials (client ID and secret)
- Claude API key

## 🛠️ Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd reddit_ideas
   ```

2. **Install dependencies**
   ```bash
   mix deps.get
   ```

3. **Setup the database**
   ```bash
   mix ecto.setup
   ```

4. **Install Oban migrations**
   ```bash
   mix oban.install
   ```

## ⚙️ Configuration

### Environment Variables

The application automatically loads environment variables from a `.env` file in development and test environments using the `EnvLoader` package. Create a `.env` file in the project root:

```bash
# Reddit API
REDDIT_CLIENT_ID=your_reddit_client_id
REDDIT_CLIENT_SECRET=your_reddit_client_secret
REDDIT_REDIRECT_URI=http://localhost:4000/auth/reddit/callback

# Claude AI
CLAUDE_API_KEY=your_claude_api_key

# Optional: Customize scraping behavior
SUBREDDITS=SaaS,startups,entrepreneur
POSTS_LIMIT=10
COMMENTS_LIMIT=10
```

**Note**: The database configuration is handled automatically in development. For production, set the `DATABASE_URL` environment variable.

### Reddit API Setup

1. Go to [Reddit App Preferences](https://www.reddit.com/prefs/apps)
2. Create a new "script" application
3. Note your client ID and secret
4. Set redirect URI to `http://localhost:4000/auth/reddit/callback`

## 🚀 Usage

### 1. Start the Application

```bash
mix phx.server
# or for development
iex -S mix
```

### 2. Start the Interactive Shell

The application includes a pre-configured IEx session that automatically loads your configuration and handles Reddit authorization:

```bash
iex -S mix
```

The IEx session will:
- Automatically load configuration from environment variables
- Check for existing Reddit tokens
- Guide you through the authorization process if needed
- Display helpful instructions for next steps

### 3. Authorization Flow

If this is your first time running the application, the IEx session will:

1. **Generate authorization URL**: Automatically call `RedditIdeas.authorize(config)`
2. **Display instructions**: Show you the next steps to complete authorization
3. **Complete authorization**: After visiting the URL and getting the code:
   ```elixir
   token = RedditIdeas.complete_authorization(config, "authorization_code")
   config = Map.put(config, :reddit_token, token)
   ```
4. **Start scraping**: Execute the scraping process:
   ```elixir
   RedditIdeas.start_scraping(config)
   ```

### 4. For Subsequent Runs

If you already have a valid Reddit token, the IEx session will automatically load it and you can immediately start scraping:

```elixir
RedditIdeas.start_scraping(config)
```

### 5. Monitor Progress

The IEx session automatically displays running scrapes on startup. You can also check progress manually:

```elixir
# Check run status
RedditIdeas.get_run_status(run.id)

# View all running scrapes
RedditIdeas.get_running_runs()
```

## 📊 Data Flow

1. **Authorization**: User authorizes the app with Reddit OAuth2
2. **Token Management**: System stores and automatically refreshes access tokens
3. **Scraping**: Background workers scrape posts and comments from specified subreddits
4. **Data Storage**: All content is stored in PostgreSQL with proper relationships
5. **AI Analysis**: Claude AI analyzes the content to identify business opportunities
6. **Results**: Opportunities are stored with metadata (complexity, frequency, etc.)

## 🗄️ Database Schema

### Key Tables

- **`scraping_runs`**: Tracks scraping sessions
- **`posts`**: Reddit posts with metadata
- **`comments`**: Reddit comments linked to posts
- **`opportunities`**: AI-identified business opportunities
- **`reddit_tokens`**: OAuth2 token management
- **`oban_jobs`**: Background job queue

### Relationships

```
ScrapingRun
├── has_many :posts
├── has_many :opportunities
└── belongs_to :reddit_token

Post
├── belongs_to :scraping_run
└── has_many :comments

Comment
└── belongs_to :post

Opportunity
└── belongs_to :scraping_run
```

## 🔧 Development

### Enhanced IEx Experience

The application includes a pre-configured `.iex.exs` file that provides:

- **Automatic Configuration Loading**: All environment variables are loaded into a `config` map
- **Database Aliases**: Common schemas are aliased for easy access
- **Token Management**: Automatically checks for existing Reddit tokens
- **Guided Workflow**: Provides step-by-step instructions for first-time setup
- **Progress Monitoring**: Shows running scrapes on startup

When you start `iex -S mix`, you'll see helpful output guiding you through the process.

### Running Tests

```bash
mix test
```

### Database Operations

```bash
# Reset database
mix ecto.reset

# Run migrations
mix ecto.migrate

# Create database
mix ecto.create
```

### Background Jobs

The application uses Oban for background job processing:

- **Scraping Queue**: Processes subreddit scraping jobs
- **Analysis Queue**: Handles AI analysis jobs

Monitor jobs with:

```elixir
# In IEx
Oban.check_queue(:scraping)
Oban.check_queue(:analysis)
```

## 📈 Monitoring

### Job Status

```elixir
# Check specific run
RedditIdeas.get_run_status("run_id")

# View all running scrapes
RedditIdeas.get_running_runs()
```

### Database Queries

```elixir
# Get all opportunities from latest run
import Ecto.Query
alias RedditIdeas.{Repo, Schemas}

latest_run = Repo.one(from(r in Schemas.ScrapingRun, order_by: [desc: r.inserted_at], limit: 1))
opportunities = Repo.all(from(o in Schemas.Opportunity, where: o.scraping_run_id == ^latest_run.id))
```

## 🚨 Rate Limiting

The application implements rate limiting to respect Reddit API limits:

- 1-second delay between post processing
- Automatic token refresh when expired
- Configurable limits for posts and comments per request

## 🔒 Security

- OAuth2 tokens are securely stored in the database
- Automatic token refresh prevents unauthorized access
- API keys are managed through environment variables
- Database connections use proper authentication

## 📝 API Reference

### Main Functions

- `RedditIdeas.authorize(config)` - Get Reddit authorization URL
- `RedditIdeas.complete_authorization(config, code)` - Complete OAuth2 flow
- `RedditIdeas.start_scraping(config)` - Begin scraping and analysis
- `RedditIdeas.get_run_status(run_id)` - Check scraping progress
- `RedditIdeas.get_running_runs()` - List active scraping sessions

### Configuration Options

All configuration is automatically loaded from environment variables:

- `REDDIT_CLIENT_ID`: Reddit API client ID (required)
- `REDDIT_CLIENT_SECRET`: Reddit API client secret (required)
- `REDDIT_REDIRECT_URI`: OAuth2 redirect URI (required)
- `CLAUDE_API_KEY`: Claude AI API key (required)
- `SUBREDDITS`: Comma-separated list of subreddits (default: "SaaS,startups")
- `POSTS_LIMIT`: Maximum posts per subreddit (default: 10)
- `COMMENTS_LIMIT`: Maximum comments per post (default: 10)

**Note**: The application uses `EnvLoader` to automatically load these variables from a `.env` file in development and test environments.

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests
5. Submit a pull request

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🆘 Troubleshooting

### Common Issues

1. **Token Expired**: The IEx session will automatically handle token refresh, or restart `iex -S mix`
2. **Database Connection**: Ensure PostgreSQL is running and configured
3. **API Limits**: Reduce `POSTS_LIMIT` and `COMMENTS_LIMIT` environment variables if hitting rate limits
4. **Claude API Errors**: Verify your `CLAUDE_API_KEY` environment variable and check usage limits
5. **Environment Variables Not Loading**: Ensure your `.env` file is in the project root and contains all required variables

### Debug Mode

Enable debug logging:

```elixir
# In config/dev.exs
config :logger, level: :debug
```

## 🔮 Future Enhancements

- Web dashboard for monitoring and results
- Advanced filtering and search capabilities
- Integration with additional AI models
- Export functionality for opportunities
- Real-time notifications for new opportunities
- Machine learning for opportunity scoring
