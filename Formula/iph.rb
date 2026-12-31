class Iph < Formula
  desc "Drive a real iPhone over Wi-Fi from the command-line"
  homepage "https://github.com/akleizor/iphone-pilot"
  url "https://github.com/akleizor/iphone-pilot/archive/refs/tags/v0.2.2.tar.gz"
  sha256 "1c3fcf60be46a111a41be20e373ece988f1eb4e4199d8c9a25e687528dc1bcd9"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/iph-0.2.2"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "37c180be44aae440dcc77cb367d17a8dcd5d0430370bb76f3bf3a08d7a60b823"
  end

  depends_on "go" => :build
  depends_on arch: :arm64
  depends_on :macos

  def install
    # iph reads scripts/ and runner/ beside its own bin/ and keeps its state in ~/.cache/iphone-ops.
    cd "iph" do
      system "go", "build", *std_go_args(ldflags: "-s -w", output: libexec/"bin/iph")
      # built after iph: iph rebuilds a helper older than itself (into its state dir)
      # the sandbox forbids swiftc's default module cache in the user's temp dir
      system "swiftc", "-O", "-module-cache-path", buildpath/"module-cache", "-o", libexec/"bin/iph-ocr", "ocr.swift"
    end
    libexec.install "scripts", "runner"
    bin.install_symlink libexec/"bin/iph"
  end

  def caveats
    <<~EOS
      Needs Xcode with an Apple ID (Settings > Accounts) and an iPhone in Developer Mode.
      Set up the phone and its on-device runner with:
        iph setup
    EOS
  end

  test do
    assert_match "iPhone over Wi-Fi", shell_output("#{bin}/iph --help")
    assert_match "IPH_FLOW_MODEL", shell_output("#{bin}/iph flow --help")
    # one unreadable frame in, an empty result out: the Vision helper runs
    assert_equal "[]", pipe_output(libexec/"bin/iph-ocr", "\x00\x00\x00\x03abc").strip
  end
end
