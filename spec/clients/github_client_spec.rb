require "rails_helper"

RSpec.describe GithubClient do
  subject(:client) { described_class.new }

  let(:owner) { "ruby" }
  let(:repo) { "setup-ruby" }
  let(:api_url) { "https://api.github.com/repos/#{owner}/#{repo}" }

  let(:success_body) do
    {
      full_name: "ruby/setup-ruby",
      description: "An action to download a prebuilt Ruby",
      language: "Ruby",
      stargazers_count: 500,
      forks_count: 100,
      open_issues_count: 25,
      watchers_count: 500,
      created_at: "2019-10-01T00:00:00Z",
      updated_at: "2024-01-01T00:00:00Z"
    }.to_json
  end

  describe "#fetch_repo" do
    context "when the repo exists" do
      before do
        stub_request(:get, api_url)
          .to_return(status: 200, body: success_body, headers: { "Content-Type" => "application/json" })
      end

      it "returns a parsed hash with repo data" do
        result = client.fetch_repo(owner, repo)

        expect(result).to be_a(Hash)
        expect(result["full_name"]).to eq("ruby/setup-ruby")
        expect(result["stargazers_count"]).to eq(500)
        expect(result["open_issues_count"]).to eq(25)
      end
    end

    context "when the repo is not found (404)" do
      before do
        stub_request(:get, api_url)
          .to_return(status: 404, body: { message: "Not Found" }.to_json)
      end

      it "raises GithubErrors::NotFound" do
        expect { client.fetch_repo(owner, repo) }.to raise_error(GithubErrors::NotFound)
      end
    end

    context "when rate-limited (403)" do
      before do
        stub_request(:get, api_url)
          .to_return(status: 403, body: { message: "API rate limit exceeded" }.to_json)
      end

      it "raises GithubErrors::ServiceUnavailable" do
        expect { client.fetch_repo(owner, repo) }.to raise_error(GithubErrors::ServiceUnavailable)
      end
    end

    context "when rate-limited (429)" do
      before do
        stub_request(:get, api_url)
          .to_return(status: 429, body: { message: "rate limit" }.to_json)
      end

      it "raises GithubErrors::ServiceUnavailable" do
        expect { client.fetch_repo(owner, repo) }.to raise_error(GithubErrors::ServiceUnavailable)
      end
    end

    %w[500 502 503].each do |status_code|
      context "when GitHub returns #{status_code}" do
        before do
          stub_request(:get, api_url)
            .to_return(status: status_code.to_i, body: "")
        end

        it "raises GithubErrors::ServiceUnavailable" do
          expect { client.fetch_repo(owner, repo) }.to raise_error(GithubErrors::ServiceUnavailable)
        end
      end
    end

    context "when the repo was renamed (302 redirect)" do
      let(:redirected_url) { "https://api.github.com/repos/ruby/setup-ruby-renamed" }

      before do
        stub_request(:get, api_url)
          .to_return(status: 302, headers: { "Location" => redirected_url })
        stub_request(:get, redirected_url)
          .to_return(status: 200, body: success_body, headers: { "Content-Type" => "application/json" })
      end

      it "follows the redirect and returns parsed data" do
        result = client.fetch_repo(owner, repo)

        expect(result).to be_a(Hash)
        expect(result["full_name"]).to eq("ruby/setup-ruby")
      end
    end

    it "sends Accept and User-Agent headers" do
      stub_request(:get, api_url)
        .with(headers: {
          "Accept" => "application/vnd.github.v3+json",
          "User-Agent" => "acclinate-assignment"
        })
        .to_return(status: 200, body: success_body, headers: { "Content-Type" => "application/json" })

      client.fetch_repo(owner, repo)
    end
  end
end
