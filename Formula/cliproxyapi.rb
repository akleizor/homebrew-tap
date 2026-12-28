class Cliproxyapi < Formula
  desc "Proxy API with Gemini reasoning_details and parallel tool call fixes"
  homepage "https://github.com/akleizor/CLIProxyAPI"
  # Prebuilt: Homebrew's sandboxed Go build hangs on this machine (akleizor/ccmorph#646).
  url "https://github.com/akleizor/CLIProxyAPI/releases/download/v8.0.76-akleizor.8/cliproxyapi-8.0.76-akleizor.8-darwin-arm64.tar.gz"
  version "8.0.76-akleizor.8"
  sha256 "8a5c591b8910460a85add4cb1ce5171713b01c4d751f68e89bcb1594f0ed7dce"
  license "MIT"

  livecheck do
    skip "Prebuilt release; bumped manually"
  end

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/cliproxyapi-8.0.76-akleizor.8"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "43b6297c0b884b0fe3cfb2efa82156dfca1afeb7d219a46c189648680a4092e9"
  end

  depends_on arch: :arm64
  depends_on :macos

  def install
    bin.install "cliproxyapi"
    etc.install "config.example.yaml" => "cliproxyapi.conf"
  end

  service do
    run [opt_bin/"cliproxyapi"]
    keep_alive true
  end

  test do
    assert_path_exists bin/"cliproxyapi"
  end
end
