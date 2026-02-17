class GithubClient
  BASE_URL = "https://api.github.com"

  def fetch_repo(owner, repo)
    response = connection.get("/repos/#{owner}/#{repo}")

    case response.status
    when 200
      JSON.parse(response.body)
    when 404
      raise GithubErrors::NotFound, "Repository #{owner}/#{repo} not found"
    when 403, 429
      raise GithubErrors::ServiceUnavailable, "GitHub API rate limit exceeded"
    when 500..599
      raise GithubErrors::ServiceUnavailable, "GitHub API is unavailable (HTTP #{response.status})"
    else
      raise GithubErrors::ServiceUnavailable, "Unexpected GitHub API response (HTTP #{response.status})"
    end
  end

  private

  def connection
    @connection ||= Faraday.new(url: BASE_URL) do |f|
      f.response :follow_redirects
      f.headers["Accept"] = "application/vnd.github.v3+json"
      f.headers["User-Agent"] = "acclinate-assignment"
      f.headers["Authorization"] = "Bearer #{ENV['GITHUB_TOKEN']}" if ENV["GITHUB_TOKEN"].present?
    end
  end
end
