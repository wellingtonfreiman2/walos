/*
    WalOS Store - loja de aplicativos do WalOS
    Interface QtQuick.Controls (backend Python em /usr/local/bin/walos-store).
    Nenhum componente Kirigami/PC3 e nenhum icone via tema dentro do QML:
    os icones chegam como caminhos de arquivo resolvidos pelo backend
    (image://icon trava o engine PyQt neste ambiente).
*/

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs

ApplicationWindow {
    id: window
    visible: true
    width: 1120
    height: 760
    title: "WalOS Store"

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
    property var installedAppImage: []
    property var detail: ({source: "", id: "", name: "", summary: "", description: "", developer: "", icon: "", repo: "", version: "", installedVersion: "", downloadSize: "", installedSize: "", screenshots: [], installed: false})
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
        installedAppImage = JSON.parse(backend.appimageApps());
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

    RowLayout {
        anchors.fill: parent
        spacing: 0

        // ---------------------------------------------------------------
        // Barra lateral
        // ---------------------------------------------------------------
        Rectangle {
            Layout.preferredWidth: 228
            Layout.fillHeight: true
            color: palette.alternateBase

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 4

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Image {
                        source: "file:///usr/share/walos-store/logo.png"
                        Layout.preferredWidth: 48
                        Layout.preferredHeight: 48
                        fillMode: Image.PreserveAspectFit
                    }

                    ColumnLayout {
                        spacing: 0
                        Label {
                            text: "WalOS Store"
                            font.bold: true
                            font.pixelSize: 18
                        }
                        Label {
                            text: "Loja de aplicativos"
                            opacity: 0.7
                            font.pixelSize: 13
                        }
                    }
                }

                Item { Layout.preferredHeight: 12 }

                ItemDelegate {
                    Layout.fillWidth: true
                    text: "Explorar"
                    highlighted: stack.currentIndex === 0
                    onClicked: stack.currentIndex = 0
                }
                ItemDelegate {
                    Layout.fillWidth: true
                    text: "Navegar"
                    highlighted: stack.currentIndex === 1
                    onClicked: {
                        window.loadAllCurated();
                        stack.currentIndex = 1;
                    }
                }
                ItemDelegate {
                    Layout.fillWidth: true
                    text: "Instalados"
                    highlighted: stack.currentIndex === 3
                    onClicked: {
                        window.refreshInstalled();
                        stack.currentIndex = 3;
                    }
                }
                ItemDelegate {
                    Layout.fillWidth: true
                    text: "AppImages"
                    highlighted: stack.currentIndex === 5
                    onClicked: {
                        window.refreshInstalled();
                        stack.currentIndex = 5;
                    }
                }

                Label {
                    Layout.topMargin: 16
                    text: "Categorias"
                    opacity: 0.7
                    font.pixelSize: 13
                }

                Repeater {
                    model: window.categoryList
                    ItemDelegate {
                        required property var modelData
                        Layout.fillWidth: true
                        text: modelData.name
                        highlighted: stack.currentIndex === 2 && window.currentCategory === modelData.name
                        onClicked: window.openCategory(modelData.name)
                    }
                }

                Item { Layout.fillHeight: true }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        text: "Apps Flatpak"
                        Layout.fillWidth: true
                    }
                    Switch {
                        checked: window.flatpakOn
                        onToggled: {
                            window.flatpakOn = checked;
                            backend.refreshFlatpak(checked);
                            window.loadExplore();
                            window.refreshInstalled();
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Label {
                        text: "Iniciar com o sistema"
                        Layout.fillWidth: true
                    }
                    Switch {
                        Component.onCompleted: checked = backend.autostartEnabled()
                        onToggled: backend.setAutostart(checked)
                    }
                }

                Label {
                    text: "Versão 1.0"
                    opacity: 0.6
                    font.pixelSize: 13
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

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                color: palette.window

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16

                    TextField {
                        id: searchField
                        Layout.fillWidth: true
                        placeholderText: "Pesquisar aplicativos e pacotes..."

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
                ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: 20

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 170
                            Layout.margins: 16
                            Layout.bottomMargin: 0
                            radius: 12
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: "#0f766e" }
                                GradientStop { position: 1.0; color: "#1d4ed8" }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 20
                                spacing: 16

                                ColumnLayout {
                                    spacing: 8
                                    Label {
                                        text: "Software para o WalOS"
                                        color: "white"
                                        font.pixelSize: 30
                                        font.bold: true
                                    }
                                    Label {
                                        text: "Pacotes otimizados dos repositórios Arch e CachyOS" + (window.flatpakOn ? " — e Flatpak, se você quiser." : ".")
                                        color: "white"
                                        opacity: 0.85
                                        wrapMode: Text.WordWrap
                                        Layout.maximumWidth: 520
                                    }
                                    Button {
                                        text: "Explorar apps"
                                        onClicked: stack.currentIndex = 1
                                    }
                                }
                                Item { Layout.fillWidth: true }
                                Image {
                                    source: "file:///usr/share/walos-store/logo-white.png"
                                    Layout.preferredWidth: 130
                                    Layout.preferredHeight: 130
                                    fillMode: Image.PreserveAspectFit
                                    Layout.alignment: Qt.AlignVCenter
                                }
                            }
                        }

                        ColumnLayout {
                            visible: window.flatpakOn && window.featuredFlat.length > 0
                            Layout.fillWidth: true
                            Layout.leftMargin: 16
                            Layout.rightMargin: 16
                            spacing: 8

                            Label {
                                text: "Flatpak em destaque"
                                font.bold: true
                                font.pixelSize: 20
                            }
                            GridLayout {
                                columns: 3
                                columnSpacing: 16
                                rowSpacing: 16
                                Layout.fillWidth: true
                                Repeater {
                                    model: window.featuredFlat
                                    delegate: appCardDelegate
                                }
                            }
                        }

                        Repeater {
                            model: window.exploreCats
                            ColumnLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                Layout.leftMargin: 16
                                Layout.rightMargin: 16
                                Layout.bottomMargin: 4
                                spacing: 8

                                Label {
                                    text: modelData.name
                                    font.bold: true
                                    font.pixelSize: 20
                                }
                                GridLayout {
                                    columns: 3
                                    columnSpacing: 16
                                    rowSpacing: 16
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
                Item {
                    GridView {
                        id: browseGrid
                        anchors.fill: parent
                        clip: true
                        cellWidth: 348
                        cellHeight: 132
                        model: window.browseApps
                        delegate: appCardDelegate
                    }
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: browseGrid.count === 0 && window.ready
                        spacing: 8
                        Image {
                            Layout.alignment: Qt.AlignHCenter
                            source: "file:///usr/share/walos-store/logo.png"
                            width: 72
                            height: 72
                            fillMode: Image.PreserveAspectFit
                            opacity: 0.5
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Nenhum aplicativo encontrado"
                            font.bold: true
                            font.pixelSize: 18
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            text: "Tente outro termo de busca."
                            opacity: 0.7
                        }
                    }
                }

                // ---------- Página Categoria ----------
                ColumnLayout {
                    spacing: 0
                    Label {
                        Layout.margins: 16
                        font.bold: true
                        font.pixelSize: 26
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
                ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: 16

                        Label {
                            Layout.leftMargin: 16
                            Layout.topMargin: 16
                            font.bold: true
                            font.pixelSize: 20
                            text: "Pacotes do sistema"
                        }
                        Repeater {
                            model: window.installedNative
                            delegate: installedDelegate
                        }

                        ColumnLayout {
                            visible: window.flatpakOn
                            Layout.fillWidth: true
                            spacing: 16
                            Label {
                                Layout.leftMargin: 16
                                font.bold: true
                                font.pixelSize: 20
                                text: "Apps Flatpak"
                            }
                            Repeater {
                                model: window.installedFlat
                                delegate: installedDelegate
                            }
                            Label {
                                Layout.alignment: Qt.AlignHCenter
                                visible: window.installedFlat.length === 0
                                text: "Nenhum app Flatpak instalado"
                                opacity: 0.7
                            }
                        }

                    }
                }

                // ---------- Página Detalhes ----------
                ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: 20

                        Button {
                            Layout.leftMargin: 16
                            Layout.topMargin: 16
                            text: "Voltar"
                            flat: true
                            onClicked: stack.currentIndex = window.lastPage
                        }

                        RowLayout {
                            Layout.leftMargin: 16
                            Layout.rightMargin: 16
                            spacing: 16
                            Image {
                                source: window.detail.icon ? ("file://" + window.detail.icon) : ""
                                Layout.preferredWidth: 96
                                Layout.preferredHeight: 96
                                fillMode: Image.PreserveAspectFit
                            }
                            ColumnLayout {
                                spacing: 6
                                Label {
                                    font.bold: true
                                    font.pixelSize: 26
                                    text: window.detail.name || ""
                                }
                                Label {
                                    text: window.detail.summary || ""
                                    wrapMode: Text.WordWrap
                                    Layout.maximumWidth: 520
                                }
                                RowLayout {
                                    spacing: 6
                                    Rectangle {
                                        visible: (window.detail.repo || "").length > 0
                                        implicitWidth: repoBadgeText.implicitWidth + 16
                                        implicitHeight: repoBadgeText.implicitHeight + 6
                                        radius: height / 2
                                        color: palette.alternateBase
                                        Label {
                                            id: repoBadgeText
                                            anchors.centerIn: parent
                                            text: window.detail.repo || ""
                                            font.pixelSize: 13
                                        }
                                    }
                                    Rectangle {
                                        visible: window.detail.installed
                                        implicitWidth: instBadgeText.implicitWidth + 16
                                        implicitHeight: instBadgeText.implicitHeight + 6
                                        radius: height / 2
                                        color: "#2e7d32"
                                        Label {
                                            id: instBadgeText
                                            anchors.centerIn: parent
                                            text: "Instalado"
                                            color: "white"
                                            font.pixelSize: 13
                                        }
                                    }
                                }
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                text: window.detail.installed ? "Remover" : "Instalar"
                                highlighted: !window.detail.installed
                                onClicked: {
                                    window.opTitle = text + " " + window.detail.name;
                                    window.opLog = "";
                                    window.opResultText = "";
                                    window.opRunning = true;
                                    if (window.detail.installed) {
                                        backend.removeApp(window.detail.source, window.detail.id);
                                    } else {
                                        backend.installApp(window.detail.source, window.detail.id);
                                    }
                                }
                            }
                        }

                        Label {
                            Layout.leftMargin: 16
                            Layout.rightMargin: 16
                            Layout.fillWidth: true
                            text: window.detail.description || ""
                            wrapMode: Text.Wrap
                            visible: text.length > 0
                        }

                        RowLayout {
                            Layout.leftMargin: 16
                            visible: (window.detail.screenshots || []).length > 0
                            spacing: 16
                            Repeater {
                                model: window.detail.screenshots || []
                                Rectangle {
                                    id: shotRect
                                    required property var modelData
                                    Layout.preferredWidth: 320
                                    Layout.preferredHeight: 180
                                    radius: 8
                                    clip: true
                                    color: palette.alternateBase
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
                            Layout.leftMargin: 16
                            columns: 2
                            columnSpacing: 16
                            rowSpacing: 6
                            Label { text: "Versão:"; font.bold: true }
                            Label { text: window.detail.version || "-" }
                            Label { text: "Instalada:"; font.bold: true; visible: window.detail.installed }
                            Label { text: window.detail.installedVersion || "-"; visible: window.detail.installed }
                            Label { text: "Origem:"; font.bold: true }
                            Label { text: window.detail.repo || "-" }
                            Label { text: "Download:"; font.bold: true; visible: window.detail.downloadSize !== "" }
                            Label { text: window.detail.downloadSize || "-"; visible: window.detail.downloadSize !== "" }
                            Label { text: "Tamanho:"; font.bold: true }
                            Label { text: window.detail.installedSize || "-" }
                            Label { text: "Desenvolvedor:"; font.bold: true; visible: window.detail.developer !== "" }
                            Label { text: window.detail.developer || "-"; visible: window.detail.developer !== "" }
                        }

                        Item { Layout.preferredHeight: 18 }
                    }
                }

                // ---------- Página AppImages ----------
                ScrollView {
                    contentWidth: availableWidth
                    ColumnLayout {
                        width: parent.width
                        spacing: 16

                        RowLayout {
                            Layout.leftMargin: 16
                            Layout.topMargin: 16
                            Layout.rightMargin: 16
                            Layout.fillWidth: true
                            Label {
                                font.bold: true
                                font.pixelSize: 20
                                text: "AppImages"
                            }
                            Item { Layout.fillWidth: true }
                            Button {
                                text: "Instalar AppImage..."
                                onClicked: appImageDialog.open()
                            }
                        }
                        Label {
                            Layout.leftMargin: 16
                            Layout.rightMargin: 16
                            Layout.fillWidth: true
                            wrapMode: Text.WordWrap
                            opacity: 0.8
                            text: "Instale aplicativos portáteis de um único arquivo .AppImage: ele é copiado para ~/Applications, ganha ícone e entrada no menu KDE. Para remover, use o botão Remover — ele apaga o arquivo e a entrada do menu."
                        }
                        Repeater {
                            model: window.installedAppImage
                            delegate: installedDelegate
                        }
                        Label {
                            Layout.alignment: Qt.AlignHCenter
                            visible: window.installedAppImage.length === 0
                            text: "Nenhum AppImage instalado — use “Instalar AppImage...” para adicionar um arquivo .AppImage"
                            opacity: 0.7
                        }
                        Item { Layout.preferredHeight: 18 }
                    }
                }
            }
        }
    }

    // Carregando (backend ainda lendo os catálogos)
    ColumnLayout {
        anchors.centerIn: parent
        visible: !window.ready
        spacing: 12
        Image {
            Layout.alignment: Qt.AlignHCenter
            source: "file:///usr/share/walos-store/logo.png"
            Layout.preferredWidth: 96
            Layout.preferredHeight: 96
            fillMode: Image.PreserveAspectFit
        }
        BusyIndicator {
            Layout.alignment: Qt.AlignHCenter
            running: !window.ready
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
        }
        Label {
            Layout.alignment: Qt.AlignHCenter
            text: "Carregando aplicativos..."
            font.pixelSize: 16
        }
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
            radius: 12
            color: palette.window

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: window.opTitle
                        font.bold: true
                        font.pixelSize: 20
                        Layout.fillWidth: true
                    }
                    BusyIndicator {
                        running: window.opRunning
                        visible: window.opRunning
                    }
                }

                TextArea {
                    id: opLogArea
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    readOnly: true
                    wrapMode: Text.Wrap
                    text: window.opLog
                    onTextChanged: cursorPosition = text.length
                    font.family: "monospace"
                    font.pixelSize: 13
                }

                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: window.opResultText
                        Layout.fillWidth: true
                    }
                    Button {
                        text: "Fechar"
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
            implicitWidth: 328
            implicitHeight: 118
            radius: 8
            color: palette.base
            border.color: palette.highlight
            border.width: 1

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12

                Image {
                    source: modelData.icon ? ("file://" + modelData.icon) : ""
                    Layout.preferredWidth: 56
                    Layout.preferredHeight: 56
                    fillMode: Image.PreserveAspectFit
                    Layout.alignment: Qt.AlignTop
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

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
                        font.pixelSize: 13
                    }
                    RowLayout {
                        spacing: 6
                        Rectangle {
                            visible: (modelData.repo || "").length > 0
                            implicitWidth: cardRepoText.implicitWidth + 16
                            implicitHeight: cardRepoText.implicitHeight + 6
                            radius: height / 2
                            color: palette.alternateBase
                            Label {
                                id: cardRepoText
                                anchors.centerIn: parent
                                text: modelData.repo || ""
                                font.pixelSize: 13
                            }
                        }
                        Rectangle {
                            visible: modelData.installed
                            implicitWidth: cardInstText.implicitWidth + 16
                            implicitHeight: cardInstText.implicitHeight + 6
                            radius: height / 2
                            color: "#2e7d32"
                            Label {
                                id: cardInstText
                                anchors.centerIn: parent
                                text: "Instalado"
                                color: "white"
                                font.pixelSize: 13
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
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            implicitHeight: 52
            radius: 8
            color: palette.base

            RowLayout {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 12

                Image {
                    source: modelData.icon ? ("file://" + modelData.icon) : ""
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    fillMode: Image.PreserveAspectFit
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
                        font.pixelSize: 13
                    }
                }
                Button {
                    text: "Remover"
                    onClicked: {
                        window.opTitle = "Remover " + modelData.name;
                        window.opLog = "";
                        window.opResultText = "";
                        window.opRunning = true;
                        backend.removeApp(modelData.source, modelData.id);
                    }
                }
            }
        }
    }

    // Seletor de arquivo para instalar um .AppImage pela loja
    FileDialog {
        id: appImageDialog
        title: "Escolher arquivo AppImage"
        fileMode: FileDialog.OpenFile
        nameFilters: ["AppImage (*.AppImage *.appimage)"]
        onAccepted: {
            window.opTitle = "Instalar AppImage";
            window.opLog = "";
            window.opResultText = "";
            window.opRunning = true;
            backend.installAppImage(selectedFile.toLocalFile());
        }
    }
}
