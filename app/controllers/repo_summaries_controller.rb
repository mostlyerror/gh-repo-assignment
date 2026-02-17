class RepoSummariesController < ApplicationController
  rescue_from GithubErrors::NotFound do |e|
    render json: { error: e.message }, status: :not_found
  end

  rescue_from GithubErrors::ServiceUnavailable do |e|
    render json: { error: e.message }, status: :service_unavailable
  end

  def show
    owner = params[:owner]
    repo = params[:repo]

    if owner.blank? || repo.blank?
      missing = []
      missing << "owner" if owner.blank?
      missing << "repo" if repo.blank?
      return render json: { error: "Missing required parameter(s): #{missing.join(', ')}" }, status: :bad_request
    end

    summary = RepoSummaryService.new.call(owner, repo)
    render json: summary
  end
end
