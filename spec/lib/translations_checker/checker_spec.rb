require "spec_helper"

RSpec.describe TranslationsChecker::Checker do
  let(:source) { "config/locales/en/en.yml" }
  let(:destination) { "config/locales/ja/ja.yml" }
  let(:checker) { described_class.new }
  let(:diffs) { { destination => [[3, 2, "-    submit: Send"]] } }
  let(:english) { "en:\n  form:\n    submit: Submit\n" }
  let(:japanese) { "ja:\n  form:\n    reset: Reset\n" }

  before do
    allow(checker).to receive(:translated_locales).and_return(["ja"])
    allow(TranslationsChecker::GitDiff).to receive(:call).and_return(diffs)
    allow(TranslationsChecker::GitShow).to receive(:call) do |path, ref: :current|
      if path.to_s == source
        english
      elsif ref == :original
        "ja:\n  form:\n    submit: Send\n    reset: Reset\n"
      else
        japanese
      end
    end
  end

  it "reports a deleted translation even when English has no diff" do
    expect { checker.call }.to raise_error(SystemExit) { |e| expect(e.status).to eq(1) }
      .and output(/form\.submit.*ja\/ja\.yml.*MISSING/m).to_stdout
  end

  context "when the source key no longer exists" do
    let(:english) { "en:\n  form:\n    reset: Reset\n" }

    it "allows removing an obsolete translation" do
      expect { checker.call }.to output(/No translations issues/).to_stdout
    end
  end

  context "when the destination key only moved" do
    let(:japanese) { "ja:\n  form:\n    reset: Reset\n    submit: Send\n" }

    it "does not report the removed line as a missing key" do
      expect { checker.call }.to output(/No translations issues/).to_stdout
    end
  end
end

RSpec.describe TranslationsChecker::Concerns::Service do
  it "forwards the ref keyword when reading the file before a deletion" do
    reader = Class.new(TranslationsChecker::GitShow) do
      def call
        ref
      end
    end
    expect(reader.call("ja.yml", ref: :original)).to eq(reader::REF_ALIASES[:original])
  end
end
