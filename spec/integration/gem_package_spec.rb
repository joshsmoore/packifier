# frozen_string_literal: true

require "rubygems/package"
require "tmpdir"

RSpec.describe "001/AC-9: the gem package ships the CLI and leaves the lab out" do
  subject(:gem_spec) { self.class.built_gem_spec }

  # `gem build` is slow, so the group builds once. It runs in a subprocess from
  # the repo root and writes into a temp dir, never into the repo.
  def self.built_gem_spec
    @built_gem_spec ||= Dir.mktmpdir do |dir|
      gem_path = File.join(dir, "packifier.gem")
      _out, err, status = Open3.capture3(RbConfig.ruby, "-S", "gem", "build", "packifier.gemspec",
                                         "-o", gem_path, chdir: RepoHelpers::REPO_ROOT)
      raise "gem build failed: #{err}" unless status.success?

      Gem::Package.new(gem_path).spec
    end
  end

  it "builds packifier-0.1.0.gem" do
    expect(gem_spec.file_name).to eq("packifier-0.1.0.gem")
  end

  it "includes the executable and the CLI" do
    expect(gem_spec.files).to include("exe/packifier", "lib/packifier/cli.rb")
  end

  it "has no path under lab/, spec/, fixtures/, eval/, corpus/ or specs/" do
    excluded = %w[lab/ spec/ fixtures/ eval/ corpus/ specs/]
    expect(gem_spec.files.select { |path| path.start_with?(*excluded) }).to be_empty
  end

  it "requires Ruby >= 3.3" do
    expect(gem_spec.required_ruby_version).to eq(Gem::Requirement.new(">= 3.3"))
  end
end
