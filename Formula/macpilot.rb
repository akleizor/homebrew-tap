class Macpilot < Formula
  desc "Operate macOS apps through Accessibility from the command-line"
  homepage "https://github.com/akleizor/macpilot"
  url "https://github.com/akleizor/macpilot/archive/refs/tags/v0.8.1.tar.gz"
  sha256 "5fceeadd6ffc60c12470efad665c0a10a8a8fd886516406baf78b36b3dd2b11b"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/macpilot-0.8.1"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "6e54643b4e95b139462b94cb3b7e4c403d65c3f3ba67223d46e6888d8d4fc13f"
  end

  depends_on :macos
  depends_on "node"

  def install
    # Built here, not on first use: endpoint security kills binaries compiled at runtime in ~/.cache.
    system "swiftc", "-O", "-module-cache-path", buildpath/"module-cache",
           "lib/ax.swift", "-o", "lib/macpilot-ax"
    libexec.install "bin", "lib"
    (bin/"macpilot").write_env_script libexec/"bin/macpilot", PATH: "#{formula_opt_bin("node")}:$PATH"
  end

  def caveats
    <<~EOS
      macpilot needs the Accessibility permission for the app you run it from. Grant it with:
        macpilot setup
    EOS
  end

  test do
    assert_match "usage: macpilot", shell_output("#{bin}/macpilot 2>&1", 2)
    assert_match "MACPILOT_FLOW_MODEL", shell_output("#{bin}/macpilot flow --help")
    # the prebuilt driver answers without any permission
    assert_match "granted", shell_output("#{libexec}/lib/macpilot-ax trusted")
  end
end
