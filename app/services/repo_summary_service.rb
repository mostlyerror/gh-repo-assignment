class RepoSummaryService
  CACHE_TTL = 10.minutes

  SUMMARY_FIELDS = %w[
    full_name
    description
    stargazers_count
    open_issues_count
  ].freeze

  def initialize(client: GithubClient.new)
    @client = client
  end

  def call(owner, repo)
    owner = owner.strip.downcase
    repo = repo.strip.downcase
    cache_key = "repo_summary:#{owner}/#{repo}"

    Rails.cache.fetch(cache_key, expires_in: CACHE_TTL) do
      data = @client.fetch_repo(owner, repo)
      transform(data)
    end
  end

  private

  def transform(data)
    SUMMARY_FIELDS.each_with_object({}) do |field, hash|
      hash[field.to_sym] = data[field]
    end
  end
end
