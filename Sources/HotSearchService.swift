import Foundation

/// 单条热搜
struct HotItem: Codable, Equatable {
    var rank: Int      // 过滤广告后的连续编号，从 1 开始
    var word: String   // 热搜词
    var hot: Int       // 热度值
    var tag: String    // 新 / 热 / 沸 / 爆 等标签，可能为空
}

enum HotError: LocalizedError {
    case http(Int)
    case badPayload
    case emptyList
    case network(String)

    var errorDescription: String? {
        switch self {
        case .http(let code): return "接口返回 HTTP \(code)"
        case .badPayload:     return "返回内容无法解析"
        case .emptyList:      return "未取到热搜条目"
        case .network(let m): return m
        }
    }
}

final class HotSearchService {
    static let shared = HotSearchService()

    private let endpoint = URL(string: "https://weibo.com/ajax/side/hotSearch")!
    private let session: URLSession

    private init() {
        let cfg = URLSessionConfiguration.ephemeral
        cfg.timeoutIntervalForRequest = 12
        cfg.timeoutIntervalForResource = 20
        cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
        session = URLSession(configuration: cfg)
    }

    func fetch(completion: @escaping (Result<[HotItem], Error>) -> Void) {
        var req = URLRequest(url: endpoint)
        req.httpMethod = "GET"
        // 微博接口对 UA / Referer / Origin 有校验，缺一不可
        req.setValue("Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36",
                     forHTTPHeaderField: "User-Agent")
        req.setValue("https://weibo.com/", forHTTPHeaderField: "Referer")
        req.setValue("https://weibo.com", forHTTPHeaderField: "Origin")
        req.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        req.setValue("zh-CN,zh;q=0.9,en;q=0.8", forHTTPHeaderField: "Accept-Language")
        req.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")

        session.dataTask(with: req) { data, resp, err in
            if let err = err {
                completion(.failure(HotError.network(err.localizedDescription)))
                return
            }
            guard let http = resp as? HTTPURLResponse else {
                completion(.failure(HotError.badPayload))
                return
            }
            guard http.statusCode == 200 else {
                completion(.failure(HotError.http(http.statusCode)))
                return
            }
            guard let data = data, let env = try? JSONDecoder().decode(Envelope.self, from: data) else {
                completion(.failure(HotError.badPayload))
                return
            }

            let raws = env.data?.realtime ?? []
            var list: [HotItem] = []
            for r in raws {
                // 广告位：is_ad == 1，且 realpos 为空
                if r.isAd == 1 { continue }
                guard r.realpos != nil else { continue }
                guard let w = r.word?.trimmingCharacters(in: .whitespacesAndNewlines), !w.isEmpty else { continue }
                list.append(HotItem(rank: list.count + 1,
                                    word: w,
                                    hot: r.num ?? 0,
                                    tag: (r.labelName ?? "").trimmingCharacters(in: .whitespaces)))
            }

            if list.isEmpty {
                completion(.failure(HotError.emptyList))
            } else {
                completion(.success(list))
            }
        }.resume()
    }
}

private struct Envelope: Decodable {
    let data: Payload?

    struct Payload: Decodable {
        let realtime: [Raw]?
    }

    struct Raw: Decodable {
        let word: String?
        let num: Int?
        let isAd: Int?
        let realpos: Int?
        let labelName: String?

        enum CodingKeys: String, CodingKey {
            case word, num, realpos
            case isAd    = "is_ad"
            case labelName = "label_name"
        }
    }
}
