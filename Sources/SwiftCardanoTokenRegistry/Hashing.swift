import Foundation
import SwiftNaCl

func blake2b256(_ data: Data) throws -> Data {
    try Hash().blake2b(data: data, digestSize: 32, encoder: RawEncoder.self)
}
