class Macpilot < Formula
  desc "Operate macOS apps through Accessibility from the command-line"
  homepage "https://github.com/akleizor/macpilot"
  url "https://github.com/akleizor/macpilot/archive/refs/tags/v0.8.0.tar.gz"
  sha256 "2e358d74b3d76559706fce7c0ca8fcc9db5b12add82835123c17f41eedc16d0d"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/macpilot-0.8.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "bd145dec6cfe36582de1a7be964b7d386fd1a987e03474896e403f9515e17504"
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
