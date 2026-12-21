# frozen_string_literal: true

require "psych"

RSpec.describe "001/AC-7: CI runs every tool on every pull request and push to main" do
  subject(:workflow) { Psych.safe_load_file(File.join(repo_root, ".github/workflows/ci.yml")) }

  # Psych reads the bare `on:` key as the boolean true (YAML 1.1).
  let(:triggers) { workflow.fetch(true) }
  let(:jobs) { workflow.fetch("jobs") }

  def commands(job) = jobs.fetch(job).fetch("steps").filter_map { |step| step["run"] }

  it "triggers on pull_request" do
    expect(triggers).to have_key("pull_request")
  end

  it "triggers on push to main" do
    expect(triggers.dig("push", "branches")).to eq(["main"])
  end

  it "runs rspec and rubocop in the ruby job" do
    expect(commands("ruby")).to eq(["bundle exec rspec", "bundle exec rubocop"])
  end

  it "runs the four lab commands in lab/" do
    expect(commands("python")).to eq(["uv sync --locked", "uv run pytest", "uv run ruff check .",
                                      "uv run ruff format --check ."])
  end

  it "runs the python job's commands from lab/" do
    expect(jobs.dig("python", "defaults", "run", "working-directory")).to eq("lab")
  end

  it "has a Gemfile.lock that lists x86_64-linux, so CI's frozen install accepts it" do
    platforms = Bundler::LockfileParser.new(File.read(File.join(repo_root, "Gemfile.lock"))).platforms
    expect(platforms.map(&:to_s)).to include("x86_64-linux")
  end
end
