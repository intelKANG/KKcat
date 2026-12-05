import Foundation

// MARK: - Supported Languages

enum AppLanguage: String, CaseIterable {
    case auto = "auto"
    case en = "en"
    case zhHans = "zh-Hans"
    case zhHant = "zh-Hant"
    case ja = "ja"
    case ko = "ko"
    case es = "es"
    case fr = "fr"
    case de = "de"

    /// Concrete selectable languages in display order (excluding `.auto`).
    static let concreteCases: [AppLanguage] = [
        .en, .zhHans, .zhHant, .ja, .ko, .es, .fr, .de
    ]

    var nativeDisplayName: String {
        switch self {
        case .auto:   return L10n.systemDefault
        case .en:     return "English"
        case .zhHans: return "简体中文"
        case .zhHant: return "繁體中文"
        case .ja:     return "日本語"
        case .ko:     return "한국어"
        case .es:     return "Español"
        case .fr:     return "Français"
        case .de:     return "Deutsch"
        }
    }

    static func detectSystemLanguage() -> AppLanguage {
        let preferred = (Locale.preferredLanguages.first ?? "en").lowercased()
        if preferred.hasPrefix("zh-hant")
            || preferred.hasPrefix("zh-hk")
            || preferred.hasPrefix("zh-tw")
            || preferred.hasPrefix("zh-mo") {
            return .zhHant
        }
        if preferred.hasPrefix("zh") {
            return .zhHans
        }
        if preferred.hasPrefix("ja") {
            return .ja
        }
        if preferred.hasPrefix("ko") {
            return .ko
        }
        if preferred.hasPrefix("es") {
            return .es
        }
        if preferred.hasPrefix("fr") {
            return .fr
        }
        if preferred.hasPrefix("de") {
            return .de
        }
        return .en
    }

    static func resolve(_ raw: String) -> AppLanguage {
        let normalized = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if normalized.isEmpty || normalized == "auto" {
            return detectSystemLanguage()
        }
        if normalized == "zh" {
            return .zhHans
        }
        if let parsed = AppLanguage(rawValue: normalized) {
            return parsed == .auto ? detectSystemLanguage() : parsed
        }
        return .en
    }

    /// The active resolved concrete language (never returns `.auto`).
    static var current: AppLanguage {
        resolve(CatSettings.shared.language)
    }

    /// Active resolved language code string (e.g. `"en"`, `"zh-Hans"`, `"zh-Hant"`).
    static var resolvedCode: String {
        current.rawValue
    }

    /// Normalizes the stored preference value (`"zh"` -> `"zh-Hans"`, unknown -> `"auto"`).
    static func normalizedPreference(_ raw: String) -> String {
        if raw == "zh" { return AppLanguage.zhHans.rawValue }
        if AppLanguage(rawValue: raw) != nil { return raw }
        return AppLanguage.auto.rawValue
    }
}

// MARK: - Localization Catalog

enum L10n {
    static var current: AppLanguage { AppLanguage.current }

    private static func t(
        en: String,
        zhHans: String,
        zhHant: String,
        ja: String,
        ko: String,
        es: String,
        fr: String,
        de: String
    ) -> String {
        switch AppLanguage.current {
        case .en, .auto: return en
        case .zhHans:    return zhHans
        case .zhHant:    return zhHant
        case .ja:        return ja
        case .ko:        return ko
        case .es:        return es
        case .fr:        return fr
        case .de:        return de
        }
    }

    // MARK: - Status Bar & Permission Alerts

    static func statusSummary(keys: Int, pets: Int) -> String {
        t(
            en: "Today \(keys) keys · \(pets) pets",
            zhHans: "今日 \(keys) 键 · 摸头 \(pets) 次",
            zhHant: "今日 \(keys) 鍵 · 摸頭 \(pets) 次",
            ja: "今日 \(keys) キー · なでなで \(pets) 回",
            ko: "오늘 \(keys)키 · 쓰다듬기 \(pets)회",
            es: "Hoy \(keys) teclas · \(pets) mimos",
            fr: "Aujourd'hui \(keys) touches · \(pets) caresses",
            de: "Heute \(keys) Tasten · \(pets)× gestreichelt"
        )
    }

    static var enableInputMonitoring: String {
        t(
            en: "⚠️ Enable Input Monitoring…",
            zhHans: "⚠️ 开启输入监控权限…",
            zhHant: "⚠️ 開啟輸入監控權限…",
            ja: "⚠️ 入力監視を有効にする…",
            ko: "⚠️ 입력 모니터링 활성화…",
            es: "⚠️ Activar Monitorización de entrada…",
            fr: "⚠️ Activer la surveillance de l'entrée…",
            de: "⚠️ Eingabeüberwachung aktivieren…"
        )
    }

    static var restartToRestoreInput: String {
        t(
            en: "⚠️ Restart to Restore Input…",
            zhHans: "⚠️ 重启以恢复监听…",
            zhHant: "⚠️ 重新啟動以恢復監聽…",
            ja: "⚠️ 再起動して入力を復元…",
            ko: "⚠️ 재시작하여 입력 복구…",
            es: "⚠️ Reiniciar para restaurar la entrada…",
            fr: "⚠️ Redémarrer pour restaurer l'entrée…",
            de: "⚠️ Neu starten, um Eingabe wiederherzustellen…"
        )
    }

    static var restartAlertTitle: String {
        t(
            en: "Authorized — Restart Required",
            zhHans: "已授权，监听启动失败",
            zhHant: "已授權，監聽啟動失敗",
            ja: "許可済み — 再起動が必要です",
            ko: "권한 허용됨 — 재시작 필요",
            es: "Autorizado — Se requiere reiniciar",
            fr: "Autorisé — Redémarrage requis",
            de: "Autorisiert — Neustart erforderlich"
        )
    }

    static func restartAlertBody(path: String) -> String {
        t(
            en: "Please restart kkPaw to re-establish keyboard monitoring.\nApp path: \(path)",
            zhHans: "请重启 kkPaw 以重新建立键盘监听。\n当前位置：\(path)",
            zhHant: "請重新啟動 kkPaw 以重新建立鍵盤監聽。\n目前位置：\(path)",
            ja: "キーボード監視を再開するには kkPaw を再起動してください。\nアプリの場所：\(path)",
            ko: "키보드 모니터링을 다시 시작하려면 kkPaw를 재시작해 주세요.\n앱 위치: \(path)",
            es: "Reinicia kkPaw para restablecer la monitorización del teclado.\nRuta de la app: \(path)",
            fr: "Veuillez redémarrer kkPaw pour rétablir la surveillance du clavier.\nChemin de l'app : \(path)",
            de: "Bitte starte kkPaw neu, um die Tastaturüberwachung wiederherzustellen.\nApp-Pfad: \(path)"
        )
    }

    static var openSettings: String {
        t(
            en: "Open Settings",
            zhHans: "打开输入监控",
            zhHant: "打開輸入監控",
            ja: "設定を開く",
            ko: "설정 열기",
            es: "Abrir Ajustes",
            fr: "Ouvrir Réglages",
            de: "Einstellungen öffnen"
        )
    }

    static var cancel: String {
        t(
            en: "Cancel",
            zhHans: "取消",
            zhHant: "取消",
            ja: "キャンセル",
            ko: "취소",
            es: "Cancelar",
            fr: "Annuler",
            de: "Abbrechen"
        )
    }

    // MARK: - Companions Submenu

    static var companions: String {
        t(
            en: "Companions",
            zhHans: "伙伴",
            zhHant: "夥伴",
            ja: "パートナー",
            ko: "파트너",
            es: "Compañeros",
            fr: "Compagnons",
            de: "Begleiter"
        )
    }

    static var duoMode: String {
        t(
            en: "Duo Mode",
            zhHans: "搭档模式",
            zhHant: "雙貓搭檔",
            ja: "デュオモード",
            ko: "듀오 모드",
            es: "Modo Dúo",
            fr: "Mode Duo",
            de: "Duo-Modus"
        )
    }

    static var left: String {
        t(
            en: "Left",
            zhHans: "左",
            zhHant: "左",
            ja: "左",
            ko: "왼쪽",
            es: "Izquierda",
            fr: "Gauche",
            de: "Links"
        )
    }

    static var right: String {
        t(
            en: "Right",
            zhHans: "右",
            zhHant: "右",
            ja: "右",
            ko: "오른쪽",
            es: "Derecha",
            fr: "Droite",
            de: "Rechts"
        )
    }

    static func leftBuddy(_ name: String) -> String {
        "\(left) · \(name)"
    }

    static func rightBuddy(_ name: String) -> String {
        "\(right) · \(name)"
    }

    static var swapSides: String {
        t(
            en: "Swap Sides",
            zhHans: "左右互换",
            zhHant: "左右互換",
            ja: "左右を入れ替え",
            ko: "좌우 바꾸기",
            es: "Intercambiar lados",
            fr: "Inverser les côtés",
            de: "Seiten tauschen"
        )
    }

    static var duoSpacing: String {
        t(
            en: "Spacing",
            zhHans: "间距",
            zhHant: "間距",
            ja: "距離",
            ko: "간격",
            es: "Distancia",
            fr: "Espacement",
            de: "Abstand"
        )
    }

    static var duoSpacingCozy: String {
        t(
            en: "Cozy",
            zhHans: "贴贴",
            zhHant: "貼貼",
            ja: "ぴったり",
            ko: "가깝게",
            es: "Cerca",
            fr: "Serré",
            de: "Nah"
        )
    }

    static var duoSpacingBalanced: String {
        t(
            en: "Balanced",
            zhHans: "适中",
            zhHant: "適中",
            ja: "標準",
            ko: "보통",
            es: "Normal",
            fr: "Normal",
            de: "Mittel"
        )
    }

    static var duoSpacingRoomy: String {
        t(
            en: "Roomy",
            zhHans: "稍宽",
            zhHant: "稍寬",
            ja: "ゆったり",
            ko: "넓게",
            es: "Amplio",
            fr: "Large",
            de: "Weit"
        )
    }

    static func duoSpacingOption(_ spacing: DuoSpacing) -> String {
        switch spacing {
        case .cozy:     return duoSpacingCozy
        case .balanced: return duoSpacingBalanced
        case .roomy:    return duoSpacingRoomy
        }
    }

    static var activity: String {
        t(
            en: "Activity",
            zhHans: "互动频率",
            zhHant: "互動頻率",
            ja: "ふれあい頻度",
            ko: "상호작용 빈도",
            es: "Actividad",
            fr: "Activité",
            de: "Aktivität"
        )
    }

    static func duoFrequency(_ freq: DuoActivityFrequency) -> String {
        switch freq {
        case .quiet:
            return t(
                en: "Quiet",
                zhHans: "安静",
                zhHant: "安靜",
                ja: "静か",
                ko: "조용함",
                es: "Tranquilo",
                fr: "Calme",
                de: "Ruhig"
            )
        case .normal:
            return t(
                en: "Normal",
                zhHans: "正常",
                zhHant: "正常",
                ja: "ふつう",
                ko: "보통",
                es: "Normal",
                fr: "Normal",
                de: "Normal"
            )
        case .lively:
            return t(
                en: "Lively",
                zhHans: "活泼",
                zhHant: "活潑",
                ja: "活発",
                ko: "활발함",
                es: "Animado",
                fr: "Vif",
                de: "Lebhaft"
            )
        }
    }

