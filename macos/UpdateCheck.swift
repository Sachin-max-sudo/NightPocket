import Foundation

// The update check is never scheduled or repeated automatically. All URLs are
// constructed from bounded, validated release metadata from one public repo.
struct UpdateVersion: Comparable, CustomStringConvertible {
    let core: [Int]
    let prerelease: [String]
    static func parse(_ raw: String) -> UpdateVersion? {
        guard raw.utf8.count <= 96, raw.range(of: #"\A[0-9]+\.[0-9]+\.[0-9]+(?:-[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*)?(?:\+[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)*)?\z"#, options: .regularExpression) != nil else { return nil }
        let withoutBuild = raw.split(separator: "+", maxSplits: 1)[0]
        let parts = withoutBuild.split(separator: "-", maxSplits: 1)
        let numbers = parts[0].split(separator: ".")
        guard numbers.count == 3 else { return nil }
        var core: [Int] = []
        for n in numbers {
            guard n.count <= 9, n.count == 1 || n.first != "0", let value = Int(n) else { return nil }
            core.append(value)
        }
        let pre = parts.count == 2 ? parts[1].split(separator: ".").map(String.init) : []
        for item in pre {
            if item.allSatisfy({ $0.isASCII && $0.isNumber }) {
                guard item.count <= 9, item.count == 1 || item.first != "0" else { return nil }
            }
        }
        return UpdateVersion(core: core, prerelease: pre)
    }
    var description: String { core.map(String.init).joined(separator: ".") + (prerelease.isEmpty ? "" : "-" + prerelease.joined(separator: ".")) }
    static func <(lhs: Self, rhs: Self) -> Bool {
        if lhs.core != rhs.core { return lhs.core.lexicographicallyPrecedes(rhs.core) }
        if lhs.prerelease.isEmpty || rhs.prerelease.isEmpty { return !lhs.prerelease.isEmpty && rhs.prerelease.isEmpty }
        for (a, b) in zip(lhs.prerelease, rhs.prerelease) {
            if a == b { continue }
            let ai = a.allSatisfy({$0.isASCII && $0.isNumber}) ? Int(a) : nil
            let bi = b.allSatisfy({$0.isASCII && $0.isNumber}) ? Int(b) : nil
            if let ai, let bi { return ai < bi }
            if ai != nil { return true }
            if bi != nil { return false }
            return a < b
        }
        return lhs.prerelease.count < rhs.prerelease.count
    }
}
struct MacUpdate: Equatable {
    let version: UpdateVersion
    let isPrerelease: Bool
    let releaseURL: URL
}
enum UpdateCatalog {
    static let repository = "https://github.com/Sachin-max-sudo/NightPocket"
    static let endpoint = URL(string: "https://api.github.com/repos/Sachin-max-sudo/NightPocket/releases?per_page=10")!
    static let limit = 2 * 1024 * 1024
    static func latest(from data: Data) throws -> MacUpdate? {
        guard data.count <= limit, let rows = try JSONSerialization.jsonObject(with: data) as? [[String: Any]], rows.count <= 10 else { throw UpdateCheckError.invalid }
        var candidates: [MacUpdate] = []
        for row in rows {
            guard let draft = row["draft"] as? Bool, !draft,
                  let pre = row["prerelease"] as? Bool,
                  let tag = row["tag_name"] as? String, tag.utf8.count <= 100,
                  tag.range(of: #"\A[A-Za-z0-9][A-Za-z0-9._-]*\z"#, options: .regularExpression) != nil, !tag.contains(".."),
                  let page = row["html_url"] as? String, page == repository + "/releases/tag/" + tag,
                  let pageURL = URL(string: page),
                  let assets = row["assets"] as? [[String: Any]], assets.count <= 100 else { continue }
            for asset in assets {
                guard let name = asset["name"] as? String, let prefix = ["KeepMoon-Mac-", "NightPocket-Mac-"].first(where: {name.hasPrefix($0)}), name.hasSuffix(".dmg"), name.utf8.count <= 120,
                      let version = UpdateVersion.parse(String(name.dropFirst(prefix.count).dropLast(".dmg".count))),
                      let assetURL = asset["browser_download_url"] as? String,
                      assetURL == repository + "/releases/download/" + tag + "/" + name else { continue }
                candidates.append(MacUpdate(version: version, isPrerelease: pre || !version.prerelease.isEmpty, releaseURL: pageURL))
            }
        }
        return candidates.max { first, second in
            if first.version == second.version { return first.isPrerelease && !second.isPrerelease }
            return first.version < second.version
        }
    }
}
enum UpdateCheckError: Error { case invalid, unavailable, network }
// A serial delegate caps bytes before retaining them, rejects redirects, limits
// elapsed time, and runs only after an explicit button/menu click.
final class UpdateRequest: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private var bytes = Data()
    private var session: URLSession?
    private var completion: ((Result<MacUpdate?, Error>) -> Void)?
    init(completion: @escaping (Result<MacUpdate?, Error>) -> Void) { self.completion = completion }
    func start() {
        let config = URLSessionConfiguration.ephemeral
        config.urlCache = nil
        config.httpShouldSetCookies = false
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 15
        config.httpMaximumConnectionsPerHost = 1
        config.waitsForConnectivity = false
        let queue = OperationQueue(); queue.maxConcurrentOperationCount = 1
        let client = URLSession(configuration: config, delegate: self, delegateQueue: queue)
        session = client
        var request = URLRequest(url: UpdateCatalog.endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.httpMethod = "GET"
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("KeepMoon", forHTTPHeaderField: "User-Agent")
        client.dataTask(with: request).resume()
    }
    private func finish(_ result: Result<MacUpdate?, Error>) {
        guard let callback = completion else { return }
        completion = nil
        let old = session; session = nil; old?.invalidateAndCancel()
        callback(result)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
        finish(.failure(UpdateCheckError.unavailable))
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive response: URLResponse, completionHandler: @escaping (URLSession.ResponseDisposition) -> Void) {
        guard let http = response as? HTTPURLResponse, http.statusCode == 200, http.url == UpdateCatalog.endpoint,
              response.expectedContentLength <= Int64(UpdateCatalog.limit),
              http.mimeType?.lowercased().contains("json") == true else {
            completionHandler(.cancel); finish(.failure(UpdateCheckError.unavailable)); return
        }
        completionHandler(.allow)
    }
    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard completion != nil else { return }
        guard data.count <= UpdateCatalog.limit - bytes.count else { finish(.failure(UpdateCheckError.invalid)); return }
        bytes.append(data)
    }
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard completion != nil else { return }
        guard error == nil else { finish(.failure(UpdateCheckError.network)); return }
        do { finish(.success(try UpdateCatalog.latest(from: bytes))) } catch { finish(.failure(UpdateCheckError.invalid)) }
    }
}
