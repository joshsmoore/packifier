# frozen_string_literal: true

require "digest"
require "fileutils"
require "tmpdir"

RSpec.describe "exe/packifier" do
  it "001/AC-1: prints the version", :aggregate_failures do
    stdout, _stderr, status = run_cli("--version")
    expect(stdout).to eq("packifier 0.1.0\n")
    expect(status.exitstatus).to eq(0)
  end

  it "001/AC-2: prints analyze help", :aggregate_failures do
    stdout, _stderr, status = run_cli("analyze", "--help")
    expect(stdout).to start_with("Usage: packifier analyze [options] PATH")
    expect(stdout).to include("--only")
    expect(status.exitstatus).to eq(0)
  end

  it "001/AC-3: refuses an unknown command", :aggregate_failures do
    stdout, stderr, status = run_cli("frobnicate")
    expect(stderr).to include("packifier: unknown command 'frobnicate'", "Commands: analyze")
    expect(stdout).to be_empty
    expect(status.exitstatus).to eq(64)
  end

  describe "001/AC-4: analyze stub writes nothing" do
    def snapshot(dir)
      Dir.glob("**/*", File::FNM_DOTMATCH, base: dir).sort.to_h do |path|
        full = File.join(dir, path)
        [path, File.file?(full) ? Digest::SHA256.file(full).hexdigest : :dir]
      end
    end

    let(:dir) { Dir.mktmpdir }

    before { File.write(File.join(dir, "app.rb"), "class App; end\n") }
    after { FileUtils.remove_entry(dir) }

    it "says not implemented, exits 1 and leaves the directory unchanged", :aggregate_failures do
      before = snapshot(dir)
      _stdout, stderr, status = run_cli("analyze", dir)
      expect(stderr).to include("packifier analyze: not implemented yet")
      expect(status.exitstatus).to eq(1)
      expect(snapshot(dir)).to eq(before)
    end
  end

  it "001/AC-10: analyze without PATH is a usage error", :aggregate_failures do
    _stdout, stderr, status = run_cli("analyze")
    expect(stderr).to include("packifier analyze: missing PATH", "Usage: packifier analyze [options] PATH")
    expect(status.exitstatus).to eq(64)
  end
end
