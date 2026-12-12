/*   Copyright 2026 Sellwild

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
*/

import Foundation

/// Gzip framing for auction request bodies (Sellwild fork addition).
///
/// Prebid Server decompresses a gzip request body when the request URL carries
/// `gzip=1` (see `ParametrizedDecompressionHandler` in prebid-server-java).
/// `Content-Encoding` is deliberately not set: Prebid Server keys only on the
/// parameter.
///
/// `NSData.compressed(using: .zlib)` returns raw DEFLATE (RFC 1951), so this adds
/// the RFC 1952 header and the CRC-32 / length trailer around it. No extra
/// library is linked.
@objc(SWPBGzipEncoder) @_spi(SWPBMInternal) public final class GzipEncoder: NSObject {

    /// The query parameter Prebid Server reads to decompress the body.
    static let queryItem = URLQueryItem(name: "gzip", value: "1")

    /// Returns `data` as a gzip member, or nil when compression fails.
    @objc public static func gzip(_ data: Data) -> Data? {
        guard let deflated = try? (data as NSData).compressed(using: .zlib) as Data else {
            return nil
        }
        var out = Data(capacity: deflated.count + 18)
        // ID1 ID2 CM FLG MTIME(4) XFL OS(255 = unknown)
        out.append(contentsOf: [0x1f, 0x8b, 0x08, 0x00, 0, 0, 0, 0, 0x00, 0xff])
        out.append(deflated)
        appendLittleEndian(crc32(data), to: &out)
        appendLittleEndian(UInt32(truncatingIfNeeded: data.count), to: &out)
        return out
    }

    /// Returns `urlString` with `gzip=1` added to its query, or nil if it is not a URL.
    @objc public static func urlAddingGzipParameter(_ urlString: String) -> String? {
        guard var components = URLComponents(string: urlString) else { return nil }
        var items = components.queryItems ?? []
        items.removeAll { $0.name == queryItem.name }
        items.append(queryItem)
        components.queryItems = items
        return components.string
    }

    private static func appendLittleEndian(_ value: UInt32, to data: inout Data) {
        for shift in stride(from: 0, to: 32, by: 8) {
            data.append(UInt8(truncatingIfNeeded: value >> UInt32(shift)))
        }
    }

    private static let crcTable: [UInt32] = (0..<256).map { index -> UInt32 in
        var crc = UInt32(index)
        for _ in 0..<8 {
            crc = (crc & 1) != 0 ? (0xEDB8_8320 ^ (crc >> 1)) : (crc >> 1)
        }
        return crc
    }

    static func crc32(_ data: Data) -> UInt32 {
        var crc: UInt32 = 0xFFFF_FFFF
        data.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            for byte in bytes {
                crc = crcTable[Int((crc ^ UInt32(byte)) & 0xFF)] ^ (crc >> 8)
            }
        }
        return crc ^ 0xFFFF_FFFF
    }
}
