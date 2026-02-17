require "rails_helper"

RSpec.describe "GET /repo_summary", type: :request do
  let(:owner) { "ruby" }
  let(:repo) { "setup-ruby" }
  let(:api_url) { "https://api.github.com/repos/#{owner}/#{repo}" }

  let(:github_body) do
    {
      full_name: "ruby/setup-ruby",
      description: "An action to download a prebuilt Ruby",
      language: "Ruby",
      stargazers_count: 500,
      forks_count: 100,
      open_issues_count: 25,
      watchers_count: 500,
      created_at: "2019-10-01T00:00:00Z",
      updated_at: "2024-01-01T00:00:00Z",
      html_url: "https://github.com/ruby/setup-ruby"
    }.to_json
  end

  context "with valid params" do
    before do
      stub_request(:get, api_url)
        .to_return(status: 200, body: github_body, headers: { "Content-Type" => "application/json" })
    end

    it "returns 200 with the summary JSON" do
      get "/repo_summary", params: { owner: owner, repo: repo }

      expect(response).to have_http_status(:ok)

      json = JSON.parse(response.body)
      expect(json.keys).to contain_exactly("full_name", "description", "stargazers_count", "open_issues_count")
      expect(json["full_name"]).to eq("ruby/setup-ruby")
      expect(json["stargazers_count"]).to eq(500)
      expect(json["open_issues_count"]).to eq(25)
    end
  end

  context "when owner param is missing" do
    it "returns 400 with an error message" do
      get "/repo_summary", params: { repo: repo }

      expect(response).to have_http_status(:bad_request)

      json = JSON.parse(response.body)
      expect(json["error"]).to match(/owner/i)
    end
  end

  context "when repo param is missing" do
    it "returns 400 with an error message" do
      get "/repo_summary", params: { owner: owner }

      expect(response).to have_http_status(:bad_request)

      json = JSON.parse(response.body)
      expect(json["error"]).to match(/repo/i)
    end
  end

  context "when the repository is not found" do
    before do
      stub_request(:get, "https://api.github.com/repos/fake/nonexistent")
        .to_return(status: 404, body: { message: "Not Found" }.to_json)
    end

    it "returns 404 with an error message" do
      get "/repo_summary", params: { owner: "fake", repo: "nonexistent" }

      expect(response).to have_http_status(:not_found)

      json = JSON.parse(response.body)
      expect(json["error"]).to be_present
    end
  end

  context "when GitHub is unavailable or rate-limited" do
    before do
      stub_request(:get, api_url)
        .to_return(status: 503, body: "")
    end

    it "returns 503 with an error message" do
      get "/repo_summary", params: { owner: owner, repo: repo }

      expect(response).to have_http_status(:service_unavailable)

      json = JSON.parse(response.body)
      expect(json["error"]).to be_present
    end
  end
end