    static var playTogether: String {
        t(
            en: "Play Together",
            zhHans: "互动一下",
            zhHant: "互動一下",
            ja: "一緒に遊ぶ",
            ko: "함께 놀기",
            es: "Jugar juntos",
            fr: "Jouer ensemble",
            de: "Zusammen spielen"
        )
    }

    // MARK: - Companion Coats & Eye Themes

    static func buddyName(_ coat: CatCoatTheme) -> String {
        switch coat {
        case .silverWuhua:
            return t(
                en: "Wuhua · Silver Shaded",
                zhHans: "五花 · 银渐层",
                zhHant: "五花 · 銀漸層",
                ja: "ウーフア · シルバーシェーデッド",
                ko: "우화 · 실버 쉐이디드",
                es: "Wuhua · Plateado Sombreado",
                fr: "Wuhua · Silver Shaded",
                de: "Wuhua · Silver Shaded"
            )
        case .silverShaded:
            return t(
                en: "Milkee · Silver Shaded",
                zhHans: "Milkee · 银渐层",
                zhHant: "Milkee · 銀漸層",
                ja: "Milkee · シルバーシェーデッド",
                ko: "Milkee · 실버 쉐이디드",
                es: "Milkee · Plateado Sombreado",
                fr: "Milkee · Silver Shaded",
                de: "Milkee · Silver Shaded"
            )
        case .tabbyMittens:
            return t(
                en: "Matcha · Tabby",
                zhHans: "抹茶 · 狸花",
                zhHant: "抹茶 · 虎斑貓",
                ja: "抹茶 · キジトラ",
                ko: "말차 · 고등어 태비",
                es: "Matcha · Atigrado",
                fr: "Matcha · Tigré",
                de: "Matcha · Tigerkatze"
            )
        case .tabbyNaonao:
            return t(
                en: "Naonao · Tabby",
                zhHans: "闹闹 · 狸花",
                zhHant: "鬧鬧 · 狸花",
                ja: "ナオナオ · キジトラ",
                ko: "나오나오 · 고등어 태비",
                es: "Naonao · Atigrado",
                fr: "Naonao · Tigré",
                de: "Naonao · Tigerkatze"
            )
        case .exoticMimi:
            return t(
                en: "Mimi · Exotic",
                zhHans: "咪咪 · 加菲",
                zhHant: "咪咪 · 加菲",
                ja: "ミミ · エキゾチック",
                ko: "미미 · 엑조틱",
                es: "Mimi · Exótico",
                fr: "Mimi · Exotic",
                de: "Mimi · Exotic"
            )
        case .classicBlack:
            return t(
                en: "Black Cat",
                zhHans: "小黑猫",
                zhHant: "小黑貓",
                ja: "くろねこ",
                ko: "까만 고양이",
                es: "Gato Negro",
                fr: "Chat Noir",
                de: "Schwarze Katze"
            )
        case .siamese:
            return t(
                en: "Siamese",
                zhHans: "暹罗猫",
                zhHant: "暹羅貓",
                ja: "シャム猫",
                ko: "샴 고양이",
                es: "Siamés",
                fr: "Siamois",
                de: "Siamkatze"
            )
        case .shorthair:
            return t(
                en: "Silver Tabby",
                zhHans: "美短银虎斑",
                zhHant: "美短銀虎斑",
                ja: "アメショ・シルバータビー",
                ko: "실버 태비",
                es: "Atigrado Plateado",
                fr: "Tigré Argenté",
                de: "Silber-Tabby"
            )
        case .orangeWhite:
            return t(
                en: "Orange & White",
                zhHans: "橘白猫",
                zhHant: "橘白貓",
                ja: "茶白猫",
                ko: "치즈 태비",
                es: "Naranja y Blanco",
                fr: "Roux et Blanc",
                de: "Rot-Weiß"
            )
        case .chinchillaYige:
            return t(
                en: "Yige · Chinchilla",
                zhHans: "一哥 · 金吉拉",
                zhHant: "一哥 · 金吉拉",
                ja: "イーガー · チンチラ",
                ko: "이거 · 친칠라",
                es: "Yige · Chinchilla",
                fr: "Yige · Chinchilla",
                de: "Yige · Chinchilla"
            )
        case .munchkinDobby:
            return t(
                en: "Dobby · Munchkin",
                zhHans: "多比 · 曼基康",
                zhHant: "多比 · 曼基康",
                ja: "ドビー · マンチカン",
                ko: "도비 · 먼치킨",
                es: "Dobby · Munchkin",
                fr: "Dobby · Munchkin",
                de: "Dobby · Munchkin"
            )
        case .goldenDatou:
            return t(
                en: "Datou · Golden",
                zhHans: "大头 · 金渐层",
                zhHant: "大頭 · 金漸層",
                ja: "ダートウ · ゴールデン",
                ko: "다터우 · 골든",
                es: "Datou · Golden",
                fr: "Datou · Golden",
                de: "Datou · Golden"
            )
        case .ragdollTagore:
            return t(
                en: "Tagore · Ragdoll",
                zhHans: "泰戈尔 · 布偶",
                zhHant: "泰戈爾 · 布偶",
                ja: "タゴール · ラグドール",
                ko: "타고르 · 랙돌",
                es: "Tagore · Ragdoll",
                fr: "Tagore · Ragdoll",
                de: "Tagore · Ragdoll"
            )
        }
    }

    static func coatName(_ coat: CatCoatTheme) -> String {
        buddyName(coat)
    }

    static func compactBuddyName(_ coat: CatCoatTheme) -> String {
        let full = buddyName(coat)
        if let range = full.range(of: " · ") {
            return String(full[..<range.lowerBound])
        }
        return full
    }

    static func eyeName(_ eye: EyeColorTheme) -> String {
        switch eye {
        case .wuhuaEmerald:
            return t(
                en: "Wuhua Emerald",
                zhHans: "五花湖水绿",
                zhHant: "五花湖水綠",
                ja: "ウーフア・エメラルド",
                ko: "우화 에메랄드",
                es: "Esmeralda Wuhua",
                fr: "Émeraude Wuhua",
                de: "Wuhua-Smaragd"
            )
        case .emeraldSilver:
            return t(
                en: "Milkee Sage",
                zhHans: "Milkee 雾灰青",
                zhHant: "Milkee 霧灰青",
                ja: "Milkee セージ",
                ko: "Milkee 세이지",
                es: "Salvia Milkee",
                fr: "Sauge Milkee",
                de: "Milkee-Salbei"
            )
        case .oliveMeadow:
            return t(
                en: "Matcha Olive",
                zhHans: "抹茶橄榄绿",
                zhHant: "抹茶橄欖綠",
                ja: "抹茶オリーブ",
                ko: "말차 올리브",
                es: "Oliva Matcha",
                fr: "Olive Matcha",
                de: "Matcha-Oliv"
            )
        case .naonaoJadeGreen:
            return t(
                en: "Naonao Jade",
                zhHans: "闹闹清翠绿",
                zhHant: "鬧鬧清翠綠",
                ja: "ナオナオ・ジェード",
                ko: "나오나오 제이드",
                es: "Jade Naonao",
                fr: "Jade Naonao",
                de: "Naonao-Jade"
            )
        case .mimiCopperAmber:
            return t(
                en: "Mimi Copper",
                zhHans: "咪咪琥珀铜",
                zhHant: "咪咪琥珀銅",
                ja: "ミミ・カッパー",
                ko: "미미 코퍼",
                es: "Cobre Mimi",
                fr: "Cuivre Mimi",
                de: "Mimi-Kupfer"
            )
        case .neonChartreuse:
            return t(
                en: "Neon Chartreuse",
                zhHans: "荧光黄绿",
                zhHant: "螢光黃綠",
                ja: "ネオンイエローグリーン",
                ko: "네온 연두",
                es: "Verde Neón",
                fr: "Chartreuse Néon",
                de: "Neon-Gelbgrün"
            )
        case .siameseBlue:
            return t(
                en: "Siamese Blue",
                zhHans: "暹罗冰蓝",
                zhHant: "暹羅冰藍",
                ja: "シャムブルー",
                ko: "샴 블루",
                es: "Azul Siamés",
                fr: "Bleu Siamois",
                de: "Siamblau"
            )
        case .warmAmber:
            return t(
                en: "Warm Amber",
                zhHans: "琥珀金",
                zhHant: "琥珀金",
                ja: "アンバーゴールド",
                ko: "따뜻한 호박색",
                es: "Ámbar Cálido",
                fr: "Ambre Chaud",
                de: "Warmes Bernstein"
            )
        case .iceCyan:
            return t(
                en: "Ice Cyan",
                zhHans: "冰晶浅蓝",
                zhHant: "冰晶淺藍",
                ja: "アイスシアン",
                ko: "아이스 시안",
                es: "Cian Hielo",
                fr: "Cyan Glacé",
                de: "Eis-Cyan"
            )
        case .referenceHazel:
            return t(
                en: "Golden Hazel",
                zhHans: "淡金青绿",
                zhHant: "淡金青綠",
                ja: "ゴールデンヘーゼル",
                ko: "골든 헤이즐",
                es: "Avellana Dorado",
                fr: "Noisette Doré",
                de: "Gold-Hasel"
            )
        case .yigeEmerald:
            return t(
                en: "Yige Ice Emerald",
                zhHans: "一哥冰翡翠",
                zhHant: "一哥冰翡翠",
                ja: "イーガー・アイスエメラルド",
                ko: "이거 아이스 에메랄드",
                es: "Esmeralda Hielo Yige",
                fr: "Émeraude Glacée Yige",
                de: "Yige-Eissmaragd"
            )
        case .dobbySeafoam:
            return t(
                en: "Dobby Seafoam",
                zhHans: "多比海沫绿",
                zhHant: "多比海沫綠",
                ja: "ドビー・シーフォーム",
                ko: "도비 씨폼 그린",
                es: "Espuma de Mar Dobby",
                fr: "Écume de Mer Dobby",
                de: "Dobby-Meerschaum"
            )
        case .datouLakeGreen:
            return t(
                en: "Datou Lake Green",
                zhHans: "大头湖翠绿",
                zhHant: "大頭湖翠綠",
                ja: "ダートウ・レイクグリーン",
                ko: "다터우 레이크 그린",
                es: "Verde Lago Datou",
                fr: "Vert Lac Datou",
                de: "Datou-Seegrün"
            )
        case .tagoreOceanBlue:
            return t(
                en: "Tagore Ocean Blue",
                zhHans: "泰戈尔海蓝瞳",
                zhHant: "泰戈爾海藍瞳",
                ja: "タゴール・オーシャンブルー",
                ko: "타고르 오션 블루",
                es: "Azul Océano Tagore",
                fr: "Bleu Océan Tagore",
                de: "Tagore-Ozeanblau"
            )
        }
    }

    // MARK: - Appearance Submenu

    static var appearance: String {
        t(
            en: "Appearance",
            zhHans: "外观",
            zhHant: "外觀",
            ja: "外観",
            ko: "외관",
            es: "Apariencia",
            fr: "Apparence",
            de: "Aussehen"
        )
    }

    static var eyeColor: String {
        t(
            en: "Eye Color",
            zhHans: "瞳色",
            zhHant: "瞳色",
            ja: "瞳の色",
            ko: "눈동자 색",
            es: "Color de ojos",
            fr: "Couleur des yeux",
            de: "Augenfarbe"
        )
    }

