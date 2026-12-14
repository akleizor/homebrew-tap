class Ccmorph < Formula
  desc "Every Claude Code account, API key and gateway behind one command"
  homepage "https://github.com/akleizor/ccmorph"
  url "https://github.com/akleizor/ccmorph/releases/download/v0.6.18/ccmorph-v0.6.18.tar.gz"
  sha256 "03bb85f79e41ae07cbfa1e79bdd4fcd05d73c877d24d4886c2e73da315e15bda"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/ccmorph-0.6.17"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "5c869be6b29b27980eefc2f9ea081b2b341a66d0c0a8dd6fdaa2e1b91da0e198"
    sha256 cellar: :any,                 x86_64_linux: "34f1888846c350ad244a40db077c04c4b3f79924817535bae7fe9ca0427ec6bf"
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w", output: buildpath/"libexec/ccmorph-core"),
           "./cmd/ccmorph-core"
    # ccmorph finds libexec/ and share/ beside each other; state stays in ~/.config/ccmorph.
    # No lib/ since 0.5.45: it is found from CCMORPH_LIB_DIR's parent, which needs only libexec/.
    # addons/ stays opt-in under libexec/ (never linked into bin/ unless its install.sh is run).
    libexec.install "bin", "share", "addons"
    (libexec/"libexec").install "libexec/ccmorph-core"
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
    # The shim exits on its own once its --parent-pid (a short sleep) is gone.
    assert_match "shim :",
                 shell_output("sleep 2 & #{libexec}/libexec/ccmorph-core shim 0 http://127.0.0.1:9 --parent-pid=$!")
    # Launch runs ccmorph-core; a missing or unrunnable binary fails here.
    assert_match "usage: ccmorph-core", shell_output("#{libexec}/libexec/ccmorph-core 2>&1", 2)
    # Opt-in Remote Control add-on is staged under libexec/addons/.
    assert_predicate libexec/"addons/remote-control/ccmorph-rc-hosts", :executable?
    assert_predicate libexec/"addons/remote-control/ccmorph-rc", :executable?
  end
end
