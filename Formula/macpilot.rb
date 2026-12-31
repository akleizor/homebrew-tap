class Macpilot < Formula
  desc "Operate macOS apps through Accessibility from the command-line"
  homepage "https://github.com/akleizor/macpilot"
  url "https://github.com/akleizor/macpilot/archive/refs/tags/v0.8.2.tar.gz"
  sha256 "5deb1e960b7309e784dc6eb8349edefc018181433d5de07bf3b8ba8cd4f2e7e9"
  license "Apache-2.0"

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
