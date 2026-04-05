import Foundation
import CoreGraphics
import AppKit

// --- CLI Argument Parsing ---
var showHeader = true
var isTsv = false
var isJson = false
var hideEmptyTitle = false
var targetPIDForWindowIDs: pid_t? = nil
var focusPID: pid_t? = nil
var focusGrep: String? = nil
var switchToWorkspaceIndex: Int? = nil
var completionsShell: String? = nil
var customColumnsPassed = false

var columnsRaw = "pid,app,win_title"

let args = CommandLine.arguments.dropFirst()
var iter = args.makeIterator()

while let arg = iter.next() {
    switch arg {
    case "--no-header":
        showHeader = false
    case "--tsv":
        isTsv = true
    case "--json":
        isJson = true
    case "--hide-empty-title":
        hideEmptyTitle = true
    case "--switch-to-workspace":
        if let val = iter.next(), let index = Int(val) { switchToWorkspaceIndex = index }
        else { print("Error: --switch-to-workspace requires an integer (1-9)."); exit(1) }
    case "--get-window-ids-by-pid":
        if let val = iter.next(), let pid = pid_t(val) { targetPIDForWindowIDs = pid } 
        else { print("Error: --get-window-ids-by-pid requires a valid integer PID."); exit(1) }
    case "--focus-app-by-pid":
        if let val = iter.next(), let pid = pid_t(val) { focusPID = pid } 
        else { print("Error: --focus-app-by-pid requires a valid integer PID."); exit(1) }
    case "--focus-app-by-grep":
        if let val = iter.next() { focusGrep = val } 
        else { print("Error: --focus-app-by-grep requires a search string."); exit(1) }
    case "--completions":
        if let val = iter.next() { completionsShell = val.lowercased() } 
        else { print("Error: --completions requires a shell (bash or zsh)."); exit(1) }
    case "--help":
        print("""
        Usage: ListOSWindows [options]
        
        Options:
          --no-header               Omit the column headers and divider line.
          --tsv                     Output as Tab-Separated Values instead of padded columns.
          --json                    Output as a formatted JSON array. Mutually exclusive with --tsv.
                                    Automatically excludes windows with empty titles.
          --hide-empty-title        Omit rows with empty window titles in standard/TSV output. 
                                    Retains exactly one row per app if the app ONLY has empty-titled windows.
          --columns <csv>           Comma-separated list of columns to display.
                                    Default (Standard): pid,app,win_title
                                    Default (JSON): win_id,pid,app,win_title
          
        Actions (Bypass standard output):
          --get-window-ids-by-pid <PID>   Output window IDs for a specific PID (one per line).
          --focus-app-by-pid <PID>        Focuses the application by its PID.
          --focus-app-by-grep <STR>       Fuzzy matches app name or window title and focuses it.
          --switch-to-workspace <1-9>     Simulates Ctrl+[Number] to switch Virtual Desktops.
                                          *Requires Mission Control shortcuts enabled in System Settings.*
          --completions <shell>           Outputs shell completions for 'bash' or 'zsh'.
        
        Available Columns:
          win_id    The global CoreGraphics Window ID.
          pid       The Process ID owning the window.
          ppid      The Parent Process ID (resolved via ps).
          app       The Application Name.
          win_title The specific Window Title.
        """)
        exit(0)
    case "--columns":
        customColumnsPassed = true
        if let val = iter.next() { columnsRaw = val } 
        else { print("Error: --columns requires a comma-separated list of column names."); exit(1) }
    default:
        print("Unknown argument: \(arg). Use --help for usage.")
        exit(1)
    }
}

// --- Validation & Overrides ---
if isTsv && isJson {
    print("Error: --tsv and --json are mutually exclusive.")
    exit(1)
}

// Override default columns for JSON to ensure win_id is included unless explicitly customized
if isJson && !customColumnsPassed {
    columnsRaw = "win_id,pid,app,win_title"
}

