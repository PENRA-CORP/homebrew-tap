# Cask de MAC + (macplus.pro), édité par PENRA.
#
# `version` et `sha256` sont réécrits automatiquement par le workflow
# `.github/workflows/bump-mac-plus.yml` à chaque publication (événement
# `mac-plus-released` envoyé par l'outil de publication, sinon toutes les 2 h).
# Ne pas les éditer à la main.
#
# L'URL est versionnée et immuable (/download/MAC-Plus-<version>.dmg) : pas de
# « SHA256 mismatch » entre une publication et le passage du workflow.
cask "mac-plus" do
  version "1.3.1"
  sha256 "65ecc9cf61096a1e6467d0c4134c745c0b40a8d2595d163e39343ffec05dc47c"

  url "https://macplus.pro/download/MAC-Plus-#{version}.dmg"
  name "MAC +"
  name "Mac+"
  desc "Animated desktop wallpapers, widgets and folder icons"
  homepage "https://macplus.pro/"

  livecheck do
    url "https://macplus.pro/version.json"
    strategy :json do |json|
      json["version"]
    end
  end

  # L'app se met à jour toute seule (Sparkle à partir de la 1.1, son propre
  # module avant) : `brew upgrade` la laisse faire, sauf avec --greedy.
  auto_updates true
  depends_on macos: :ventura # macOS 13 ou plus récent

  app "MAC +.app"

  uninstall quit: "com.macosengine.app"

  zap trash: [
    "~/Library/Application Support/com.macosengine.app",
    "~/Library/Caches/com.macosengine.app",
    "~/Library/HTTPStorages/com.macosengine.app",
    "~/Library/Preferences/com.macosengine.app.plist",
    "~/Library/Saved Application State/com.macosengine.app.savedState",
  ]
end
