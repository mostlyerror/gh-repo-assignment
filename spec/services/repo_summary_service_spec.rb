require "rails_helper"

RSpec.describe RepoSummaryService do
  let(:client) { instance_double(GithubClient) }
  let(:owner) { "ruby" }
  let(:repo) { "setup-ruby" }

  let(:github_response) do
    {
      "full_name" => "ruby/setup-ruby",
      "description" => "An action to download a prebuilt Ruby",
      "language" => "Ruby",
      "stargazers_count" => 500,
      "forks_count" => 100,
      "open_issues_count" => 25,
      "watchers_count" => 500,
      "created_at" => "2019-10-01T00:00:00Z",
      "updated_at" => "2024-01-01T00:00:00Z",
      "html_url" => "https://github.com/ruby/setup-ruby"
    }
  end

  subject(:service) { described_class.new(client: client) }

  describe "#call" do
    before do
      allow(client).to receive(:fetch_repo).with(owner, repo).and_return(github_response)
    end

    it "returns only the required summary fields" do
      result = service.call(owner, repo)

      expect(result).to eq(
        full_name: "ruby/setup-ruby",
        description: "An action to download a prebuilt Ruby",
        stargazers_count: 500,
        open_issues_count: 25
      )
    end

    it "caches the result so a second call does not hit the client again" do
      service.call(owner, repo)
      service.call(owner, repo)

      expect(client).to have_received(:fetch_repo).once
    end

    it "strips whitespace and downcases before calling the client" do
      service.call("  Ruby ", " Setup-Ruby  ")

      expect(client).to have_received(:fetch_repo).with("ruby", "setup-ruby")
    end

    it "treats owner/repo as case-insensitive for caching" do
      service.call("Ruby", "Setup-Ruby")
      service.call(owner, repo)

      expect(client).to have_received(:fetch_repo).once
    end

    it "uses separate cache entries for different repos" do
      other_response = github_response.merge("full_name" => "rails/rails", "stargazers_count" => 9999)
      allow(client).to receive(:fetch_repo).with("rails", "rails").and_return(other_response)

      result_a = service.call(owner, repo)
      result_b = service.call("rails", "rails")

      expect(result_a[:full_name]).to eq("ruby/setup-ruby")
      expect(result_b[:full_name]).to eq("rails/rails")
    end
  end

  describe "error propagation" do
    it "bubbles up GithubErrors::NotFound" do
      allow(client).to receive(:fetch_repo).and_raise(GithubErrors::NotFound, "not found")

      expect { service.call(owner, repo) }.to raise_error(GithubErrors::NotFound)
    end

    it "bubbles up GithubErrors::ServiceUnavailable" do
      allow(client).to receive(:fetch_repo).and_raise(GithubErrors::ServiceUnavailable, "unavailable")

      expect { service.call(owner, repo) }.to raise_error(GithubErrors::ServiceUnavailable)
    end
  end
end