// --- Exclusive Action: Shell Completions ---
if let shell = completionsShell {
    if shell == "bash" {
        print("""
        # Bash completion for ListOSWindows
        _ListOSWindows() {
            local cur prev opts
            COMPREPLY=()
            cur="${COMP_WORDS[COMP_CWORD]}"
            prev="${COMP_WORDS[COMP_CWORD-1]}"
            opts="--no-header --tsv --json --hide-empty-title --columns --get-window-ids-by-pid --focus-app-by-pid --focus-app-by-grep --switch-to-workspace --completions --help"

            if [[ ${cur} == -* ]] ; then
                COMPREPLY=( $(compgen -W "${opts}" -- ${cur}) )
                return 0
            fi
        }
        complete -F _ListOSWindows ListOSWindows
        """)
    } else if shell == "zsh" {
        print("""
        # Zsh completion for ListOSWindows
        _ListOSWindows() {
            local -a opts
            opts=(
                '--no-header[Omit the column headers and divider line]'
                '--tsv[Output as Tab-Separated Values instead of padded columns]'
                '--json[Output as a formatted JSON array]'
                '--hide-empty-title[Omit rows with empty window titles]'
                '--columns[Comma-separated list of columns to display]:columns: '
                '--get-window-ids-by-pid[Output window IDs for a specific PID]:pid: '
                '--focus-app-by-pid[Focuses the application by its PID]:pid: '
                '--focus-app-by-grep[Fuzzy matches app name or window title and focuses it]:grep_string: '
                '--switch-to-workspace[Simulates Ctrl+Number to switch Virtual Desktops]:workspace_number:(1 2 3 4 5 6 7 8 9)'
                '--completions[Generate completion script for shell]:shell:(bash zsh)'
                '--help[Show help output]'
            )
            _describe 'options' opts
        }
        compdef _ListOSWindows ListOSWindows
        """)
    } else {
        print("Error: Unsupported shell '\(shell)'. Please use 'bash' or 'zsh'.")
        exit(1)
    }
    exit(0)
}

// --- Exclusive Action: Switch Workspace ---
if let spaceIndex = switchToWorkspaceIndex {
    let keycodes: [Int: CGKeyCode] = [
        1: 18, 2: 19, 3: 20, 4: 21, 5: 23, 6: 22, 7: 26, 8: 28, 9: 25
    ]
    
    guard let keyCode = keycodes[spaceIndex] else {
        print("Error: Only Workspaces 1-9 are supported by keyboard simulation.")
        exit(1)
    }
    
    guard let source = CGEventSource(stateID: .hidSystemState) else { exit(1) }
    
    let keyDown = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: true)
    let keyUp = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: false)
    
    keyDown?.flags = .maskControl
    keyUp?.flags = .maskControl
    
    keyDown?.post(tap: .cghidEventTap)
    Thread.sleep(forTimeInterval: 0.01)
    keyUp?.post(tap: .cghidEventTap)
    
    exit(0)
}

// --- Window Focusing Helper ---
func focusApplication(pid: pid_t, targetWindowTitle: String? = nil) {
    guard let app = NSRunningApplication(processIdentifier: pid) else {
        print("Error: Could not find running application with PID \(pid)")
        exit(1)
    }
    
    app.activate(options: .activateIgnoringOtherApps)
    
    if let titleToRaise = targetWindowTitle, !titleToRaise.isEmpty {
        let axApp = AXUIElementCreateApplication(pid)
        var axWindows: CFTypeRef?
        
        if AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &axWindows) == .success {
            if let windowsArray = axWindows as? [AXUIElement] {
                for window in windowsArray {
                    var axTitle: CFTypeRef?
                    if AXUIElementCopyAttributeValue(window, kAXTitleAttribute as CFString, &axTitle) == .success {
                        if let title = axTitle as? String, title == titleToRaise {
                            AXUIElementPerformAction(window, kAXRaiseAction as CFString)
                            break
                        }
                    }
                }
            }
        }
    }
    exit(0)
}

// --- Exclusive Action: Focus by PID ---
if let pid = focusPID {
    focusApplication(pid: pid)
}

