# frozen_string_literal: true

require "stringio"

RSpec.describe Packifier::CLI::Analyze do
  let(:out) { StringIO.new }
  let(:err) { StringIO.new }

  def run(*argv) = described_class.new(out: out, err: err).run(argv)

  describe "--help" do
    %w[-h --help].each do |flag|
      it "prints the analyze usage for #{flag} and returns 0", :aggregate_failures do
        expect(run(flag)).to eq(0)
        expect(out.string).to start_with("Usage: packifier analyze [options] PATH\n")
        expect(out.string).to include("--only COLLECTORS", "-o, --output FILE", "-h, --help")
        expect(err.string).to be_empty
      end
    end

    it "wins over a PATH" do
      expect(run("app", "--help")).to eq(0)
    end
  end

  describe "a PATH" do
    it "reports not implemented and returns 1", :aggregate_failures do
      expect(run("some/app")).to eq(1)
      expect(err.string).to eq("packifier analyze: not implemented yet\n")
      expect(out.string).to be_empty
    end

    it "accepts --only and --output before the PATH" do
      expect(run("--only", "static,data", "-o", "graph.json", "app")).to eq(1)
    end
  end

  describe "usage errors" do
    it "rejects a missing PATH with 64 and the usage", :aggregate_failures do
      expect(run).to eq(64)
      expect(err.string).to start_with("packifier analyze: missing PATH\n")
      expect(err.string).to include("Usage: packifier analyze [options] PATH")
      expect(out.string).to be_empty
    end

    it "rejects more than one PATH" do
      run("a", "b")
      expect(err.string).to start_with("packifier analyze: expected one PATH, got 2\n")
    end

    it "rejects an unknown option with 64", :aggregate_failures do
      expect(run("--bogus", "app")).to eq(64)
      expect(err.string).to start_with("packifier analyze: invalid option: --bogus\n")
    end

    ["--version", "-v", "--ver", "--*-completion-bash=x"].each do |flag|
      it "rejects OptionParser's built-in #{flag} as an invalid option, without exiting", :aggregate_failures do
        expect(run(flag, "app")).to eq(64)
        expect(err.string).to start_with("packifier analyze: invalid option: #{flag.split('=').first}")
      end
    end

    it "rejects an option missing its value" do
      run("app", "--only")
      expect(err.string).to start_with("packifier analyze: missing argument: --only\n")
    end

    it "returns 64 for more than one PATH" do
      expect(run("a", "b")).to eq(64)
    end
  end
end
