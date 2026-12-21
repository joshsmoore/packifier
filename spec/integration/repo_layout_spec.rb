# frozen_string_literal: true

RSpec.describe "001/AC-8: the project layout exists and corpus clones are ignored" do
  def git(*args) = Open3.capture2e("git", *args, chdir: repo_root)

  %w[lib/packifier exe spec lab eval schema fixtures docs].each do |dir|
    it "tracks #{dir}/ in git" do
      files, = git("ls-files", "--", dir)
      expect(files).not_to be_empty
    end
  end

  %w[
    corpus/mastodon/app/models/account.rb
    specs/001-repo-skeleton/status/state/plan.json
    .claude/worktrees/x/file
    .claude/logs/activity.jsonl
    .claude/settings.local.json
  ].each do |path|
    it "ignores #{path}" do
      _output, status = git("check-ignore", "-q", path)
      expect(status.exitstatus).to eq(0)
    end
  end

  it "tracks exe/packifier with mode 100755" do
    entry, = git("ls-files", "-s", "exe/packifier")
    expect(entry).to start_with("100755 ")
  end
end