    static var leftEyeColor: String {
        t(
            en: "Left Eye Color",
            zhHans: "左瞳色",
            zhHant: "左瞳色",
            ja: "左の瞳の色",
            ko: "왼쪽 눈동자 색",
            es: "Ojos (Izquierda)",
            fr: "Yeux (Gauche)",
            de: "Augenfarbe (Links)"
        )
    }

    static var rightEyeColor: String {
        t(
            en: "Right Eye Color",
            zhHans: "右瞳色",
            zhHant: "右瞳色",
            ja: "右の瞳の色",
            ko: "오른쪽 눈동자 색",
            es: "Ojos (Derecha)",
            fr: "Yeux (Droite)",
            de: "Augenfarbe (Rechts)"
        )
    }

    static var accessoryMenu: String {
        t(
            en: "Accessories",
            zhHans: "配饰",
            zhHant: "配飾",
            ja: "アクセサリー",
            ko: "액세서리",
            es: "Accesorios",
            fr: "Accessoires",
            de: "Accessoires"
        )
    }

    static var hatsMenu: String {
        t(
            en: "Hats",
            zhHans: "小帽子",
            zhHant: "小帽子",
            ja: "帽子",
            ko: "모자",
            es: "Sombreros",
            fr: "Chapeaux",
            de: "Hüte"
        )
    }

    static var neckwearMenu: String {
        t(
            en: "Scarves & Collars",
            zhHans: "围脖与项圈",
            zhHant: "圍脖與項圈",
            ja: "マフラー・首輪",
            ko: "목도리 & 목걸이",
            es: "Bufandas y Collares",
            fr: "Écharpes & Colliers",
            de: "Schals & Halsbänder"
        )
    }

    static var clearAccessories: String {
        t(
            en: "Remove All",
            zhHans: "摘下全部配饰",
            zhHant: "摘下全部配飾",
            ja: "すべて外す",
            ko: "모두 벗기기",
            es: "Quitar todo",
            fr: "Tout retirer",
            de: "Alle ablegen"
        )
    }

    static func hatName(_ hat: CatHat) -> String {
        switch hat {
        case .none:
            return t(
                en: "None",
                zhHans: "无",
                zhHant: "無",
                ja: "なし",
                ko: "없음",
                es: "Ninguno",
                fr: "Aucun",
                de: "Keine"
            )
        case .tangerine:
            return t(
                en: "Lucky Tangerine",
                zhHans: "大吉小橘子",
                zhHant: "大吉小橘子",
                ja: "開運みかん",
                ko: "행운 귤 모자",
                es: "Mandarina de la Suerte",
                fr: "Mandarine Porte-Bonheur",
                de: "Glücks-Mandarine"
            )
        case .frogBeanie:
            return t(
                en: "Frog Knit Beanie",
                zhHans: "青蛙毛线帽",
                zhHant: "青蛙毛線帽",
                ja: "カエルニット帽",
                ko: "개구리 니트 모자",
                es: "Gorro de Ranita",
                fr: "Bonnet Grenouille",
                de: "Frosch-Strickmütze"
            )
        case .pomBeanie:
            return t(
                en: "Pom-Pom Beanie",
                zhHans: "毛球绒线帽",
                zhHant: "毛球絨線帽",
                ja: "ポンポンニット帽",
                ko: "방울 니트 모자",
                es: "Gorro con Pompón",
                fr: "Bonnet à Pompon",
                de: "Bommelmütze"
            )
        case .miniCrown:
            return t(
                en: "Mini Gold Crown",
                zhHans: "迷你小皇冠",
                zhHant: "迷你小皇冠",
                ja: "ミニ王冠",
                ko: "미니 왕관",
                es: "Mini Corona",
                fr: "Mini Couronne",
                de: "Mini-Krone"
            )
        case .strawHat:
            return t(
                en: "Red-Ribbon Straw Hat",
                zhHans: "红丝带草帽",
                zhHant: "紅絲帶草帽",
                ja: "赤リボン麦わら帽子",
                ko: "빨간 리본 밀짚모자",
                es: "Sombrero de Paja",
                fr: "Chapeau de Paille",
                de: "Strohhut mit rotem Band"
            )
        case .santaHat:
            return t(
                en: "Santa Hat",
                zhHans: "圣诞红帽",
                zhHant: "聖誕紅帽",
                ja: "サンタ帽",
                ko: "산타 모자",
                es: "Gorro de Navidad",
                fr: "Bonnet de Noël",
                de: "Nikolausmütze"
            )
        case .reindeerAntlers:
            return t(
                en: "Reindeer Antlers",
                zhHans: "麋鹿小鹿角",
                zhHant: "麋鹿小鹿角",
                ja: "トナカイの角",
                ko: "루돌프 뿔",
                es: "Cuernos de Reno",
                fr: "Bois de Renne",
                de: "Rentiergeweih"
            )
        }
    }

    static func accessoryName(_ accessory: CatAccessory) -> String {
        switch accessory {
        case .none:
            return t(
                en: "None",
                zhHans: "无",
                zhHant: "無",
                ja: "なし",
                ko: "없음",
                es: "Ninguno",
                fr: "Aucun",
                de: "Keine"
            )
        case .luckyRedScarf:
            return t(
                en: "Lucky Red Scarf",
                zhHans: "招财红围脖",
                zhHant: "招財紅圍脖",
                ja: "招財赤いマフラー",
                ko: "복 부르는 빨간 목도리",
                es: "Bufanda Roja de la Suerte",
                fr: "Écharpe Rouge Porte-Bonheur",
                de: "Glücks-Rotschal"
            )
        case .fuScarfCollar:
            return t(
                en: "Fu Cloud Bib",
                zhHans: "福字云肩围脖",
                zhHant: "福字雲肩圍脖",
                ja: "福の雲肩スタイ",
                ko: "복(福) 구름 케이프",
                es: "Babero Nube Fu",
                fr: "Col Nuage Fu",
                de: "Fu-Wolkenkragen"
            )
        case .plaidScarf:
            return t(
                en: "Plaid Scarf",
                zhHans: "英伦格纹围巾",
                zhHant: "英倫格紋圍巾",
                ja: "チェック柄マフラー",
                ko: "체크무늬 목도리",
                es: "Bufanda a Cuadros",
                fr: "Écharpe Écossaise",
                de: "Karoschal"
            )
        case .sageKnitBib:
            return t(
                en: "Sage Knit Ruffle Bib",
                zhHans: "奶油绿花边围兜",
                zhHant: "奶油綠花邊圍兜",
                ja: "セージグリーン編みスタイ",
                ko: "세이지 니트 프릴 턱받이",
                es: "Cuello Tejido Verde Salvia",
                fr: "Col Tricoté Vert Sauge",
                de: "Salbeigrüner Strickkragen"
            )
        case .goldBellCollar:
            return t(
                en: "Gold Bell Collar",
                zhHans: "金铃铛红项圈",
                zhHant: "金鈴鐺紅項圈",
                ja: "金の鈴赤首輪",
                ko: "금방울 빨간 목걸이",
                es: "Collar Rojo con Cascabel",
                fr: "Collier Rouge Clochette d'Or",
                de: "Rotes Goldglöckchen-Halsband"
            )
        case .pearlFlowerCollar:
            return t(
                en: "Daisy Pearl Collar",
                zhHans: "小雏菊珍珠项圈",
                zhHant: "小雛菊珍珠項圈",
                ja: "デイジーパール首輪",
                ko: "데이지 진주 목걸이",
                es: "Collar de Perlas y Margarita",
                fr: "Collier Perles & Marguerite",
                de: "Gänseblümchen-Perlenhalsband"
            )
        case .pinkBowtie:
            return t(
                en: "Pink Bowtie",
                zhHans: "粉色蝴蝶结",
                zhHant: "粉色蝴蝶結",
                ja: "ピンクリボン",
                ko: "핑크 나비넥타이",
                es: "Lazo Rosa",
                fr: "Nœud Papillon Rose",
                de: "Rosa Fliege"
            )
        case .hollyBellCollar:
            return t(
                en: "Holly Bell Collar",
                zhHans: "冬青铃铛项圈",
                zhHant: "冬青鈴鐺項圈",
                ja: "ヒイラギ鈴首輪",
                ko: "호랑가시 방울 목걸이",
                es: "Collar de Acebo",
                fr: "Collier Houx & Clochette",
                de: "Stechpalmen-Glöckchen"
            )
        case .nordicSweaterBib:
            return t(
                en: "Nordic Knit Bib",
                zhHans: "北欧雪花围兜",
                zhHant: "北歐雪花圍兜",
                ja: "北欧ニットスタイ",
                ko: "노르딕 니트 턱받이",
                es: "Cuello Nórdico",
                fr: "Col Nordique",
                de: "Nordischer Strickkragen"
            )
        }
    }

    static var keyboard: String {
        t(
            en: "Keyboard",
            zhHans: "键盘配色",
            zhHant: "鍵盤配色",
            ja: "キーボード",
            ko: "키보드 테마",
            es: "Teclado",
            fr: "Clavier",
            de: "Tastatur"
        )
    }

    static func keyboardTheme(_ theme: KeyboardTheme) -> String {
        switch theme {
        case .classicMilk:
            return t(
                en: "Milk White",
                zhHans: "奶白",
                zhHant: "奶白",
                ja: "ミルクホワイト",
                ko: "밀크 화이트",
                es: "Blanco Leche",
                fr: "Blanc Lait",
                de: "Milchweiß"
            )
        case .midnightHacker:
            return t(
                en: "Midnight Black",
                zhHans: "暗夜黑",
                zhHant: "暗夜黑",
                ja: "ミッドナイトブラック",
                ko: "미드나잇 블랙",
                es: "Negro Medianoche",
                fr: "Noir Minuit",
                de: "Mitternachtsschwarz"
            )
        case .retroCream:
            return t(
                en: "Cream Gray",
                zhHans: "奶油灰",
                zhHant: "奶油灰",
                ja: "クリームグレー",
                ko: "크림 그레이",
                es: "Gris Crema",
                fr: "Gris Crème",
                de: "Cremegrau"
            )
        case .christmasHolly:
            return t(
                en: "Christmas Holly",
                zhHans: "圣诞红绿",
                zhHant: "聖誕紅綠",
                ja: "クリスマスホーリー",
                ko: "크리스마스 홀리",
                es: "Acebo Navideño",
                fr: "Houx de Noël",
                de: "Weihnachts-Stechpalme"
            )
        }
    }

    static var keycapLegends: String {
        t(
            en: "Keycap Legends",
            zhHans: "键帽字符",
            zhHant: "鍵帽字元",
            ja: "キー刻印",
            ko: "키캡 각인",
            es: "Leyendas de teclas",
            fr: "Légendes des touches",
            de: "Tastenbeschriftung"
        )
    }

    static var pointingPadMenu: String {
        t(
            en: "Pointing Pad",
            zhHans: "指针设备",
            zhHant: "指標裝置",
            ja: "ポインティング",
            ko: "포인팅 기기",
            es: "Puntero",
            fr: "Pavé / Souris",
            de: "Zeigegerät"
        )
    }

    static func pointerPadName(_ mode: PointerPadMode) -> String {
        switch mode {
        case .auto:
            return t(
                en: "Auto-Detect",
                zhHans: "自动识别",
                zhHant: "自動識別",
                ja: "自動認識",
                ko: "자동 감지",
                es: "Detección automática",
                fr: "Détection auto",
                de: "Automatisch"
            )
        case .trackpad:
            return t(
                en: "Magic Trackpad",
                zhHans: "妙控板",
                zhHant: "巧控板",
                ja: "Magic Trackpad",
                ko: "Magic Trackpad",
                es: "Magic Trackpad",
                fr: "Magic Trackpad",
                de: "Magic Trackpad"
            )
        case .mouse:
            return t(
                en: "Mouse",
                zhHans: "鼠标",
                zhHant: "滑鼠",
                ja: "マウス",
                ko: "마우스",
                es: "Ratón",
                fr: "Souris",
                de: "Maus"
            )
        }
    }

