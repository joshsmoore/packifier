# frozen_string_literal: true

require "stringio"

RSpec.describe Packifier::CLI do
  let(:out) { StringIO.new }
  let(:err) { StringIO.new }

  def run(*argv) = described_class.start(argv, out: out, err: err)

  describe "--version" do
    it "prints the version and returns 0", :aggregate_failures do
      expect(run("--version")).to eq(0)
      expect(out.string).to eq("packifier 0.1.0\n")
    end

    it "accepts -v" do
      run("-v")
      expect(out.string).to eq("packifier #{Packifier::VERSION}\n")
    end
  end

  describe "help" do
    it "prints usage with no arguments and returns 0", :aggregate_failures do
      expect(run).to eq(0)
      expect(out.string).to include("Usage: packifier COMMAND", "Commands: analyze")
    end

    %w[-h --help].each do |flag|
      it "prints usage for #{flag}", :aggregate_failures do
        expect(run(flag)).to eq(0)
        expect(out.string).to eq(described_class::USAGE)
      end
    end
  end

  describe "an unknown command" do
    it "returns 64 and writes the error and usage to stderr only", :aggregate_failures do
      expect(run("frobnicate")).to eq(64)
      expect(err.string).to start_with("packifier: unknown command 'frobnicate'\n")
      expect(err.string).to include("Commands: analyze")
      expect(out.string).to be_empty
    end
  end

  describe "dispatch" do
    it "passes the remaining arguments to the command and returns its status" do
      analyze = instance_double(Packifier::CLI::Analyze, run: 7)
      allow(Packifier::CLI::Analyze).to receive(:new).with(out: out, err: err).and_return(analyze)
      run("analyze", "--only", "static", "app")
      expect(analyze).to have_received(:run).with(%w[--only static app])
    end

    it "returns the command's exit status" do
      allow(Packifier::CLI::Analyze).to receive(:new)
        .and_return(instance_double(Packifier::CLI::Analyze, run: 7))
      expect(run("analyze", "x")).to eq(7)
    end
  end
end
