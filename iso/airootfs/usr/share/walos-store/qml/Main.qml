/*
    WalOS Store - loja de aplicativos do WalOS
    Interface Kirigami/QML (backend Python em /usr/local/bin/walos-store).
    Inspiracao de layout: CachyOS Package Installer (sidebar + hero +
    cards por categoria), implementacao propria.
*/

import QtQuick
import QtQuick.Controls as Controls
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Kirigami.ApplicationWindow {
    id: window
    visible: true
    width: 1120
    height: 760
    title: i18n("WalOS Store")

    property bool ready: false
    property bool flatpakOn: true
    property var exploreCats: []
    property var featuredFlat: []
    property var browseApps: []
    property var categoryApps: []
    property var categoryList: []
    property string currentCategory: ""
    property var installedNative: []
    property var installedFlat: []
    property var detail: ({})
    property int lastPage: 0

    property bool opRunning: false
    property string opTitle: ""
    property string opLog: ""
    property string opResultText: ""

    function loadExplore() {
        var data = JSON.parse(backend.exploreData(flatpakOn));
        exploreCats = data.categories;
        featuredFlat = data.featuredFlatpak;
    }

    function loadAllCurated() {
        var all = [];
        for (var i = 0; i < exploreCats.length; i++) {
            all = all.concat(exploreCats[i].apps);
        }
        browseApps = all;
    }

    function doSearch(q) {
        q = q.trim();
        if (q.length === 0) {
            loadAllCurated();
            return;
        }
        browseApps = JSON.parse(backend.searchApps(q, flatpakOn));
    }

    function openCategory(name) {
        currentCategory = name;
        categoryApps = JSON.parse(backend.categoryApps(name, flatpakOn));
        stack.currentIndex = 2;
    }

    function refreshInstalled() {
        var data = JSON.parse(backend.installedApps(flatpakOn));
        installedNative = data.native;
        installedFlat = data.flatpak;
    }

    function openDetails(app) {
        lastPage = stack.currentIndex;
        detail = JSON.parse(backend.details(app.source, app.id));
        stack.currentIndex = 4;
    }

    function reloadAfterOp() {
        loadExplore();
        refreshInstalled();
        if (searchField.text.trim().length > 0) {
            doSearch(searchField.text);
        } else {
            loadAllCurated();
        }
        if (currentCategory.length > 0) {
            categoryApps = JSON.parse(backend.categoryApps(currentCategory, flatpakOn));
        }
        if (stack.currentIndex === 4 && detail.id) {
            detail = JSON.parse(backend.details(detail.source, detail.id));
        }
    }

    Connections {
        target: backend
        function onReadyChanged() {
            window.ready = backend.ready();
            if (window.ready) {
                categoryList = JSON.parse(backend.categoriesData());
                window.loadExplore();
                window.loadAllCurated();
                window.refreshInstalled();
            }
        }
        function onOpOutput(text) {
            opLog += text;
        }
        function onOpFinished(ok, msg) {
            opRunning = false;
            opResultText = msg;
            window.reloadAfterOp();
        }
    }

    Component.onCompleted: {
        if (backend.ready()) {
            ready = true;
            categoryList = JSON.parse(backend.categoriesData());
            loadExplore();
            loadAllCurated();
            refreshInstalled();
        }
    }

    // ---------------------------------------------------------------
    // Barra lateral
    // ---------------------------------------------------------------
    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            Layout.preferredWidth: 228
            Layout.fillHeight: true
            color: Kirigami.Theme.complementaryBackgroundColor

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.smallSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Kirigami.Icon {
                        source: "walos-logo"
                        implicitWidth: Kirigami.Units.iconSizes.huge
                        implicitHeight: Kirigami.Units.iconSizes.huge
                    }

                    ColumnLayout {
                        spacing: 0
                        Kirigami.Heading {
                            text: "WalOS Store"
                            level: 3
                            color: Kirigami.Theme.complementaryTextColor
                        }
                        Label {
                            text: i18n("Loja de aplicativos")
                            color: Kirigami.Theme.complementaryTextColor
                            opacity: 0.7
                            font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                        }
                    }
                }

                Item { Layout.preferredHeight: Kirigami.Units.largeSpacing }

                Kirigami.BasicListItem {
                    Layout.fillWidth: true
                    icon: "go-home"
                    text: i18n("Explorar")
                    highlighted: stack.currentIndex === 0
                    onClicked: stack.currentIndex = 0
                }
                Kirigami.BasicListItem {
                    Layout.fillWidth: true
                    icon: "view-grid"
                    text: i18n("Navegar")
                    highlighted: stack.currentIndex === 1
                    onClicked: {
                        window.loadAllCurated();
                        stack.currentIndex = 1;
                    }
                }
                Kirigami.BasicListItem {
                    Layout.fillWidth: true
                    icon: "dialog-ok-apply"
                    text: i18n("Instalados")
                    highlighted: stack.currentIndex === 3
                    onClicked: {
                        window.refreshInstalled();
                        stack.currentIndex = 3;
                    }
                }

                Label {
                    Layout.topMargin: Kirigami.Units.largeSpacing
                    text: i18n("Categorias")
                    color: Kirigami.Theme.complementaryTextColor
                    opacity: 0.7
                    font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                }

                Repeater {
                    model: window.categoryList
                    Kirigami.BasicListItem {
                        required property var modelData
                        Layout.fillWidth: true
                        icon: modelData.icon
                        text: modelData.name
                        highlighted: stack.currentIndex === 2 && window.currentCategory === modelData.name
                        onClicked: window.openCategory(modelData.name)
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing
                    Kirigami.Icon {
                        source: "flatpak"
                        implicitWidth: Kirigami.Units.iconSizes.small
                        implicitHeight: Kirigami.Units.iconSizes.small
                    }
                    Label {
                        text: i18n("Apps Flatpak")
                        color: Kirigami.Theme.complementaryTextColor
                        Layout.fillWidth: true
                    }
                    PC3.Switch {
                        checked: window.flatpakOn
                        onToggled: {
                            window.flatpakOn = checked;
                            backend.refreshFlatpak(checked);
                            window.loadExplore();
                            window.refreshInstalled();
                        }
                    }
                }

                Label {
                    text: i18n("Versão 1.0")
                    color: Kirigami.Theme.complementaryTextColor
                    opacity: 0.6
                    font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                }
            }
        }

        // ---------------------------------------------------------------
        // Área principal
        // ---------------------------------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // Cabeçalho com busca
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Kirigami.Units.gridUnit * 3
                color: Kirigami.Theme.backgroundColor

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Kirigami.Units.largeSpacing
                    anchors.rightMargin: Kirigami.Units.largeSpacing

                    PC3.TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: i18n("Pesquisar aplicativos e pacotes...")
                        leftPadding: Kirigami.Units.iconSizes.small + Kirigami.Units.smallSpacing * 2

                        Kirigami.Icon {
                            anchors.left: parent.left
                            anchors.leftMargin: Kirigami.Units.smallSpacing
                            anchors.verticalCenter: parent.verticalCenter
                            source: "search"
                            implicitWidth: Kirigami.Units.iconSizes.small
                            implicitHeight: Kirigami.Units.iconSizes.small
                            opacity: 0.6
                        }

                        Timer {
                            id: searchTimer
                            interval: 400
                            onTriggered: {
                                window.doSearch(searchField.text);
                                stack.currentIndex = 1;
                            }
                        }
                        onTextChanged: searchTimer.restart()
                    }
                }
            }

            StackLayout {
                id: stack
                Layout.fillWidth: true
                Layout.fillHeight: true

                // ---------- Página Explorar ----------
                Controls.ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: Kirigami.Units.largeSpacing

                        // Hero
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Kirigami.Units.gridUnit * 7
                            radius: Kirigami.Units.largeSpacing
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#0f766e" }
                                GradientStop { position: 1.0; color: "#1d4ed8" }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: Kirigami.Units.largeSpacing

                                ColumnLayout {
                                    spacing: Kirigami.Units.smallSpacing
                                    Label {
                                        text: i18n("Software para o WalOS")
                                        color: "white"
                                        font.pixelSize: Kirigami.Units.fontMetrics.title.pointSize * 1.6
                                        font.weight: Font.Bold
                                    }
                                    Label {
                                        text: i18n("Pacotes otimizados dos repositórios Arch e CachyOS" + (window.flatpakOn ? " — e Flatpak, se você quiser." : "."))
                                        color: "white"
                                        opacity: 0.85
                                        wrapMode: Text.WordWrap
                                        Layout.maximumWidth: 520
                                    }
                                    PC3.Button {
                                        text: i18n("Explorar apps")
                                        onClicked: stack.currentIndex = 1
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Image {
                                    source: "file:///usr/share/walos-store/logo-white.png"
                                    width: 130
                                    height: 130
                                    fillMode: Image.PreserveAspectFit
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }
                        }

                        // Destaques Flatpak
                        ColumnLayout {
                            visible: window.flatpakOn && window.featuredFlat.length > 0
                            Layout.fillWidth: true
                            spacing: Kirigami.Units.smallSpacing

                            Kirigami.Heading {
                                level: 2
                                text: i18n("Flatpak em destaque")
                            }
                            GridLayout {
                                columns: 3
                                columnSpacing: Kirigami.Units.largeSpacing
                                rowSpacing: Kirigami.Units.largeSpacing
                                Layout.fillWidth: true
                                Repeater {
                                    model: window.featuredFlat
                                    delegate: appCardDelegate
                                }
                            }
                        }

                        // Categorias
                        Repeater {
                            model: window.exploreCats
                            ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: Kirigami.Units.smallSpacing

                                Kirigami.Heading {
                                    level: 2
                                    text: modelData.name
                                }
                                GridLayout {
                                    columns: 3
                                    columnSpacing: Kirigami.Units.largeSpacing
                                    rowSpacing: Kirigami.Units.largeSpacing
                                    Layout.fillWidth: true
                                    Repeater {
                                        model: modelData.apps
                                        delegate: appCardDelegate
                                    }
                                }
                            }
                        }
                    }
                }

                // ---------- Página Navegar / buscar ----------
                GridView {
                    id: browseGrid
                    clip: true
                    cellWidth: 348
                    cellHeight: 132
                    model: window.browseApps
                    delegate: appCardDelegate
                    Kirigami.PlaceholderMessage {
                        anchors.centerIn: parent
                        visible: browseGrid.count === 0 && window.ready
                        icon.name: "search"
                        text: i18n("Nenhum aplicativo encontrado")
                        explanation: i18n("Tente outro termo de busca.")
                    }
                }

                // ---------- Página Categoria ----------
                ColumnLayout {
                    spacing: 0
                    Kirigami.Heading {
                        Layout.margins: Kirigami.Units.largeSpacing
                        level: 1
                        text: window.currentCategory
                    }
                    GridView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        cellWidth: 348
                        cellHeight: 132
                        model: window.categoryApps
                        delegate: appCardDelegate
                    }
                }

                // ---------- Página Instalados ----------
                Controls.ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: Kirigami.Units.largeSpacing

                        Kirigami.Heading { level: 2; text: i18n("Pacotes do sistema") }
                        Repeater {
                            model: window.installedNative
                            delegate: installedDelegate
                        }

                        ColumnLayout {
                            visible: window.flatpakOn
                            spacing: Kirigami.Units.largeSpacing
                            Kirigami.Heading { level: 2; text: i18n("Apps Flatpak") }
                            Repeater {
                                model: window.installedFlat
                                delegate: installedDelegate
                            }
                            Kirigami.PlaceholderMessage {
                                Layout.fillWidth: true
                                visible: window.installedFlat.length === 0
                                icon.name: "flatpak"
                                text: i18n("Nenhum app Flatpak instalado")
                            }
                        }
                    }
                }

                // ---------- Página Detalhes ----------
                Controls.ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: Kirigami.Units.largeSpacing

                        PC3.Button {
                            icon.name: "go-previous"
                            text: i18n("Voltar")
                            flat: true
                            onClicked: stack.currentIndex = window.lastPage
                        }

                        RowLayout {
                            spacing: Kirigami.Units.largeSpacing
                            Kirigami.Icon {
                                source: window.detail.icon || "applications-other"
                                implicitWidth: Kirigami.Units.iconSizes.enormous
                                implicitHeight: Kirigami.Units.iconSizes.enormous
                            }
                            ColumnLayout {
                                spacing: Kirigami.Units.smallSpacing
                                Kirigami.Heading {
                                    level: 1
                                    text: window.detail.name || ""
                                }
                                Label {
                                    text: window.detail.summary || ""
                                    wrapMode: Text.WordWrap
                                    Layout.maximumWidth: 520
                                }
                                RowLayout {
                                    spacing: Kirigami.Units.smallSpacing
                                    Rectangle {
                                        visible: (window.detail.repo || "").length > 0
                                        implicitWidth: repoBadgeText.implicitWidth + Kirigami.Units.smallSpacing * 2
                                        implicitHeight: repoBadgeText.implicitHeight + Kirigami.Units.smallSpacing
                                        radius: height / 2
                                        color: Kirigami.Theme.alternateBackgroundColor
                                        Label {
                                            id: repoBadgeText
                                            anchors.centerIn: parent
                                            text: window.detail.repo || ""
                                            font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                                        }
                                    }
                                    Rectangle {
                                        visible: window.detail.installed
                                        implicitWidth: instBadgeText.implicitWidth + Kirigami.Units.smallSpacing * 2
                                        implicitHeight: instBadgeText.implicitHeight + Kirigami.Units.smallSpacing
                                        radius: height / 2
                                        color: "#2e7d32"
                                        Label {
                                            id: instBadgeText
                                            anchors.centerIn: parent
                                            text: i18n("Instalado")
                                            color: "white"
                                            font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                                        }
                                    }
                                }
                            }
                            Item { Layout.fillWidth: true }
                            PC3.Button {
                                text: window.detail.installed ? i18n("Remover") : i18n("Instalar")
                                icon.name: window.detail.installed ? "list-remove" : "list-add"
                                highlighted: !window.detail.installed
                                onClicked: {
                                    opTitle = text + " " + window.detail.name;
                                    opLog = "";
                                    opResultText = "";
                                    opRunning = true;
                                    if (window.detail.installed) {
                                        backend.removeApp(window.detail.source, window.detail.id);
                                    } else {
                                        backend.installApp(window.detail.source, window.detail.id);
                                    }
                                }
                            }
                        }

                        Label {
                            text: window.detail.description || ""
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                            visible: text.length > 0
                        }

                        RowLayout {
                            visible: (window.detail.screenshots || []).length > 0
                            spacing: Kirigami.Units.largeSpacing
                            Repeater {
                                model: window.detail.screenshots || []
                                Rectangle {
                                    id: shotRect
                                    required property var modelData
                                    width: 320
                                    height: 180
                                    radius: Kirigami.Units.smallSpacing
                                    clip: true
                                    color: Kirigami.Theme.alternateBackgroundColor
                                    Image {
                                        anchors.fill: parent
                                        source: shotRect.modelData
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true
                                    }
                                }
                            }
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: Kirigami.Units.largeSpacing
                            rowSpacing: Kirigami.Units.smallSpacing
                            Label { text: i18n("Versão:"); font.bold: true }
                            Label { text: window.detail.version || "-" }
                            Label { text: i18n("Instalada:"); font.bold: true; visible: window.detail.installed }
                            Label { text: window.detail.installedVersion || "-"; visible: window.detail.installed }
                            Label { text: i18n("Origem:"); font.bold: true }
                            Label { text: window.detail.repo || "-" }
                            Label { text: i18n("Download:"); font.bold: true; visible: window.detail.downloadSize !== "" }
                            Label { text: window.detail.downloadSize || "-"; visible: window.detail.downloadSize !== "" }
                            Label { text: i18n("Tamanho:"); font.bold: true }
                            Label { text: window.detail.installedSize || "-" }
                            Label { text: i18n("Desenvolvedor:"); font.bold: true; visible: window.detail.developer !== "" }
                            Label { text: window.detail.developer || "-"; visible: window.detail.developer !== "" }
                        }

                        Item { Layout.preferredHeight: Kirigami.Units.gridUnit }
                    }
                }
            }
        }
    }

    // Placeholder enquanto o backend carrega
    Kirigami.PlaceholderMessage {
        anchors.centerIn: parent
        visible: !window.ready
        icon.name: "walos-logo"
        text: i18n("Carregando aplicativos...")
    }
    PC3.BusyIndicator {
        anchors.centerIn: parent
        running: !window.ready
        visible: !window.ready
        width: Kirigami.Units.gridUnit * 3
        height: Kirigami.Units.gridUnit * 3
    }

    // Diálogo de progresso das operações (instalação/remoção)
    Rectangle {
        anchors.fill: parent
        z: 10
        visible: window.opRunning || window.opResultText.length > 0
        color: "#80000000"

        MouseArea { anchors.fill: parent }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width * 0.75, 680)
            height: Math.min(parent.height * 0.7, 440)
            radius: Kirigami.Units.largeSpacing
            color: Kirigami.Theme.backgroundColor

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.largeSpacing

                RowLayout {
                    Layout.fillWidth: true
                    Kirigami.Heading {
                        level: 2
                        text: window.opTitle
                        Layout.fillWidth: true
                    }
                    PC3.BusyIndicator {
                        running: window.opRunning
                        visible: window.opRunning
                    }
                }

                Controls.TextArea {
                    id: opLogArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    readOnly: true
                    wrapMode: Text.Wrap
                    text: window.opLog
                    onTextChanged: cursorPosition = text.length
                    font.family: "monospace"
                    font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: window.opResultText
                        Layout.fillWidth: true
                    }
                    PC3.Button {
                        text: i18n("Fechar")
                        enabled: !window.opRunning
                        onClicked: window.opResultText = ""
                    }
                }
            }
        }
    }

    // Componente de card de aplicativo
    Component {
        id: appCardDelegate
        Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitWidth: 328
            implicitHeight: 118
            radius: Kirigami.Units.smallSpacing
            color: Kirigami.Theme.viewBackgroundColor
            border.color: Kirigami.Theme.highlightColor
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.largeSpacing
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    source: modelData.icon
                    implicitWidth: Kirigami.Units.iconSizes.huge
                    implicitHeight: Kirigami.Units.iconSizes.huge
                    Layout.alignment: Qt.AlignTop
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: Kirigami.Units.smallSpacing

                    Label {
                        text: modelData.name
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Label {
                        text: modelData.summary || ""
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        opacity: 0.8
                        font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                    }
                    RowLayout {
                        spacing: Kirigami.Units.smallSpacing
                        Rectangle {
                            visible: (modelData.repo || "").length > 0
                            implicitWidth: cardRepoText.implicitWidth + Kirigami.Units.smallSpacing * 2
                            implicitHeight: cardRepoText.implicitHeight + Kirigami.Units.smallSpacing
                            radius: height / 2
                            color: Kirigami.Theme.alternateBackgroundColor
                            Label {
                                id: cardRepoText
                                anchors.centerIn: parent
                                text: modelData.repo || ""
                                font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                            }
                        }
                        Rectangle {
                            visible: modelData.installed
                            implicitWidth: cardInstText.implicitWidth + Kirigami.Units.smallSpacing * 2
                            implicitHeight: cardInstText.implicitHeight + Kirigami.Units.smallSpacing
                            radius: height / 2
                            color: "#2e7d32"
                            Label {
                                id: cardInstText
                                anchors.centerIn: parent
                                text: i18n("Instalado")
                                color: "white"
                                font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                            }
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: window.openDetails(modelData)
            }
        }
    }

    // Linha de aplicativo instalado (com botão remover)
    Component {
        id: installedDelegate
        Rectangle {
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: Kirigami.Units.gridUnit * 2.6
            radius: Kirigami.Units.smallSpacing
            color: Kirigami.Theme.viewBackgroundColor

            RowLayout {
                anchors.fill: parent
                anchors.margins: Kirigami.Units.smallSpacing
                spacing: Kirigami.Units.largeSpacing

                Kirigami.Icon {
                    source: modelData.icon
                    implicitWidth: Kirigami.Units.iconSizes.medium
                    implicitHeight: Kirigami.Units.iconSizes.medium
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Label {
                        text: modelData.name
                        font.bold: true
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Label {
                        text: modelData.version + "  •  " + modelData.repo
                        opacity: 0.75
                        font.pixelSize: Kirigami.Units.fontMetrics.small.pointSize
                    }
                }
                PC3.Button {
                    icon.name: "list-remove"
                    text: i18n("Remover")
                    onClicked: {
                        window.opTitle = i18n("Remover ") + modelData.name;
                        window.opLog = "";
                        window.opResultText = "";
                        window.opRunning = true;
                        backend.removeApp(modelData.source, modelData.id);
                    }
                }
            }
        }
    }

}