    static var typingSoundMenu: String {
        t(
            en: "Typing Sound",
            zhHans: "打字音效",
            zhHant: "打字音效",
            ja: "打鍵音",
            ko: "타건음",
            es: "Sonido de Teclas",
            fr: "Son du Clavier",
            de: "Tippgeräusch"
        )
    }

    static func keySoundName(_ profile: KeySoundProfile) -> String {
        switch profile {
        case .off:
            return t(
                en: "Off",
                zhHans: "关闭",
                zhHant: "關閉",
                ja: "オフ",
                ko: "끄기",
                es: "Desactivado",
                fr: "Désactivé",
                de: "Aus"
            )
        case .linear:
            return t(
                en: "Red Switch",
                zhHans: "红轴",
                zhHant: "紅軸",
                ja: "赤軸",
                ko: "적축",
                es: "Switch Rojo",
                fr: "Switch Rouge",
                de: "Roter Switch"
            )
        case .tactile:
            return t(
                en: "Brown Switch",
                zhHans: "茶轴",
                zhHant: "茶軸",
                ja: "茶軸",
                ko: "갈축",
                es: "Switch Marrón",
                fr: "Switch Marron",
                de: "Brauner Switch"
            )
        case .clicky:
            return t(
                en: "Blue Switch",
                zhHans: "青轴",
                zhHant: "青軸",
                ja: "青軸",
                ko: "청축",
                es: "Switch Azul",
                fr: "Switch Bleu",
                de: "Blauer Switch"
            )
        case .mahjong:
            return t(
                en: "Mahjong",
                zhHans: "麻将音",
                zhHant: "麻將音",
                ja: "麻雀音",
                ko: "마작음",
                es: "Mahjong",
                fr: "Mahjong",
                de: "Mahjong"
            )
        case .sleighBell:
            return t(
                en: "Sleigh Bell",
                zhHans: "圣诞铃音",
                zhHant: "聖誕鈴音",
                ja: "ジングルベル",
                ko: "징글벨",
                es: "Cascabel Navideño",
                fr: "Grelots de Noël",
                de: "Schlittenglocken"
            )
        }
    }

    static var catPurrSound: String {
        t(
            en: "Cat Purr Sound",
            zhHans: "猫咪呼噜声",
            zhHant: "貓咪呼嚕聲",
            ja: "猫のゴロゴロ音",
            ko: "고양이 골골송",
            es: "Ronroneo",
            fr: "Ronronnement",
            de: "Katzenschnurren"
        )
    }

    static var keyBadges: String {
        t(
            en: "Key Badges",
            zhHans: "按键气泡",
            zhHant: "按鍵氣泡",
            ja: "キーバッジ",
            ko: "키 배지",
            es: "Insignias de teclas",
            fr: "Badges de touches",
            de: "Tasten-Badges"
        )
    }

    static var musicHeadphones: String {
        t(
            en: "Music Headphones",
            zhHans: "听歌耳机",
            zhHant: "聽歌耳機",
            ja: "音楽ヘッドホン",
            ko: "음악 헤드폰",
            es: "Auriculares de música",
            fr: "Casque audio",
            de: "Musik-Kopfhörer"
        )
    }

    static var keyboardRGB: String {
        t(
            en: "Keyboard RGB",
            zhHans: "键盘流光",
            zhHant: "鍵盤流光",
            ja: "キーボードRGB",
            ko: "키보드 RGB",
            es: "RGB del teclado",
            fr: "RVB du clavier",
            de: "Tastatur-RGB"
        )
    }

    static var off: String {
        t(
            en: "Off",
            zhHans: "关闭",
            zhHant: "關閉",
            ja: "オフ",
            ko: "끄기",
            es: "Desactivado",
            fr: "Désactivé",
            de: "Aus"
        )
    }

    static func marqueeMode(_ mode: KeyboardMarqueeMode) -> String {
        switch mode {
        case .sweep:
            return t(
                en: "Sweep",
                zhHans: "扫光",
                zhHant: "掃光",
                ja: "スイープ",
                ko: "스윕",
                es: "Barrido",
                fr: "Balayage",
                de: "Welle"
            )
        case .loop:
            return t(
                en: "Loop",
                zhHans: "循环",
                zhHant: "循環",
                ja: "ループ",
                ko: "루프",
                es: "Bucle",
                fr: "Boucle",
                de: "Schleife"
            )
        case .ripple:
            return t(
                en: "Ripple",
                zhHans: "波纹",
                zhHant: "波紋",
                ja: "リップル",
                ko: "리플",
                es: "Onda",
                fr: "Ondulation",
                de: "Kräuseln"
            )
        case .all:
            return t(
                en: "Cycle All",
                zhHans: "轮播",
                zhHant: "輪播",
                ja: "すべて循環",
                ko: "전체 순환",
                es: "Alternar todos",
                fr: "Tout alterner",
                de: "Alle wechseln"
            )
        }
    }

    // MARK: - Window Submenu

    static var window: String {
        t(
            en: "Window",
            zhHans: "窗口",
            zhHant: "視窗",
            ja: "ウィンドウ",
            ko: "윈도우",
            es: "Ventana",
            fr: "Fenêtre",
            de: "Fenster"
        )
    }

    static var resizeAndFlip: String {
        t(
            en: "Resize & Flip",
            zhHans: "缩放与翻转",
            zhHant: "縮放與翻轉",
            ja: "サイズ変更と反転",
            ko: "크기 조절 및 반전",
            es: "Cambiar tamaño y voltear",
            fr: "Redimensionner et retourner",
            de: "Größe & Spiegeln"
        )
    }

    static var scale: String {
        t(
            en: "Scale",
            zhHans: "缩放比例",
            zhHant: "縮放比例",
            ja: "拡大率",
            ko: "크기 배율",
            es: "Escala",
            fr: "Échelle",
            de: "Skalierung"
        )
    }

    static var opacity: String {
        t(
            en: "Opacity",
            zhHans: "不透明度",
            zhHant: "不透明度",
            ja: "不透明度",
            ko: "불투명도",
            es: "Opacidad",
            fr: "Opacité",
            de: "Deckkraft"
        )
    }

    static var resetPosition: String {
        t(
            en: "Reset Position",
            zhHans: "重置位置",
            zhHant: "重置位置",
            ja: "位置をリセット",
            ko: "위치 초기화",
            es: "Restablecer posición",
            fr: "Réinitialiser la position",
            de: "Position zurücksetzen"
        )
    }

    static var lockPosition: String {
        t(
            en: "Lock Position",
            zhHans: "锁定位置",
            zhHant: "鎖定位置",
            ja: "位置を固定",
            ko: "위치 잠금",
            es: "Bloquear posición",
            fr: "Verrouiller la position",
            de: "Position sperren"
        )
    }

    static var lockPositionTooltip: String {
        t(
            en: "Prevents accidental dragging while keeping petting active; hold ⌥ to drag",
            zhHans: "锁定后左键不拖动窗口，仍可摸头；按住 ⌥ 可临时拖动",
            zhHant: "鎖定後左鍵不拖動視窗，仍可摸頭；按住 ⌥ 可暫時拖動",
            ja: "誤ドラッグを防ぎつつなでなでは有効；⌥を押しながらドラッグ可能",
            ko: "실수로 드래그되는 것을 방지하며 쓰다듬기는 유지됩니다. ⌥ 키를 누르면 드래그할 수 있습니다.",
            es: "Evita arrastres accidentales manteniendo las caricias; mantén ⌥ para arrastrar",
            fr: "Empêche le déplacement accidentel tout en gardant les caresses ; maintenez ⌥ pour déplacer",
            de: "Verhindert versehentliches Ziehen, Streicheln bleibt aktiv; ⌥ halten zum Ziehen"
        )
    }

    static var clickThrough: String {
        t(
            en: "Click-Through",
            zhHans: "鼠标穿透",
            zhHant: "滑鼠穿透",
            ja: "クリックスルー",
            ko: "클릭 통과",
            es: "Ignorar clics",
            fr: "Clic transparent",
            de: "Klick-Durchlass"
        )
    }

    static var clickThroughTooltip: String {
        t(
            en: "Hold ⌥ to temporarily drag or open context menu",
            zhHans: "按住 ⌥ 可临时拖动或打开右键菜单",
            zhHant: "按住 ⌥ 可暫時拖動或開啟右鍵選單",
            ja: "⌥を押しながらドラッグまたは右クリックメニューを開けます",
            ko: "⌥ 키를 누른 상태에서 드래그하거나 컨텍스트 메뉴를 열 수 있습니다",
            es: "Mantén ⌥ para arrastrar o abrir el menú contextual temporalmente",
            fr: "Maintenez ⌥ pour déplacer temporairement ou ouvrir le menu contextuel",
            de: "⌥ halten zum vorübergehenden Ziehen oder Öffnen des Kontextmenüs"
        )
    }

    static var hideInFullscreen: String {
        t(
            en: "Hide in Fullscreen",
            zhHans: "全屏时自动隐藏",
            zhHant: "全螢幕時自動隱藏",
            ja: "フルスクリーン時に隠す",
            ko: "전체 화면에서 숨기기",
            es: "Ocultar en pantalla completa",
            fr: "Masquer en plein écran",
            de: "Im Vollbild ausblenden"
        )
    }

    static var hideCompanion: String {
        t(
            en: "Hide Companion",
            zhHans: "隐藏伙伴",
            zhHant: "隱藏夥伴",
            ja: "パートナーを隠す",
            ko: "파트너 숨기기",
            es: "Ocultar compañero",
            fr: "Masquer le compagnon",
            de: "Begleiter ausblenden"
        )
    }

    static var showCompanion: String {
        t(
            en: "Show Companion",
            zhHans: "显示伙伴",
            zhHant: "顯示夥伴",
            ja: "パートナーを表示",
            ko: "파트너 보이기",
            es: "Mostrar compañero",
            fr: "Afficher le compagnon",
            de: "Begleiter einblenden"
        )
    }

    // MARK: - Settings Submenu

    static var settings: String {
        t(
            en: "Settings",
            zhHans: "设置",
            zhHant: "設定",
            ja: "設定",
            ko: "설정",
            es: "Ajustes",
            fr: "Réglages",
            de: "Einstellungen"
        )
    }

    static var launchAtLogin: String {
        t(
            en: "Launch at Login",
            zhHans: "开机自启",
            zhHant: "開機自動啟動",
            ja: "ログイン時に起動",
            ko: "로그인 시 자동 실행",
            es: "Abrir al iniciar sesión",
            fr: "Ouvrir à la session",
            de: "Bei Anmeldung starten"
        )
    }

    static var language: String {
        t(
            en: "Language",
            zhHans: "语言",
            zhHant: "語言",
            ja: "言語",
            ko: "언어",
            es: "Idioma",
            fr: "Langue",
            de: "Sprache"
        )
    }

