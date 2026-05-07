import Foundation

enum L10n {
    private static let isZh: Bool = {
        guard let lang = Locale.preferredLanguages.first else { return false }
        return lang.hasPrefix("zh")
    }()

    // MARK: - Tab names
    static var newFile: String { isZh ? "新建文件" : "New File" }
    static var sendTo: String { isZh ? "发送到" : "Send To" }
    static var favorites: String { isZh ? "常用" : "Favorites" }
    static var quickAction: String { isZh ? "快速操作" : "Quick Actions" }
    static var mainMenu: String { isZh ? "主菜单" : "Main Menu" }

    // MARK: - Common
    static var selectItem: String { isZh ? "选择一项" : "Select an item" }
    static var name: String { isZh ? "名称" : "Name" }
    static var save: String { isZh ? "保存" : "Save" }
    static var cancel: String { isZh ? "取消" : "Cancel" }
    static var add: String { isZh ? "添加" : "Add" }
    static var create: String { isZh ? "创建" : "Create" }
    static var delete: String { isZh ? "删除" : "Delete" }
    static var enabled: String { isZh ? "启用" : "Enabled" }
    static var disabled: String { isZh ? "禁用" : "Disabled" }
    static var builtin: String { isZh ? "内置" : "Built-in" }
    static var custom: String { isZh ? "自定义" : "Custom" }
    static var all: String { isZh ? "全部" : "All" }
    static var template: String { isZh ? "模板" : "Template" }

    // MARK: - New File
    static var newFileTemplate: String { isZh ? "新建文件模板" : "New File Template" }
    static var fileName: String { isZh ? "文件名" : "File Name" }
    static var fileExtension: String { isZh ? "扩展名" : "Extension" }
    static var templateContent: String { isZh ? "模板内容（可选）" : "Template Content (optional)" }

    // MARK: - Send To
    static var targetPath: String { isZh ? "目标路径" : "Target Path" }
    static var addLocation: String { isZh ? "添加位置" : "Add Location" }
    static var copy: String { isZh ? "复制" : "Copy" }
    static var move: String { isZh ? "移动" : "Move" }

    // MARK: - Favorites
    static var addFavorite: String { isZh ? "添加常用" : "Add Favorite" }
    static var actionType: String { isZh ? "操作类型" : "Action Type" }
    static var openApp: String { isZh ? "打开应用" : "Open App" }
    static var terminalHere: String { isZh ? "终端打开" : "Terminal Here" }
    static var copyPath: String { isZh ? "复制路径" : "Copy Path" }
    static var newFolder: String { isZh ? "新建文件夹" : "New Folder" }
    static var showInMainMenu: String { isZh ? "显示在主菜单" : "Show in Main Menu" }
    static var appName: String { isZh ? "应用名称" : "App Name" }

    // MARK: - Quick Action
    static var newQuickAction: String { isZh ? "新建快速操作" : "New Quick Action" }
    static var menuPath: String { isZh ? "菜单路径" : "Menu Path" }
    static var appliesTo: String { isZh ? "适用范围" : "Applies To" }
    static var script: String { isZh ? "脚本" : "Script" }

    // MARK: - Main Menu
    static var newMainMenuItem: String { isZh ? "新建主菜单项" : "New Main Menu Item" }
    static var rightClickActions: String { isZh ? "自定义右键操作" : "Custom right-click actions" }

    // MARK: - File types
    static var fileTypeAll: String { isZh ? "所有文件" : "All Files" }
    static var fileTypeFolders: String { isZh ? "文件夹" : "Folders" }
    static var fileTypeText: String { isZh ? "文本" : "Text" }
    static var fileTypeImages: String { isZh ? "图片" : "Images" }
    static var fileTypeVideo: String { isZh ? "视频" : "Video" }
    static var fileTypeAudio: String { isZh ? "音频" : "Audio" }

    // MARK: - File type display (existing map uses ServiceItem.fileTypeDisplay)
    static func fileTypeName(_ uti: String) -> String {
        switch uti {
        case "public.item": return isZh ? "文件" : "Files"
        case "public.data": return isZh ? "数据" : "All"
        case "public.folder": return isZh ? "文件夹" : "Folders"
        case "public.image": return isZh ? "图片" : "Images"
        case "public.text": return isZh ? "文本" : "Text"
        case "public.movie": return isZh ? "视频" : "Video"
        case "public.audio": return isZh ? "音频" : "Audio"
        default: return uti
        }
    }
}
