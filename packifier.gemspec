# frozen_string_literal: true

require_relative "lib/packifier/version"

Gem::Specification.new do |spec|
  spec.name = "packifier"
  spec.version = Packifier::VERSION
  spec.authors = ["Josh Moore"]
  spec.summary = "Proposes Packwerk module boundaries for a Rails monolith."
  spec.description = "Analyzes a Rails monolith and proposes package boundaries, " \
                     "with evidence, as Packwerk-compatible package.yml files."
  spec.homepage = "https://github.com/joshsmoore/packifier"
  spec.required_ruby_version = ">= 3.3"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir.chdir(__dir__) do
    `git ls-files -z`.split("\x0").select do |path|
      path.start_with?("lib/", "exe/") || path == "README.md"
    end
  end
  spec.bindir = "exe"
  spec.executables = ["packifier"]
  spec.require_paths = ["lib"]
end