    static var systemDefault: String {
        t(
            en: "System Default",
            zhHans: "跟随系统",
            zhHant: "跟隨系統",
            ja: "システム設定に従う",
            ko: "시스템 기본값",
            es: "Predeterminado del sistema",
            fr: "Par défaut du système",
            de: "Systemstandard"
        )
    }

    static var ecoMode: String {
        t(
            en: "Eco Mode",
            zhHans: "省电模式",
            zhHant: "省電模式",
            ja: "省電力モード",
            ko: "절전 모드",
            es: "Modo Eco",
            fr: "Mode Éco",
            de: "Eco-Modus"
        )
    }

    static var ecoModeTooltip: String {
        t(
            en: "Cap active animation at 30 FPS",
            zhHans: "限制活跃动画为 30 FPS",
            zhHant: "限制活躍動畫為 30 FPS",
            ja: "アクティブ時のアニメーションを 30 FPS に制限",
            ko: "활성 애니메이션을 30 FPS로 제한",
            es: "Limita la animación activa a 30 FPS",
            fr: "Limite l'animation active à 30 FPS",
            de: "Begrenzt aktive Animationen auf 30 FPS"
        )
    }

    static var resetPermissionCache: String {
        t(
            en: "Reset Permission Cache",
            zhHans: "重置权限缓存",
            zhHant: "重置權限快取",
            ja: "権限キャッシュをリセット",
            ko: "권한 캐시 초기화",
            es: "Restablecer caché de permisos",
            fr: "Réinitialiser le cache des autorisations",
            de: "Berechtigungs-Cache zurücksetzen"
        )
    }

    static var checkForUpdates: String {
        t(
            en: "Check for Updates…",
            zhHans: "检查更新…",
            zhHant: "檢查更新…",
            ja: "アップデートを確認…",
            ko: "업데이트 확인…",
            es: "Buscar actualizaciones…",
            fr: "Rechercher des mises à jour…",
            de: "Nach Updates suchen…"
        )
    }

    static var autoCheckUpdates: String {
        t(
            en: "Auto-Check Updates",
            zhHans: "自动检查更新",
            zhHant: "自動檢查更新",
            ja: "自動でアップデート確認",
            ko: "자동 업데이트 확인",
            es: "Buscar actualizaciones automáticamente",
            fr: "Vérification automatique des mises à jour",
            de: "Automatisch nach Updates suchen"
        )
    }

    static var autoRestartOnUpdate: String {
        t(
            en: "Auto-Restart on Update",
            zhHans: "更新后自动重启",
            zhHant: "更新後自動重啟",
            ja: "更新後に自動再起動",
            ko: "업데이트 후 자동 재시작",
            es: "Reiniciar automáticamente al actualizar",
            fr: "Redémarrer automatiquement après mise à jour",
            de: "Nach Update automatisch neu starten"
        )
    }

    static func version(_ ver: String) -> String {
        t(
            en: "Version \(ver)",
            zhHans: "版本 \(ver)",
            zhHant: "版本 \(ver)",
            ja: "バージョン \(ver)",
            ko: "버전 \(ver)",
            es: "Versión \(ver)",
            fr: "Version \(ver)",
            de: "Version \(ver)"
        )
    }

    static var menuProjectHomepage: String {
        t(
            en: "Project Homepage",
            zhHans: "项目地址",
            zhHant: "專案網址",
            ja: "プロジェクトページ",
            ko: "프로젝트 홈페이지",
            es: "Página del proyecto",
            fr: "Page du projet",
            de: "Projektseite"
        )
    }

    static var quitApp: String {
        t(
            en: "Quit",
            zhHans: "退出",
            zhHant: "結束",
            ja: "終了",
            ko: "종료",
            es: "Salir",
            fr: "Quitter",
            de: "Beenden"
        )
    }

    // MARK: - Global Hotkey & Recorder

    static func toggleVisibilityHotkeyMenuTitle(_ shortcut: String) -> String {
        t(
            en: "Hide/Show Hotkey (\(shortcut))…",
            zhHans: "隐藏快捷键 (\(shortcut))…",
            zhHant: "隱藏快捷鍵 (\(shortcut))…",
            ja: "表示切替ショートカット (\(shortcut))…",
            ko: "표시/숨기기 단축키 (\(shortcut))…",
            es: "Atajo mostrar/ocultar (\(shortcut))…",
            fr: "Raccourci masquer/afficher (\(shortcut))…",
            de: "Ein-/Ausblenden-Kurzbefehl (\(shortcut))…"
        )
    }

    static var hotkeyNone: String {
        t(
            en: "None",
            zhHans: "无",
            zhHant: "無",
            ja: "なし",
            ko: "없음",
            es: "Ninguno",
            fr: "Aucun",
            de: "Keiner"
        )
    }

    static var hotkeyRecorderTitle: String {
        t(
            en: "Show/Hide Companion Hotkey",
            zhHans: "隐藏 / 显示伙伴快捷键",
            zhHant: "隱藏 / 顯示夥伴快捷鍵",
            ja: "パートナー表示切替ショートカット",
            ko: "파트너 표시/숨기기 단축키",
            es: "Atajo de compañero",
            fr: "Raccourci du compagnon",
            de: "Kurzbefehl für Begleiter"
        )
    }

    static var hotkeyRecorderPrompt: String {
        t(
            en: "Press a shortcut (Esc to cancel)",
            zhHans: "按下新的组合键（按 Esc 取消）",
            zhHant: "按下新的組合鍵（按 Esc 取消）",
            ja: "新しいショートカットを押してください（Escで取消）",
            ko: "새 단축키를 누르세요 (Esc 취소)",
            es: "Pulsa un atajo (Esc para cancelar)",
            fr: "Appuyez sur un raccourci (Échap pour annuler)",
            de: "Kurzbefehl drücken (Esc zum Abbrechen)"
        )
    }

    static var hotkeyRecorderModifierHint: String {
        t(
            en: "Include ⌘, ⌥, or ⌃",
            zhHans: "请至少包含 ⌘、⌥ 或 ⌃",
            zhHant: "請至少包含 ⌘、⌥ 或 ⌃",
            ja: "⌘、⌥、⌃ のいずれかを含めてください",
            ko: "⌘, ⌥ 또는 ⌃ 키를 포함하세요",
            es: "Incluye ⌘, ⌥ o ⌃",
            fr: "Incluez ⌘, ⌥ ou ⌃",
            de: "Bitte ⌘, ⌥ oder ⌃ einschließen"
        )
    }

    static var hotkeyRecorderSaved: String {
        t(
            en: "Saved",
            zhHans: "已保存",
            zhHant: "已儲存",
            ja: "保存しました",
            ko: "저장됨",
            es: "Guardado",
            fr: "Enregistré",
            de: "Gespeichert"
        )
    }

    static var hotkeyClear: String {
        t(
            en: "Clear",
            zhHans: "清除",
            zhHant: "清除",
            ja: "クリア",
            ko: "지우기",
            es: "Borrar",
            fr: "Effacer",
            de: "Leeren"
        )
    }

    static var hotkeyResetDefault: String {
        t(
            en: "Reset Default",
            zhHans: "恢复默认",
            zhHant: "恢復預設",
            ja: "初期値に戻す",
            ko: "기본값 복원",
            es: "Restablecer",
            fr: "Réinitialiser",
            de: "Standard"
        )
    }

    static var restartApp: String {
        t(
            en: "Restart kkPaw",
            zhHans: "重启 kkPaw",
            zhHant: "重新啟動 kkPaw",
            ja: "kkPaw を再起動",
            ko: "kkPaw 재시작",
            es: "Reiniciar kkPaw",
            fr: "Redémarrer kkPaw",
            de: "kkPaw neu starten"
        )
    }

    // MARK: - Permission Guide Window

    static var permissionGuideTitle: String {
        t(
            en: "Drag kkPaw.app into Input Monitoring",
            zhHans: "拖左侧图标到上方「输入监控」列表",
            zhHant: "將左側圖示拖曳至上方「輸入監控」列表",
            ja: "kkPaw.app を「入力監視」へドラッグ",
            ko: "kkPaw.app을 '입력 모니터링'으로 드래그",
            es: "Arrastra kkPaw.app a Monitorización de entrada",
            fr: "Glissez kkPaw.app dans Surveillance de l'entrée",
            de: "kkPaw.app in Eingabeüberwachung ziehen"
        )
    }

    static var permissionGuideDragHint: String {
        t(
            en: "Drag above ↗",
            zhHans: "按住拖入上方 ↗",
            zhHant: "按住拖入上方 ↗",
            ja: "上へドラッグ ↗",
            ko: "위로 드래그 ↗",
            es: "Arrastra arriba ↗",
            fr: "Glisser en haut ↗",
            de: "Nach oben ziehen ↗"
        )
    }

    static var permissionGuideShowInFinder: String {
        t(
            en: "Show in Finder",
            zhHans: "在访达显示",
            zhHant: "在 Finder 顯示",
            ja: "Finder で表示",
            ko: "Finder에서 보기",
            es: "Mostrar en Finder",
            fr: "Afficher dans le Finder",
            de: "Im Finder zeigen"
        )
    }

    static var permissionGuideResetCache: String {
        t(
            en: "Reset Cache",
            zhHans: "重置旧缓存",
            zhHant: "重置舊快取",
            ja: "キャッシュをリセット",
            ko: "캐시 초기화",
            es: "Restablecer caché",
            fr: "Réinitialiser le cache",
            de: "Cache zurücksetzen"
        )
    }

    static var permissionGuideActive: String {
        t(
            en: "✅ Input Monitoring Active",
            zhHans: "✅ 键盘监听已开启",
            zhHant: "✅ 鍵盤監聽已開啟",
            ja: "✅ 入力監視が有効になりました",
            ko: "✅ 입력 모니터링 활성화됨",
            es: "✅ Monitorización de entrada activa",
            fr: "✅ Surveillance de l'entrée active",
            de: "✅ Eingabeüberwachung aktiv"
        )
    }

    // MARK: - Permission Pill (Canvas Overlay)

    static var permissionPillNeedsPermission: String {
        t(
            en: "Click to Enable Keyboard Access 🔑",
            zhHans: "点击开启全局/游戏键盘监听 🔑",
            zhHant: "點擊開啟全域/遊戲鍵盤監聽 🔑",
            ja: "クリックしてキーボード監視を有効化 🔑",
            ko: "클릭하여 키보드 접근 허용 🔑",
            es: "Clic para activar acceso al teclado 🔑",
            fr: "Cliquer pour activer l'accès clavier 🔑",
            de: "Klicken für Tastaturzugriff 🔑"
        )
    }

    static var permissionPillNeedsRestart: String {
        t(
            en: "Input Stopped — Click to Restart ↻",
            zhHans: "监听启动失败，点击重启重试 ↻",
            zhHant: "監聽啟動失敗，點擊重啟重試 ↻",
            ja: "入力停止 — クリックして再起動 ↻",
            ko: "입력 중단됨 — 클릭하여 재시작 ↻",
            es: "Entrada detenida — Clic para reiniciar ↻",
            fr: "Entrée arrêtée — Cliquer pour redémarrer ↻",
            de: "Eingabe gestoppt — Klicken für Neustart ↻"
        )
    }

    // MARK: - Edit Overlay (CatRenderer)

    static var editFlip: String {
        t(
            en: "⇄ Flip",
            zhHans: "⇄ 翻转",
            zhHant: "⇄ 翻轉",
            ja: "⇄ 反転",
            ko: "⇄ 반전",
            es: "⇄ Voltear",
            fr: "⇄ Retourner",
            de: "⇄ Spiegeln"
        )
    }

