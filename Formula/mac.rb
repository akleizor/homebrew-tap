class Mac < Formula
  desc "Operate macOS apps through Accessibility from the command-line"
  homepage "https://github.com/akleizor/mac-pilot"
  url "https://github.com/akleizor/mac-pilot/archive/refs/tags/v0.6.0.tar.gz"
  sha256 "80b94bd66e5638d836249d9a447701897a97161ec29687750653db89a07343b1"
  license "Apache-2.0"

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/mac-0.6.0"
    sha256 cellar: :any_skip_relocation, arm64_tahoe: "47015d7ed9856860dfd3ce5b014bb19e70b5cb9db2b5be3a7fd400c215dfe0bf"
  end

  depends_on :macos
  depends_on "node"

  def install
    # Built here, not on first use: endpoint security kills binaries compiled at runtime in ~/.cache.
    system "swiftc", "-O", "-module-cache-path", buildpath/"module-cache",
           "lib/ax.swift", "-o", "lib/mac-ax"
    libexec.install "bin", "lib"
    (bin/"mac").write_env_script libexec/"bin/mac", PATH: "#{formula_opt_bin("node")}:$PATH"
  end

  def caveats
    <<~EOS
      mac needs the Accessibility permission for the app you run it from. Grant it with:
        mac setup
    EOS
  end

  test do
    assert_match "usage: mac", shell_output("#{bin}/mac 2>&1", 2)
    # the prebuilt driver answers without any permission
    assert_match "granted", shell_output("#{libexec}/lib/mac-ax trusted")
  end
end
