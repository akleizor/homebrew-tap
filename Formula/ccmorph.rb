class Ccmorph < Formula
  desc "Every Claude Code account, API key and gateway behind one command"
  homepage "https://github.com/akleizor/ccmorph"
  url "https://github.com/akleizor/ccmorph/releases/download/v0.6.56/ccmorph-v0.6.56.tar.gz"
  sha256 "9158069bcfd505dc7585d7158873ff0c01982158461957e90eee038068acf300"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  bottle do
    root_url "https://github.com/akleizor/homebrew-tap/releases/download/ccmorph-0.6.56"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:  "b26d1b68dc6e5f475e2c4ec4e7de0349d17e189b312a8b602812ee9d4525cf87"
    sha256 cellar: :any,                 x86_64_linux: "8c0e16d7742a22fb466d94c014aa85b87f2fdae6b158ed47d47491b812fea0aa"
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