    static var editDone: String {
        t(
            en: "✓ Done",
            zhHans: "✓ 完成",
            zhHant: "✓ 完成",
            ja: "✓ 完了",
            ko: "✓ 완료",
            es: "✓ Listo",
            fr: "✓ Terminé",
            de: "✓ Fertig"
        )
    }

    // MARK: - Mouse Click Badges (CatPhysics)

    static var mouseLeft: String {
        t(
            en: "LMB",
            zhHans: "左键",
            zhHant: "左鍵",
            ja: "左",
            ko: "좌클릭",
            es: "BI",
            fr: "BG",
            de: "LMT"
        )
    }

    static var mouseRight: String {
        t(
            en: "RMB",
            zhHans: "右键",
            zhHant: "右鍵",
            ja: "右",
            ko: "우클릭",
            es: "BD",
            fr: "BD",
            de: "RMT"
        )
    }

    static var mouseMiddle: String {
        t(
            en: "MMB",
            zhHans: "中键",
            zhHant: "中鍵",
            ja: "中",
            ko: "휠클릭",
            es: "BC",
            fr: "BM",
            de: "MMT"
        )
    }

    // MARK: - UpdateManager Alerts

    static var ok: String {
        t(
            en: "OK",
            zhHans: "好",
            zhHant: "好",
            ja: "OK",
            ko: "확인",
            es: "Aceptar",
            fr: "OK",
            de: "OK"
        )
    }

    static var close: String {
        t(
            en: "Close",
            zhHans: "关闭",
            zhHant: "關閉",
            ja: "閉じる",
            ko: "닫기",
            es: "Cerrar",
            fr: "Fermer",
            de: "Schließen"
        )
    }

    static var updateUpToDateTitle: String {
        t(
            en: "Already Up to Date",
            zhHans: "kkPaw 已是最新版本",
            zhHant: "kkPaw 已是最新版本",
            ja: "最新バージョンです",
            ko: "이미 최신 버전입니다",
            es: "Ya está actualizado",
            fr: "Déjà à jour",
            de: "Bereits aktuell"
        )
    }

    static func updateUpToDateBody(_ version: String) -> String {
        t(
            en: "You are currently running kkPaw v\(version).",
            zhHans: "当前版本 v\(version) 已是最新版本。",
            zhHant: "目前版本 v\(version) 已是最新版本。",
            ja: "現在お使いの kkPaw v\(version) は最新です。",
            ko: "현재 kkPaw v\(version)을(를) 사용 중입니다.",
            es: "Actualmente estás usando kkPaw v\(version).",
            fr: "Vous utilisez actuellement kkPaw v\(version).",
            de: "Du verwendest derzeit kkPaw v\(version)."
        )
    }

    static var updateCheckFailedTitle: String {
        t(
            en: "Check Failed",
            zhHans: "检查更新失败",
            zhHant: "檢查更新失敗",
            ja: "アップデート確認に失敗",
            ko: "업데이트 확인 실패",
            es: "Error al comprobar",
            fr: "Échec de la vérification",
            de: "Prüfung fehlgeschlagen"
        )
    }

    static func updateCheckFailedBody(_ detail: String) -> String {
        t(
            en: "Could not check GitHub Releases (\(detail)). You can open the Releases page manually.",
            zhHans: "无法连接 GitHub Releases（\(detail)），您可以手动前往发布页查看。",
            zhHant: "無法連線至 GitHub Releases（\(detail)），您可以手動前往發佈頁面查看。",
            ja: "GitHub Releases に接続できませんでした（\(detail)）。リリースページを手動で開けます。",
            ko: "GitHub Releases에 연결할 수 없습니다(\(detail)). 릴리스 페이지를 직접 열 수 있습니다.",
            es: "No se pudo comprobar GitHub Releases (\(detail)). Puedes abrir la página de lanzamientos manualmente.",
            fr: "Impossible de vérifier GitHub Releases (\(detail)). Vous pouvez ouvrir la page des versions manuellement.",
            de: "GitHub Releases konnte nicht geprüft werden (\(detail)). Du kannst die Releases-Seite manuell öffnen."
        )
    }

    static func updateAvailableTitle(_ version: String) -> String {
        t(
            en: "Update Available — kkPaw v\(version)",
            zhHans: "发现新版本 kkPaw v\(version)",
            zhHant: "發現新版本 kkPaw v\(version)",
            ja: "アップデート利用可能 — kkPaw v\(version)",
            ko: "업데이트 가능 — kkPaw v\(version)",
            es: "Actualización disponible — kkPaw v\(version)",
            fr: "Mise à jour disponible — kkPaw v\(version)",
            de: "Update verfügbar — kkPaw v\(version)"
        )
    }

    static func updateAvailableVersionLine(local: String, remote: String) -> String {
        t(
            en: "Current version: v\(local) → Latest: v\(remote)",
            zhHans: "当前版本：v\(local) → 最新版本：v\(remote)",
            zhHant: "目前版本：v\(local) → 最新版本：v\(remote)",
            ja: "現在のバージョン：v\(local) → 最新：v\(remote)",
            ko: "현재 버전: v\(local) → 최신 버전: v\(remote)",
            es: "Versión actual: v\(local) → Última: v\(remote)",
            fr: "Version actuelle : v\(local) → Dernière : v\(remote)",
            de: "Aktuelle Version: v\(local) → Neueste: v\(remote)"
        )
    }

    static var updateNow: String {
        t(
            en: "Update Now",
            zhHans: "立即更新",
            zhHant: "立即更新",
            ja: "今すぐ更新",
            ko: "지금 업데이트",
            es: "Actualizar ahora",
            fr: "Mettre à jour",
            de: "Jetzt aktualisieren"
        )
    }

    static var openReleases: String {
        t(
            en: "Open Releases",
            zhHans: "前往下载页",
            zhHant: "前往下載頁",
            ja: "リリースページを開く",
            ko: "릴리스 페이지 열기",
            es: "Abrir lanzamientos",
            fr: "Ouvrir les versions",
            de: "Releases öffnen"
        )
    }

    static var later: String {
        t(
            en: "Later",
            zhHans: "稍后",
            zhHant: "稍後",
            ja: "あとで",
            ko: "나중에",
            es: "Más tarde",
            fr: "Plus tard",
            de: "Später"
        )
    }

    static var updateFailedTitle: String {
        t(
            en: "Update Failed",
            zhHans: "更新安装失败",
            zhHant: "更新安裝失敗",
            ja: "アップデート失敗",
            ko: "업데이트 실패",
            es: "Error de actualización",
            fr: "Échec de la mise à jour",
            de: "Update fehlgeschlagen"
        )
    }

    static func updateFailedBody(_ detail: String) -> String {
        t(
            en: "Could not install the update (\(detail)). You can download it manually from GitHub Releases.",
            zhHans: "自动安装更新失败（\(detail)），您可以前往 GitHub Releases 手动下载。",
            zhHant: "自動安裝更新失敗（\(detail)），您可以前往 GitHub Releases 手動下載。",
            ja: "アップデートをインストールできませんでした（\(detail)）。GitHub Releases から手動でダウンロードできます。",
            ko: "업데이트를 설치할 수 없습니다(\(detail)). GitHub Releases에서 수동으로 다운로드할 수 있습니다.",
            es: "No se pudo instalar la actualización (\(detail)). Puedes descargarla manualmente desde GitHub Releases.",
            fr: "Impossible d'installer la mise à jour (\(detail)). Vous pouvez la télécharger manuellement depuis GitHub Releases.",
            de: "Das Update konnte nicht installiert werden (\(detail)). Du kannst es manuell von GitHub Releases herunterladen."
        )
    }

    static func updateInstalledTitle(_ version: String) -> String {
        t(
            en: "Update Installed — kkPaw v\(version)",
            zhHans: "kkPaw v\(version) 已安装完成",
            zhHant: "kkPaw v\(version) 已安裝完成",
            ja: "アップデート完了 — kkPaw v\(version)",
            ko: "업데이트 설치됨 — kkPaw v\(version)",
            es: "Actualización instalada — kkPaw v\(version)",
            fr: "Mise à jour installée — kkPaw v\(version)",
            de: "Update installiert — kkPaw v\(version)"
        )
    }

    static var updateInstalledBody: String {
        t(
            en: "The update has been installed and will take effect the next time you restart kkPaw.",
            zhHans: "新版本已安装完成，将在下次重启 kkPaw 时生效。",
            zhHant: "新版本已安裝完成，將在下次重新啟動 kkPaw 時生效。",
            ja: "アップデートがインストールされました。次回 kkPaw を再起動すると反映されます。",
            ko: "업데이트가 설치되었습니다. 다음에 kkPaw를 재시작하면 적용됩니다.",
            es: "La actualización se ha instalado y surtirá efecto la próxima vez que reinicies kkPaw.",
            fr: "La mise à jour a été installée et prendra effet au prochain redémarrage de kkPaw.",
            de: "Das Update wurde installiert und wird beim nächsten Neustart von kkPaw wirksam."
        )
    }

    static var restartNow: String {
        t(
            en: "Restart Now",
            zhHans: "立即重启",
            zhHant: "立即重啟",
            ja: "今すぐ再起動",
            ko: "지금 재시작",
            es: "Reiniciar ahora",
            fr: "Redémarrer maintenant",
            de: "Jetzt neu starten"
        )
    }

    static func updateHTTPError(_ code: Int) -> String {
        t(
            en: "GitHub API returned HTTP \(code).",
            zhHans: "GitHub 接口返回状态码 HTTP \(code)。",
            zhHant: "GitHub API 回傳狀態碼 HTTP \(code)。",
            ja: "GitHub API が HTTP \(code) を返しました。",
            ko: "GitHub API가 HTTP \(code)을(를) 반환했습니다.",
            es: "La API de GitHub devolvió HTTP \(code).",
            fr: "L'API GitHub a renvoyé HTTP \(code).",
            de: "Die GitHub-API hat HTTP \(code) zurückgegeben."
        )
    }

    static var updateEmptyResponse: String {
        t(
            en: "Empty response from GitHub.",
            zhHans: "未收到有效响应。",
            zhHant: "未收到有效回應。",
            ja: "GitHub からの応答が空です。",
            ko: "GitHub에서 빈 응답을 받았습니다.",
            es: "Respuesta vacía de GitHub.",
            fr: "Réponse vide de GitHub.",
            de: "Leere Antwort von GitHub."
        )
    }

    static var updateInvalidDownloadURL: String {
        t(
            en: "Invalid download URL.",
            zhHans: "下载地址无效。",
            zhHant: "下載網址無效。",
            ja: "無効なダウンロードURLです。",
            ko: "잘못된 다운로드 URL입니다.",
            es: "URL de descarga no válida.",
            fr: "URL de téléchargement invalide.",
            de: "Ungültige Download-URL."
        )
    }

    static func updateDownloadHTTPError(_ code: Int) -> String {
        t(
            en: "Download failed with HTTP \(code).",
            zhHans: "下载失败（HTTP \(code)）。",
            zhHant: "下載失敗（HTTP \(code)）。",
            ja: "ダウンロードに失敗しました（HTTP \(code)）。",
            ko: "다운로드 실패 (HTTP \(code)).",
            es: "Error de descarga (HTTP \(code)).",
            fr: "Échec du téléchargement (HTTP \(code)).",
            de: "Download fehlgeschlagen (HTTP \(code))."
        )
    }