// --- Exclusive Action: Focus by Grep ---
if let grepStr = focusGrep {
    let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements)
    guard let windowInfoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
        exit(1)
    }
    
    for window in windowInfoList {
        let layer = window[kCGWindowLayer as String] as? Int ?? 0
        guard layer == 0 else { continue }
        
        let appName = window[kCGWindowOwnerName as String] as? String ?? ""
        let winTitle = window[kCGWindowName as String] as? String ?? ""
        
        let appMatch = appName.range(of: grepStr, options: [.caseInsensitive, .regularExpression]) != nil
        let winMatch = winTitle.range(of: grepStr, options: [.caseInsensitive, .regularExpression]) != nil
        
        if appMatch || winMatch {
            let pid = window[kCGWindowOwnerPID as String] as? pid_t ?? 0
            focusApplication(pid: pid, targetWindowTitle: winTitle)
        }
    }
    print("Error: No window or application found matching '\(grepStr)'.")
    exit(1)
}

// --- Exclusive Action: Get Window IDs by PID ---
if let targetPID = targetPIDForWindowIDs {
    let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements)
    guard let windowInfoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
        exit(1)
    }
    
    for window in windowInfoList {
        let pid = window[kCGWindowOwnerPID as String] as? pid_t ?? 0
        let layer = window[kCGWindowLayer as String] as? Int ?? 0
        
        if pid == targetPID && layer == 0 {
            let winID = window[kCGWindowNumber as String] as? Int ?? 0
            print(winID)
        }
    }
    exit(0)
}

// --- Column Configuration ---
enum Column: String {
    case win_id, pid, ppid, app, win_title
    
    var headerName: String {
        switch self {
        case .win_id: return "WIN_ID"
        case .pid: return "PID"
        case .ppid: return "PPID"
        case .app: return "APP NAME"
        case .win_title: return "WINDOW TITLE"
        }
    }
    
    var jsonKey: String {
        switch self {
        case .win_id: return "win_id"
        case .pid: return "pid"
        case .ppid: return "ppid"
        case .app: return "app"
        case .win_title: return "window_title"
        }
    }
    
    var defaultWidth: Int {
        switch self {
        case .win_id: return 10
        case .pid: return 8
        case .ppid: return 8
        case .app: return 20
        case .win_title: return 0 // Title is always last, no padding needed
        }
    }
}

let selectedColumns: [Column] = columnsRaw
    .split(separator: ",")
    .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
    .compactMap { Column(rawValue: $0) }

if selectedColumns.isEmpty {
    print("Error: No valid columns selected. Use --help for available columns.")
    exit(1)
}

// --- Shared State & Caching ---
var ppidCache = [pid_t: String]()

@MainActor
func getPPID(for pid: pid_t) -> String {
    if let cached = ppidCache[pid] { return cached }
    
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/bin/ps")
    task.arguments = ["-o", "ppid=", "-p", "\(pid)"]
    
    let pipe = Pipe()
    task.standardOutput = pipe
    task.standardError = Pipe() 
    
    do {
        try task.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) {
            let lines = output.components(separatedBy: .newlines)
            if let lastLine = lines.last?.trimmingCharacters(in: .whitespacesAndNewlines), !lastLine.isEmpty {
                ppidCache[pid] = lastLine
                return lastLine
            }
        }
    } catch {}
    
    ppidCache[pid] = "-"
    return "-"
}

// --- Data Fetching ---
let nsWorkspace = NSWorkspace.shared
let regularApps = nsWorkspace.runningApplications.filter { $0.activationPolicy == .regular }
let regularAppPIDs = Set(regularApps.map { $0.processIdentifier })

let options = CGWindowListOption(arrayLiteral: .excludeDesktopElements)

guard let windowInfoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
    print("Error: Failed to fetch window list from WindowServer.")
    exit(1)
}

struct WindowData {
    let winID: Int
    let pid: pid_t
    let appName: String
    let winTitle: String
}

var rawWindows = [WindowData]()
var pidsWithTitledWindows = Set<pid_t>()

