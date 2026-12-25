class Ccmorph < Formula
  desc "Every Claude Code account, API key and gateway behind one command"
  homepage "https://github.com/akleizor/ccmorph"
  url "https://github.com/akleizor/ccmorph/releases/download/v0.6.59/ccmorph-v0.6.59.tar.gz"
  sha256 "c30fa90b974f7df4329460eaa0a95f6c1c561dcea1e1c54921edfc0ddabc3e67"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/ccmorph-0.6.59"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "3dd02115e344f00375ee99fff828da678dd44a486a088f465462507948c03b2f"
    sha256 cellar: :any,                 x86_64_linux: "61ed62b1457f7cc091b2d76eabedb04cd17489c77610775b660120d3855ef608"
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w", output: buildpath/"libexec/ccmorph-core"),
           "./cmd/ccmorph-core"
    system "go", "build",
           *std_go_args(ldflags: "-s -w -X main.version=#{version}", output: buildpath/"libexec/ccmorph-driver-agy"),
           "./cmd/ccmorph-driver-agy"
    # ccmorph finds libexec/ and share/ beside each other; state stays in ~/.config/ccmorph.
    # No lib/ since 0.5.45: it is found from CCMORPH_LIB_DIR's parent, which needs only libexec/.
    # addons/ stays opt-in under libexec/ (never linked into bin/ unless its install.sh is run).
    libexec.install "bin", "share", "addons"
    (libexec/"libexec").install "libexec/ccmorph-core", "libexec/ccmorph-driver-agy"
    # Hard-link bin/ccmorph to libexec/ccmorph-core so macOS proc_name() / tmux reports
    # "ccmorph" instead of "ccmorph-core" while preserving libexec/ccmorph-core (#1509).
    rm libexec/"bin/ccmorph"
    ln libexec/"libexec/ccmorph-core", libexec/"bin/ccmorph"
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
    # bin/ccmorph stays hard-linked to libexec/ccmorph-core for tmux/proc_name parity (#1509).
    refute_predicate libexec/"bin/ccmorph", :symlink?
    assert_equal (libexec/"bin/ccmorph").stat.ino, (libexec/"libexec/ccmorph-core").stat.ino
    # The shim exits on its own once its --parent-pid (a short sleep) is gone.
    assert_match "shim :",
                 shell_output("sleep 2 & #{libexec}/libexec/ccmorph-core shim 0 http://127.0.0.1:9 --parent-pid=$!")
    # Launch runs ccmorph-core; a missing or unrunnable binary fails here.
    assert_match "usage: ccmorph-core", shell_output("#{libexec}/libexec/ccmorph-core 2>&1", 2)
    # Opt-in Remote Control add-on is staged under libexec/addons/.
    assert_predicate libexec/"addons/remote-control/ccmorph-rc-hosts", :executable?
    assert_predicate libexec/"addons/remote-control/ccmorph-rc", :executable?
    # Bundled external drivers live beside ccmorph-core under libexec/ and share/drivers/.
    assert_match version.to_s, shell_output("#{libexec}/libexec/ccmorph-driver-agy --version")
    assert_path_exists libexec/"share/drivers/agy.json"
  end
end
