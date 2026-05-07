import Foundation

struct NewFilePreset: Identifiable {
    let id = UUID()
    let name: String
    let fileExtension: String
    let uti: String
    let script: String
    let category: PresetCategory

    enum PresetCategory: String, CaseIterable {
        case document = "Document"
        case data = "Data"
        case code = "Code"
        case web = "Web"
    }

    static let all: [NewFilePreset] = documentPresets + dataPresets + codePresets + webPresets

    // MARK: - Document

    static let documentPresets: [NewFilePreset] = [
        .init(name: "New File/Plain Text (.txt)", fileExtension: "txt", uti: "public.plain-text",
              script: "touch \"$1/Untitled.txt\"", category: .document),
        .init(name: "New File/Markdown (.md)", fileExtension: "md", uti: "net.daringfireball.markdown",
              script: "touch \"$1/Untitled.md\"", category: .document),
        .init(name: "New File/Rich Text (.rtf)", fileExtension: "rtf", uti: "public.rtf",
              script: "cat > \"$1/Untitled.rtf\" << 'EOF'\n{\\rtf1\\ansi\\deff0\n{\\fonttbl {\\f0 Helvetica;}}\n\\f0\\fs24 Untitled\n}\nEOF", category: .document),
        .init(name: "New File/Word (.docx)", fileExtension: "docx", uti: "org.openxmlformats.wordprocessingml.document",
              script: "touch \"$1/Untitled.docx\"", category: .document),
        .init(name: "New File/Word 97 (.doc)", fileExtension: "doc", uti: "com.microsoft.word.doc",
              script: "touch \"$1/Untitled.doc\"", category: .document),
        .init(name: "New File/Excel (.xlsx)", fileExtension: "xlsx", uti: "org.openxmlformats.spreadsheetml.sheet",
              script: "touch \"$1/Untitled.xlsx\"", category: .document),
        .init(name: "New File/Excel 97 (.xls)", fileExtension: "xls", uti: "com.microsoft.excel.xls",
              script: "touch \"$1/Untitled.xls\"", category: .document),
        .init(name: "New File/PowerPoint (.pptx)", fileExtension: "pptx", uti: "org.openxmlformats.presentationml.presentation",
              script: "touch \"$1/Untitled.pptx\"", category: .document),
        .init(name: "New File/PowerPoint 97 (.ppt)", fileExtension: "ppt", uti: "com.microsoft.powerpoint.ppt",
              script: "touch \"$1/Untitled.ppt\"", category: .document),
        .init(name: "New File/Keynote (.key)", fileExtension: "key", uti: "com.apple.iwork.keynote.sffkey",
              script: "touch \"$1/Untitled.key\"", category: .document),
        .init(name: "New File/Pages (.pages)", fileExtension: "pages", uti: "com.apple.iwork.pages.sffpages",
              script: "touch \"$1/Untitled.pages\"", category: .document),
    ]

    // MARK: - Data

    static let dataPresets: [NewFilePreset] = [
        .init(name: "New File/JSON (.json)", fileExtension: "json", uti: "public.json",
              script: "echo '{}' > \"$1/Untitled.json\"", category: .data),
        .init(name: "New File/YAML (.yaml)", fileExtension: "yaml", uti: "public.yaml",
              script: "touch \"$1/Untitled.yaml\"", category: .data),
        .init(name: "New File/YAML (.yml)", fileExtension: "yml", uti: "public.yaml",
              script: "touch \"$1/Untitled.yml\"", category: .data),
        .init(name: "New File/Properties (.properties)", fileExtension: "properties", uti: "com.sun.java-source",
              script: "touch \"$1/Untitled.properties\"", category: .data),
        .init(name: "New File/CSV (.csv)", fileExtension: "csv", uti: "public.comma-separated-values-text",
              script: "touch \"$1/Untitled.csv\"", category: .data),
        .init(name: "New File/XML (.xml)", fileExtension: "xml", uti: "public.xml",
              script: "echo '<?xml version=\"1.0\" encoding=\"UTF-8\"?>' > \"$1/Untitled.xml\"", category: .data),
        .init(name: "New File/SQL (.sql)", fileExtension: "sql", uti: "public.plain-text",
              script: "touch \"$1/Untitled.sql\"", category: .data),
        .init(name: "New File/Config (.conf)", fileExtension: "conf", uti: "public.plain-text",
              script: "touch \"$1/Untitled.conf\"", category: .data),
    ]

    // MARK: - Code

    static let codePresets: [NewFilePreset] = [
        .init(name: "New File/Java (.java)", fileExtension: "java", uti: "com.sun.java-source",
              script: "cat > \"$1/Untitled.java\" << 'EOF'\npublic class Main {\n    public static void main(String[] args) {\n        System.out.println(\"Hello\");\n    }\n}\nEOF", category: .code),
        .init(name: "New File/Shell Script (.sh)", fileExtension: "sh", uti: "public.shell-script",
              script: "cat > \"$1/Untitled.sh\" << 'EOF'\n#!/bin/zsh\n\nEOF", category: .code),
        .init(name: "New File/Python (.py)", fileExtension: "py", uti: "public.python-script",
              script: "touch \"$1/Untitled.py\"", category: .code),
        .init(name: "New File/Go (.go)", fileExtension: "go", uti: "public.go-source",
              script: "cat > \"$1/Untitled.go\" << 'EOF'\npackage main\n\nimport \"fmt\"\n\nfunc main() {\n\tfmt.Println(\"Hello\")\n}\nEOF", category: .code),
        .init(name: "New File/Rust (.rs)", fileExtension: "rs", uti: "public.rust-source",
              script: "cat > \"$1/Untitled.rs\" << 'EOF'\nfn main() {\n    println!(\"Hello\");\n}\nEOF", category: .code),
        .init(name: "New File/Swift (.swift)", fileExtension: "swift", uti: "public.swift-source",
              script: "touch \"$1/Untitled.swift\"", category: .code),
        .init(name: "New File/JavaScript (.js)", fileExtension: "js", uti: "com.netscape.javascript-source",
              script: "touch \"$1/Untitled.js\"", category: .code),
        .init(name: "New File/TypeScript (.ts)", fileExtension: "ts", uti: "public.typescript-source",
              script: "touch \"$1/Untitled.ts\"", category: .code),
        .init(name: "New File/C++ (.cpp)", fileExtension: "cpp", uti: "public.c-plus-plus-source",
              script: "cat > \"$1/Untitled.cpp\" << 'EOF'\n#include <iostream>\n\nint main() {\n    std::cout << \"Hello\" << std::endl;\n    return 0;\n}\nEOF", category: .code),
        .init(name: "New File/C Header (.h)", fileExtension: "h", uti: "public.c-header",
              script: "cat > \"$1/Untitled.h\" << 'EOF'\n#pragma once\n\nEOF", category: .code),
        .init(name: "New File/Ruby (.rb)", fileExtension: "rb", uti: "public.ruby-script",
              script: "touch \"$1/Untitled.rb\"", category: .code),
    ]

    // MARK: - Web

    static let webPresets: [NewFilePreset] = [
        .init(name: "New File/HTML (.html)", fileExtension: "html", uti: "public.html",
              script: "cat > \"$1/Untitled.html\" << 'EOF'\n<!DOCTYPE html>\n<html lang=\"en\">\n<head><meta charset=\"UTF-8\"><meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\"><title>Untitled</title></head>\n<body></body>\n</html>\nEOF", category: .web),
        .init(name: "New File/CSS (.css)", fileExtension: "css", uti: "public.css",
              script: "touch \"$1/Untitled.css\"", category: .web),
    ]

}