for window in windowInfoList {
    let pid = window[kCGWindowOwnerPID as String] as? pid_t ?? 0
    guard regularAppPIDs.contains(pid) else { continue }
    
    let windowLayer = window[kCGWindowLayer as String] as? Int ?? 0
    guard windowLayer == 0 else { continue }
    
    let winID = window[kCGWindowNumber as String] as? Int ?? 0
    let appName = window[kCGWindowOwnerName as String] as? String ?? "Unknown"
    let winTitle = (window[kCGWindowName as String] as? String ?? "").trimmingCharacters(in: .whitespaces)
    
    if winTitle.isEmpty && appName == "Unknown" { continue }
    
    rawWindows.append(WindowData(winID: winID, pid: pid, appName: appName, winTitle: winTitle))
    
    if !winTitle.isEmpty {
        pidsWithTitledWindows.insert(pid)
    }
}

// --- Header Generation ---
if showHeader && !isJson {
    let headerParts = selectedColumns.map { col -> String in
        if isTsv { return col.headerName }
        if col == selectedColumns.last { return col.headerName }
        return col.headerName.padding(toLength: col.defaultWidth, withPad: " ", startingAt: 0)
    }
    
    print(headerParts.joined(separator: isTsv ? "\t" : " "))
    if !isTsv {
        print(String(repeating: "-", count: 100))
    }
}

// --- Row Generation & Deduplication ---
var seenRows = Set<String>()
var seenEmptyPIDs = Set<pid_t>()
var jsonOutputArray = [[String: Any]]()

for window in rawWindows {
    let hasTitle = !window.winTitle.isEmpty
    
    // Aggressive JSON Filter: Never include empty titles
    if isJson && !hasTitle {
        continue
    }
    
    // Standard Filter: Allow exactly one empty window per app if no titles exist
    if hideEmptyTitle && !isJson && !hasTitle {
        if pidsWithTitledWindows.contains(window.pid) {
            continue
        } else {
            if seenEmptyPIDs.contains(window.pid) { continue } 
            else { seenEmptyPIDs.insert(window.pid) }
        }
    }
    
    lazy var ppid = getPPID(for: window.pid)
    
    let dedupParts = selectedColumns.map { col -> String in
        switch col {
        case .win_id: return String(window.winID)
        case .pid: return String(window.pid)
        case .ppid: return ppid
        case .app: return window.appName
        case .win_title: return window.winTitle
        }
    }
    let dedupKey = dedupParts.joined(separator: "\t")
    
    if !seenRows.contains(dedupKey) {
        seenRows.insert(dedupKey)
        
        if isJson {
            var rowDict = [String: Any]()
            for col in selectedColumns {
                switch col {
                case .win_id: rowDict[col.jsonKey] = window.winID
                case .pid: rowDict[col.jsonKey] = window.pid
                case .ppid: rowDict[col.jsonKey] = Int(ppid) ?? 0 
                case .app: rowDict[col.jsonKey] = window.appName
                case .win_title: rowDict[col.jsonKey] = window.winTitle
                }
            }
            jsonOutputArray.append(rowDict)
        } else {
            let rowParts = selectedColumns.map { col -> String in
                var rawValue = ""
                switch col {
                case .win_id: rawValue = String(window.winID)
                case .pid: rawValue = String(window.pid)
                case .ppid: rawValue = ppid
                case .app: rawValue = window.appName
                case .win_title: rawValue = window.winTitle
                }
                
                if isTsv { return rawValue }
                if col == selectedColumns.last { return rawValue }
                return rawValue.padding(toLength: col.defaultWidth, withPad: " ", startingAt: 0)
            }
            print(rowParts.joined(separator: isTsv ? "\t" : " "))
        }
    }
}

// --- Final JSON Print ---
if isJson {
    do {
        let jsonData = try JSONSerialization.data(withJSONObject: jsonOutputArray, options: [.prettyPrinted, .sortedKeys])
        if let jsonString = String(data: jsonData, encoding: .utf8) {
            print(jsonString)
        }
    } catch {
        print("Error: Failed to serialize JSON output - \(error.localizedDescription)")
        exit(1)
    }
}
