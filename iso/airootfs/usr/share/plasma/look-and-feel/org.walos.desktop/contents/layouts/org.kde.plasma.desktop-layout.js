// WalOS - layout padrao do Plasma 6
// Painel inferior no estilo Breeze, com o logo do WalOS no menu.

var panel = new Panel
var panelScreen = panel.screen

panel.height = 2 * Math.ceil(gridUnit * 2.5 / 2)

// Painel fixo na borda (nao flutuante) e opaco (nao transparente)
panel.floating = false
panel.floatingApplets = false
panel.opacity = "opaque"

// Limita a largura do painel em telas ultrawide
const maximumAspectRatio = 21 / 9;
if (panel.formFactor === "horizontal") {
    const geo = screenGeometry(panelScreen);
    const maximumWidth = Math.ceil(geo.height * maximumAspectRatio);
    if (geo.width > maximumWidth) {
        panel.alignment = "center";
        panel.minimumLength = maximumWidth;
        panel.maximumLength = maximumWidth;
    }
}

var kickoff = panel.addWidget("org.kde.plasma.kickoff")
if (kickoff) {
    kickoff.currentConfigGroup = ["General"]
    kickoff.writeConfig("icon", "walos-logo")
}

panel.addWidget("org.kde.plasma.pager")
var tasks = panel.addWidget("org.kde.plasma.icontasks")
if (tasks) {
    // Lancadores fixados: Loja no lugar do Discover (removido do
    // sistema, icone morto), depois Dolphin, Konsole e Firefox.
    tasks.currentConfigGroup = ["General"]
    tasks.writeConfig("launchers", "applications:walos-store.desktop,applications:org.kde.dolphin.desktop,applications:org.kde.konsole.desktop,applications:firefox.desktop")
}
panel.addWidget("org.kde.plasma.marginsseparator")
panel.addWidget("org.kde.plasma.systemtray")
panel.addWidget("org.kde.plasma.digitalclock")
panel.addWidget("org.kde.plasma.showdesktop")

// Papel de parede do WalOS em todas as areas de trabalho
var desktopsArray = desktopsForActivity(currentActivity());
for (var j = 0; j < desktopsArray.length; j++) {
    desktopsArray[j].wallpaperPlugin = 'org.kde.image';
    desktopsArray[j].currentConfigGroup = ["Wallpaper", "org.kde.image", "General"];
    desktopsArray[j].writeConfig("Image", "/usr/share/wallpapers/WalOS/contents/images/1920x1080.jpg");
}