    static var updateDownloadedFileMissing: String {
        t(
            en: "Downloaded file is missing.",
            zhHans: "下载文件缺失。",
            zhHant: "下載檔案遺失。",
            ja: "ダウンロードしたファイルが見つかりません。",
            ko: "다운로드한 파일이 없습니다.",
            es: "Falta el archivo descargado.",
            fr: "Le fichier téléchargé est introuvable.",
            de: "Heruntergeladene Datei fehlt."
        )
    }

    static var updateExtractFailed: String {
        t(
            en: "Failed to extract update archive.",
            zhHans: "解压更新包失败。",
            zhHant: "解壓縮更新套件失敗。",
            ja: "アップデートアーカイブの展開に失敗しました。",
            ko: "업데이트 압축 해제에 실패했습니다.",
            es: "Error al extraer el archivo de actualización.",
            fr: "Échec de l'extraction de l'archive de mise à jour.",
            de: "Entpacken des Update-Archivs fehlgeschlagen."
        )
    }

    static var updateAppNotFound: String {
        t(
            en: "kkPaw.app was not found inside the downloaded archive.",
            zhHans: "更新包中未找到 kkPaw.app。",
            zhHant: "更新套件中找不到 kkPaw.app。",
            ja: "ダウンロードしたアーカイブ内に kkPaw.app が見つかりませんでした。",
            ko: "다운로드한 압축 파일에서 kkPaw.app을 찾을 수 없습니다.",
            es: "No se encontró kkPaw.app en el archivo descargado.",
            fr: "kkPaw.app est introuvable dans l'archive téléchargée.",
            de: "kkPaw.app wurde im heruntergeladenen Archiv nicht gefunden."
        )
    }

    static var updateSignatureFailed: String {
        t(
            en: "Code signature verification failed.",
            zhHans: "应用签名校验失败，已中止更新。",
            zhHant: "應用程式簽章驗證失敗，已中止更新。",
            ja: "コード署名の検証に失敗しました。",
            ko: "코드 서명 검증에 실패했습니다.",
            es: "Error en la verificación de la firma de código.",
            fr: "Échec de la vérification de la signature du code.",
            de: "Code-Signaturprüfung fehlgeschlagen."
        )
    }

    static var updateNotAppBundle: String {
        t(
            en: "Current process is not running from a .app bundle.",
            zhHans: "当前未从 .app 包启动，无法自动覆盖安装。",
            zhHant: "目前未從 .app 套件啟動，無法自動覆蓋安裝。",
            ja: "現在のプロセスは .app バンドルから実行されていません。",
            ko: "현재 프로세스가 .app 번들에서 실행되고 있지 않습니다.",
            es: "El proceso actual no se ejecuta desde un paquete .app.",
            fr: "Le processus actuel ne s'exécute pas depuis un paquet .app.",
            de: "Der aktuelle Prozess läuft nicht aus einem .app-Bundle."
        )
    }

    // MARK: - Flattened Menus & Christmas Mode (v1.8.0)

    static var wardrobeMenu: String {
        t(
            en: "Wardrobe",
            zhHans: "衣橱穿搭",
            zhHant: "衣櫥穿搭",
            ja: "ワードローブ",
            ko: "옷장 꾸미기",
            es: "Vestuario",
            fr: "Garde-robe",
            de: "Garderobe"
        )
    }

    static var duoSettingsMenu: String {
        t(
            en: "Duo Settings",
            zhHans: "搭档设置",
            zhHant: "搭檔設定",
            ja: "デュオ設定",
            ko: "듀오 설정",
            es: "Ajustes de Dúo",
            fr: "Réglages Duo",
            de: "Duo-Einstellungen"
        )
    }

    static var deskAndSoundMenu: String {
        t(
            en: "Desk & Sound",
            zhHans: "键鼠与音效",
            zhHant: "鍵鼠與音效",
            ja: "デスクとサウンド",
            ko: "데스크 및 사운드",
            es: "Escritorio y Sonido",
            fr: "Bureau & Son",
            de: "Schreibtisch & Ton"
        )
    }

    static var switchCompanionMenu: String {
        t(
            en: "Switch Companion",
            zhHans: "切换伙伴",
            zhHant: "切換夥伴",
            ja: "パートナー切替",
            ko: "파트너 전환",
            es: "Cambiar Compañero",
            fr: "Changer de Compagnon",
            de: "Begleiter wechseln"
        )
    }

    static var pointerDeviceHeader: String {
        t(
            en: "Pointer Device",
            zhHans: "指针设备",
            zhHant: "指標裝置",
            ja: "ポインティングデバイス",
            ko: "포인팅 장치",
            es: "Dispositivo Puntero",
            fr: "Dispositif de Pointage",
            de: "Zeigegerät"
        )
    }

    static var typingAndPurrHeader: String {
        t(
            en: "Typing & Purr Sound",
            zhHans: "打字与呼噜音效",
            zhHant: "打字與呼嚕音效",
            ja: "打鍵音・ゴロゴロ音",
            ko: "타건음 및 골골송",
            es: "Sonido de Teclas y Ronroneo",
            fr: "Clavier & Ronronnement",
            de: "Tipp- & Schnurrgeräusch"
        )
    }

    static var typingSoundSectionHeader: String {
        t(
            en: "Typing Sound",
            zhHans: "打字音效",
            zhHant: "打字音效",
            ja: "打鍵音",
            ko: "타건음",
            es: "Sonido de Teclas",
            fr: "Son du Clavier",
            de: "Tippgeräusch"
        )
    }

    static var catPurrSectionHeader: String {
        t(
            en: "Purr Sound",
            zhHans: "呼噜音效",
            zhHant: "呼嚕音效",
            ja: "ゴロゴロ音",
            ko: "골골송",
            es: "Ronroneo",
            fr: "Ronronnement",
            de: "Schnurrgeräusch"
        )
    }

    static var christmasModeMenu: String {
        t(
            en: "Christmas Mode",
            zhHans: "圣诞模式",
            zhHant: "聖誕模式",
            ja: "クリスマスモード",
            ko: "크리스마스 모드",
            es: "Modo Navidad",
            fr: "Mode Noël",
            de: "Weihnachtsmodus"
        )
    }

    static var christmasModeActiveMenu: String {
        t(
            en: "Christmas Mode · Active",
            zhHans: "圣诞模式 · 开启中",
            zhHant: "聖誕模式 · 開啟中",
            ja: "クリスマスモード · 有効",
            ko: "크리스마스 모드 · 켜짐",
            es: "Modo Navidad · Activo",
            fr: "Mode Noël · Actif",
            de: "Weihnachtsmodus · Aktiv"
        )
    }

    static var christmasTriggerHeader: String {
        t(
            en: "Activation",
            zhHans: "启动方式",
            zhHant: "啟動方式",
            ja: "有効化",
            ko: "활성화 방식",
            es: "Activación",
            fr: "Activation",
            de: "Aktivierung"
        )
    }

    static var christmasElementsHeader: String {
        t(
            en: "Festive Elements",
            zhHans: "圣诞氛围项",
            zhHant: "聖誕氛圍項",
            ja: "クリスマス演出",
            ko: "크리스마스 요소",
            es: "Elementos Festivos",
            fr: "Éléments Festifs",
            de: "Festliche Elemente"
        )
    }

    static func christmasModeOption(_ mode: ChristmasMode) -> String {
        switch mode {
        case .auto:
            return t(
                en: "Auto (Dec 20–27)",
                zhHans: "自动 (12.20–12.27)",
                zhHant: "自動 (12.20–12.27)",
                ja: "自動 (12/20–27)",
                ko: "자동 (12.20–12.27)",
                es: "Auto (20–27 dic)",
                fr: "Auto (20–27 déc.)",
                de: "Auto (20.–27. Dez.)"
            )
        case .on:
            return t(
                en: "Always On",
                zhHans: "始终开启",
                zhHant: "始終開啟",
                ja: "常にオン",
                ko: "항상 켜기",
                es: "Siempre Activo",
                fr: "Toujours Activé",
                de: "Immer Ein"
            )
        case .off:
            return t(
                en: "Off",
                zhHans: "关闭",
                zhHant: "關閉",
                ja: "オフ",
                ko: "끄기",
                es: "Desactivado",
                fr: "Désactivé",
                de: "Aus"
            )
        }
    }

    static var christmasSnowToggle: String {
        t(
            en: "Warm Snowfall",
            zhHans: "暖金微距飘雪",
            zhHant: "暖金微距飄雪",
            ja: "あったか粉雪",
            ko: "따뜻한 눈송이",
            es: "Nieve Cálida",
            fr: "Neige Dorée",
            de: "Warmer Schneefall"
        )
    }

    static var christmasDeskDecorToggle: String {
        t(
            en: "Lights & Desk Decor",
            zhHans: "彩灯与桌面摆件",
            zhHant: "彩燈與桌面擺件",
            ja: "イルミとデスク飾り",
            ko: "전구 및 데스크 장식",
            es: "Luces y Decoración",
            fr: "Guirlande & Décor",
            de: "Lichter & Deko"
        )
    }

    static var christmasInteractionsToggle: String {
        t(
            en: "Festive Cat Capers",
            zhHans: "猫咪圣诞小剧场",
            zhHant: "貓咪聖誕小劇場",
            ja: "クリスマスミニ劇",
            ko: "크리스마스 고양이 극장",
            es: "Travesuras Navideñas",
            fr: "Scènes de Noël",
            de: "Weihnachtsspaß"
        )
    }

    static var unwrapChristmasGiftNow: String {
        t(
            en: "Send a Christmas Gift!",
            zhHans: "送一份圣诞盲盒！",
            zhHant: "送一份聖誕盲盒！",
            ja: "クリスマスギフトを贈る！",
            ko: "크리스마스 선물 보내기!",
            es: "¡Enviar un Regalo!",
            fr: "Offrir un Cadeau !",
            de: "Weihnachtsgeschenk senden!"
        )
    }

    static var randomChristmasOutfit: String {
        t(
            en: "Random Christmas Outfit",
            zhHans: "一键圣诞换装",
            zhHant: "一鍵聖誕換裝",
            ja: "クリスマスおまかせコーデ",
            ko: "크리스마스 랜덤 코디",
            es: "Atuendo Navideño Aleatorio",
            fr: "Tenue de Noël Aléatoire",
            de: "Zufälliges Weihnachts-Outfit"
        )
    }

