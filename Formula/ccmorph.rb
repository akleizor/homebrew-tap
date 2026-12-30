class Ccmorph < Formula
  desc "Every Claude Code account, API key and gateway behind one command"
  homepage "https://github.com/akleizor/ccmorph"
  url "https://github.com/akleizor/ccmorph/releases/download/v0.6.79/ccmorph-v0.6.79.tar.gz"
  sha256 "5532d3338a0945c065b1f238d44df4ba54c3edd741712d75edd6688d38838dd9"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/ccmorph-0.6.78"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "7f1916764e6bc75c891bb5dbb585c5584356672f240858369591fa8a56bc0b80"
    sha256 cellar: :any,                 x86_64_linux: "893371bdf72a72800d1473e9c4e6c4b21376d60229ea1b201e37f788ceacea6f"
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w", output: buildpath/"bin/ccmorph"),
           "./cmd/ccmorph"
    system "go", "build",
           *std_go_args(ldflags: "-s -w -X main.version=#{version}", output: buildpath/"libexec/ccmorph-driver-agy"),
           "./cmd/ccmorph-driver-agy"
    # ccmorph finds bin/, libexec/, and share/ beside each other; state stays in ~/.config/ccmorph.
    # No lib/ since 0.5.45: it is found from CCMORPH_LIB_DIR's parent.
    # addons/ stays opt-in under libexec/ (never linked into bin/ unless its install.sh is run).
    libexec.install "share", "addons"
    (libexec/"bin").install "bin/ccmorph"
    (libexec/"libexec").install "libexec/ccmorph-driver-agy"
    # A session exports CCMORPH_LIB_DIR to its children; the opt path survives an upgrade,
    # a Cellar version path does not, and every running session's ccmorph would then fail.
    (bin/"ccmorph").write_env_script opt_libexec/"bin/ccmorph", CCMORPH_LIB_DIR: opt_libexec/"lib"
    # zsh Tab completion (ccmorph #281); a release before it ships no _ccmorph.
    completion = libexec/"share/zsh/site-functions/_ccmorph"
    zsh_completion.install_symlink completion if completion.exist?
  end

  def caveats
    <<~EOS
      Profiles live in ~/.config/ccmorph. Add one with:
        ccmorph add <name>
      Requires the claude CLI: https://docs.anthropic.com/en/docs/claude-code/setup
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/ccmorph --version")
    # a session started before an upgrade still names the removed version's library
    assert_match version.to_s, shell_output("CCMORPH_LIB_DIR=/nonexistent/lib #{bin}/ccmorph --version")
    # bin/ccmorph is the compiled binary directly for native tmux/proc_name parity.
    refute_predicate libexec/"bin/ccmorph", :symlink?
    # The shim exits on its own once its --parent-pid (a short sleep) is gone.
    assert_match "shim :",
                 shell_output("sleep 2 & #{libexec}/bin/ccmorph --internal shim 0 http://127.0.0.1:9 --parent-pid=$!")
    # Internal multi-call dispatch uses --internal <cmd>.
    assert_match "usage: ccmorph --internal", shell_output("#{libexec}/bin/ccmorph --internal 2>&1", 2)
    # Opt-in Remote Control add-on is staged under libexec/addons/.
    assert_predicate libexec/"addons/remote-control/ccmorph-rc-hosts", :executable?
    assert_predicate libexec/"addons/remote-control/ccmorph-rc", :executable?
    # Bundled external drivers live under libexec/libexec/ and share/drivers/.
    assert_match version.to_s, shell_output("#{libexec}/libexec/ccmorph-driver-agy --version")
    assert_path_exists libexec/"share/drivers/agy.json"
  end
end
