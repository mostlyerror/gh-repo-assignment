# GitHub Repo Summary API

Rails API that fetches GitHub repository data and returns a trimmed down JSON summary. Built for the Acclinate take home assignment.

## Setup

```sh
bundle install
rails server
```

Optionally set a `GITHUB_TOKEN` env var to avoid rate limits. Works fine without one for light usage.

## Try it

```sh
curl "http://localhost:3000/repo_summary?owner=rails&repo=rails"
```

```json
{
  "full_name": "rails/rails",
  "description": "Ruby on Rails",
  "stargazers_count": 58200,
  "open_issues_count": 1472
}
```

Responses are cached for 10 minutes.

### Errors

| Scenario | Status |
|----------|--------|
| Missing `owner` or `repo` param | 400 |
| Repo doesn't exist | 404 |
| GitHub is down or rate limited | 503 |

## Tests

```
bundle exec rspec
```

18 specs covering the client, service, and endpoint. All written test first.

## Stack

Ruby 3.4.3, Rails 8.0.4 (API only), Faraday for HTTP, RSpec + WebMock for tests. No GitHub SDK gems, just raw API calls.