    static func christmasGiftPrizeName(_ prize: ChristmasGiftPrize) -> String {
        switch prize {
        case .tunaCan:
            return t(
                en: "Festive Tuna Can",
                zhHans: "圣诞金枪鱼罐头",
                zhHant: "聖誕鮪魚罐頭",
                ja: "クリスマスツナ缶",
                ko: "크리스마스 참치캔",
                es: "Lata de Atún Festiva",
                fr: "Boîte de Thon Festive",
                de: "Festliche Thunfischdose"
            )
        case .windupSnowman:
            return t(
                en: "Wind-Up Snowman",
                zhHans: "发条小雪人",
                zhHant: "發條小雪人",
                ja: "ぜんまい雪だるま",
                ko: "태엽 꼬마 눈사람",
                es: "Muñeco de Nieve a Cuerda",
                fr: "Bonhomme de Neige Mécanique",
                de: "Aufzieh-Schneemann"
            )
        case .gingerbreadCat:
            return t(
                en: "Gingerbread Cat",
                zhHans: "姜饼小猫",
                zhHant: "薑餅小貓",
                ja: "ジンジャーブレッド猫",
                ko: "진저브레드 고양이",
                es: "Gato de Jengibre",
                fr: "Chat en Pain d'Épices",
                de: "Lebkuchen-Katze"
            )
        case .candyCane:
            return t(
                en: "Peppermint Candy Cane",
                zhHans: "拐杖糖",
                zhHant: "拐杖糖",
                ja: "ペパーミントキャンディケイン",
                ko: "페퍼민트 지팡이 사탕",
                es: "Bastón de Caramelo",
                fr: "Sucre d'Orge",
                de: "Zuckerstange"
            )
        case .snowGlobe:
            return t(
                en: "Mini Snow Globe",
                zhHans: "迷你水晶球",
                zhHant: "迷你水晶球",
                ja: "ミニスノードーム",
                ko: "미니 스노우볼",
                es: "Mini Bola de Nieve",
                fr: "Mini Boule à Neige",
                de: "Mini-Schneekugel"
            )
        case .goldenLuckyCat:
            return t(
                en: "Golden Lucky Cat",
                zhHans: "招财金猫",
                zhHant: "招財金貓",
                ja: "黄金の招き猫",
                ko: "황금 복고양이",
                es: "Gato Dorado de la Suerte",
                fr: "Chat Porte-Bonheur Doré",
                de: "Goldene Glückskatze"
            )
        }
    }

    static var christmasSecretRareLabel: String {
        t(
            en: "Secret Rare",
            zhHans: "隐藏款",
            zhHant: "隱藏款",
            ja: "シークレット",
            ko: "시크릿 레어",
            es: "Secreto Raro",
            fr: "Secret Rare",
            de: "Geheim-Selten"
        )
    }

    static func openChristmasBlindBox(unlocked: Int, total: Int) -> String {
        String(
            format: t(
                en: "Open Christmas Blind Box! (%d/%d)",
                zhHans: "拆一份圣诞盲盒！(%d/%d)",
                zhHant: "拆一份聖誕盲盒！(%d/%d)",
                ja: "クリスマスギフトを開封！(%d/%d)",
                ko: "크리스마스 랜덤박스 열기! (%d/%d)",
                es: "¡Abrir Caja Sorpresa Navideña! (%d/%d)",
                fr: "Ouvrir une Boîte Surprise de Noël ! (%d/%d)",
                de: "Weihnachts-Überraschungsbox öffnen! (%d/%d)"
            ),
            unlocked,
            total
        )
    }

    static var christmasGiftNewBadge: String {
        t(
            en: "NEW",
            zhHans: "新解锁",
            zhHant: "新解鎖",
            ja: "NEW",
            ko: "신규 획득",
            es: "NUEVO",
            fr: "NOUVEAU",
            de: "NEU"
        )
    }

    static var christmasGiftDuplicateBadge: String {
        t(
            en: "Collected",
            zhHans: "重复收藏",
            zhHant: "重複收藏",
            ja: "コレクション済",
            ko: "중복 수집",
            es: "Repetido",
            fr: "Déjà collecté",
            de: "Bereits gesammelt"
        )
    }

    static var christmasGiftTapToOpenHint: String {
        t(
            en: "Click to open!",
            zhHans: "点我拆开！",
            zhHant: "點我拆開！",
            ja: "クリックして開封！",
            ko: "클릭해서 열어보세요!",
            es: "¡Clic para abrir!",
            fr: "Cliquez pour ouvrir !",
            de: "Klicken zum Öffnen!"
        )
    }

    // MARK: - Welcome Quick Guide (v1.8.0-rc2)

    static var quickGuideMenuItem: String {
        t(
            en: "Quick Guide…",
            zhHans: "使用引导…",
            zhHant: "使用引導…",
            ja: "クイックガイド…",
            ko: "사용 가이드…",
            es: "Guía Rápida…",
            fr: "Guide Rapide…",
            de: "Kurzanleitung…"
        )
    }

    static var welcomeGuideTitle: String {
        t(
            en: "Welcome to kkPaw",
            zhHans: "欢迎使用 kkPaw",
            zhHant: "歡迎使用 kkPaw",
            ja: "kkPaw へようこそ",
            ko: "kkPaw에 오신 것을 환영합니다",
            es: "Bienvenido a kkPaw",
            fr: "Bienvenue dans kkPaw",
            de: "Willkommen bei kkPaw"
        )
    }

    static var welcomeGuideSubtitle: String {
        t(
            en: "Your cozy desktop cat companion reacts to every keystroke, click, and quiet moment.",
            zhHans: "陪伴你打字、专注与放松的桌面猫咪伙伴。",
            zhHant: "陪伴你打字、專注與放鬆的桌面貓咪夥伴。",
            ja: "タイピングやクリックに寄り添うデスクトップ猫パートナー。",
            ko: "타이핑과 클릭에 반응하며 함께하는 데스크톱 고양이 파트너.",
            es: "Tu compañero felino de escritorio reacciona a cada tecla y clic.",
            fr: "Votre compagnon félin de bureau réagit à chaque touche et clic.",
            de: "Dein Desktop-Katzenbegleiter reagiert auf jeden Tastenanschlag und Klick."
        )
    }

    static var welcomeCard1Title: String {
        t(
            en: "Switch Companions & Settings",
            zhHans: "切换伙伴与设置",
            zhHant: "切換夥伴與設定",
            ja: "パートナー切替と設定",
            ko: "파트너 전환 및 설정",
            es: "Cambiar Compañero y Ajustes",
            fr: "Compagnons & Réglages",
            de: "Begleiter & Einstellungen"
        )
    }

    static var welcomeCard1Body: String {
        t(
            en: "Right-click your cat or click the menu bar paw icon to switch breeds, outfits, keyboards, and sounds.",
            zhHans: "右键点击小猫或点击顶部菜单栏爪印图标，即可切换猫咪品种、穿搭、键盘配色与音效。",
            zhHant: "右鍵點擊小貓或點擊頂部選單列爪印圖示，即可切換貓咪品種、穿搭、鍵盤配色與音效。",
            ja: "猫を右クリック、またはメニューバーの肉球アイコンから猫種・コーデ・キーボード・音声を変更できます。",
            ko: "고양이를 우클릭하거나 메뉴 막대 발바닥 아이콘을 눌러 품종, 의상, 키보드, 사운드를 바꿀 수 있어요.",
            es: "Haz clic derecho en tu gato o en el icono de la barra de menú para cambiar razas, accesorios, teclados y sonidos.",
            fr: "Faites un clic droit sur le chat ou cliquez sur l'icône de la barre des menus pour changer de race, tenue, clavier et sons.",
            de: "Rechtsklicke auf deine Katze oder das Menüleisten-Symbol, um Rassen, Outfits, Tastaturen und Sounds zu wechseln."
        )
    }

    static var welcomeCard2Title: String {
        t(
            en: "Solo & Duo Mode",
            zhHans: "单只与搭档模式",
            zhHant: "單隻與搭檔模式",
            ja: "ソロ＆デュオモード",
            ko: "솔로 및 듀오 모드",
            es: "Modo Solo y Dúo",
            fr: "Mode Solo & Duo",
            de: "Solo- & Duo-Modus"
        )
    }

    static var welcomeCard2Body: String {
        t(
            en: "Switch anytime between Solo and Duo Mode so two companions can type, nap, and play side by side.",
            zhHans: "随时在单只与搭档模式间自由切换，让两只小猫并肩敲键盘、打盹与互动玩耍。",
            zhHant: "隨時在單隻與搭檔模式間自由切換，讓兩隻小貓並肩敲鍵盤、打盹與互動玩耍。",
            ja: "ソロモードとデュオモードをいつでも切替可能。2匹の猫が並んでタイピングやお昼寝を楽しみます。",
            ko: "언제든 솔로와 듀오 모드를 전환해 두 마리 고양이가 나란히 타이핑하고 어울리게 해보세요.",
            es: "Cambia cuando quieras entre modo Solo y Dúo para que dos gatos tecleen y jueguen juntos.",
            fr: "Passez librement du mode Solo au mode Duo pour voir deux compagnons taper et jouer côte à côte.",
            de: "Wechsle jederzeit zwischen Solo- und Duo-Modus, damit zwei Katzen gemeinsam tippen und spielen."
        )
    }

    static var welcomeCard3Title: String {
        t(
            en: "Pet, Drag & Desk Surprises",
            zhHans: "抚摸、拎起与节日彩蛋",
            zhHant: "撫摸、拎起與節日彩蛋",
            ja: "なでなで・移動・サプライズ",
            ko: "쓰다듬기, 드래그 & 깜짝 이벤트",
            es: "Acariciar, Arrastrar y Sorpresas",
            fr: "Caresser, Déplacer & Surprises",
            de: "Streicheln, Ziehen & Überraschungen"
        )
    }

    static var welcomeCard3Body: String {
        t(
            en: "Pet the head or belly for purrs, drag the scruff to move, double-click to play, or click festive surprises on the desk.",
            zhHans: "抚摸头顶或肚皮听呼噜声，按住拖动位置，双击触发小动作，节日时还能点击桌面盲盒拆礼物。",
            zhHant: "撫摸頭頂或肚皮聽呼嚕聲，按住拖動位置，雙擊觸發小動作，節日時還能點擊桌面盲盒拆禮物。",
            ja: "頭やお腹をなでるとゴロゴロ鳴き、ドラッグで移動、ダブルクリックで遊び、季節のギフト箱も開封できます。",
            ko: "머리나 배를 쓰다듬으면 골골송을 들려주고, 드래그로 이동하거나 더블클릭과 데스크 선물을 즐길 수 있어요.",
            es: "Acaricia cabeza o barriga para oír ronroneos, arrastra para mover, haz doble clic para jugar o abre sorpresas festivas.",
            fr: "Caressez la tête ou le ventre pour des ronrons, glissez pour déplacer, double-cliquez pour jouer ou ouvrez les surprises.",
            de: "Streichle Kopf oder Bauch für Schnurren, ziehe zum Verschieben, doppelklicke zum Spielen oder öffne Festtags-Boxen."
        )
    }

    static var welcomeActionSwitchToDuo: String {
        t(
            en: "Try Duo Mode",
            zhHans: "切换搭档模式",
            zhHant: "切換搭檔模式",
            ja: "デュオモードにする",
            ko: "듀오 모드로 전환",
            es: "Probar Modo Dúo",
            fr: "Essayer le Mode Duo",
            de: "Duo-Modus testen"
        )
    }

    static var welcomeActionSwitchToSolo: String {
        t(
            en: "Switch to Solo",
            zhHans: "切回单只模式",
            zhHant: "切回單隻模式",
            ja: "ソロモードに戻す",
            ko: "솔로 모드로 전환",
            es: "Volver a Solo",
            fr: "Passer en Solo",
            de: "Zu Solo wechseln"
        )
    }

    static var welcomeActionSwitchCat: String {
        t(
            en: "Switch Cat",
            zhHans: "换只小猫",
            zhHant: "換隻小貓",
            ja: "猫を変える",
            ko: "고양이 바꾸기",
            es: "Cambiar Gato",
            fr: "Changer de Chat",
            de: "Katze wechseln"
        )
    }

    static var welcomeActionStart: String {
        t(
            en: "Start Companion",
            zhHans: "开始陪伴",
            zhHant: "開始陪伴",
            ja: "はじめる",
            ko: "함께 시작하기",
            es: "Empezar",
            fr: "Commencer",
            de: "Los geht's"
        )
    }
}
