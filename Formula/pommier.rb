# La formule du tap gloiiire/homebrew-pommier — ce fichier en est la source.
# `scripts/publier.sh` met à jour `tag:` et `revision:` dans le tap.
class Pommier < Formula
  desc "App Store Connect from any terminal: versions, Asset Library, version guard"
  homepage "https://github.com/gloiiire/pommier"
  # Le tag ET la révision : un tag git se déplace (`git tag -f`), le hash du
  # commit non. Homebrew vérifie que l'un pointe toujours sur l'autre.
  url "https://github.com/gloiiire/pommier.git",
      tag:      "v1.0.3",
      revision: "2ead7f714ccc75dc4bd848b2577a34c4a5df2bb3"
  license "MIT"
  head "https://github.com/gloiiire/pommier.git", branch: "main"

  depends_on "rust" => :build

  def install
    system "cargo", "install", *std_cargo_args
    generate_completions_from_executable(bin/"pommier", "completions")
  end

  # La liste déroulante de Kiro (l'autocomplétion d'Amazon, héritière de Fig)
  # lit `~/.fig/autocomplete/build/pommier.js`, pas les complétions de zsh.
  # On la réécrit à chaque installation ou mise à jour, quand Kiro est là, pour
  # qu'elle ne retarde jamais sur les commandes. Un échec n'empêche rien.
  def post_install
    kiro = which("kiro-cli") || File.exist?("/Applications/Kiro CLI.app")
    return unless kiro

    # Homebrew remplace HOME par un dossier temporaire pendant ses étapes :
    # sans le vrai dossier personnel, la spec part dans un ~/.fig jetable, et
    # rien ne le dit (mesuré à la 1.0.3). On le lit dans la base des comptes.
    require "etc"
    with_env(HOME: Etc.getpwuid.dir) do
      system bin/"pommier", "completions", "kiro", "--install"
    end
  rescue StandardError => e
    opoo "Kiro spec not installed (#{e.message}) — run: pommier completions kiro --install"
  end

  def caveats
    <<~EOS
      Import your App Store Connect API key, then check it:
        pommier config key ~/Downloads/AuthKey_XXXXXXXXXX.p8
        pommier config issuer <ISSUER_ID>
        pommier config app com.example.App
        pommier config check

      Kiro (Amazon) autocomplete — installed automatically when Kiro is
      present; otherwise, or to refresh it:
        pommier completions kiro --install
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/pommier --version")
    assert_match "App Store Connect from any terminal", shell_output("#{bin}/pommier --help")
    # Sans identifiants, une erreur nommée — jamais une panique.
    output = shell_output("HOME=#{testpath} #{bin}/pommier versions --app com.example.App --json 2>&1", 1)
    assert_match "no-credentials", output
  end
end
