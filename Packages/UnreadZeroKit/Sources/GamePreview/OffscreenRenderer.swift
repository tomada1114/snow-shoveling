import Foundation
import GameRendering
import ImageIO
import Metal
import SpriteKit
import UniformTypeIdentifiers

struct PreviewError: Error, CustomStringConvertible {
    var description: String

    init(_ description: String) {
        self.description = description
    }
}

/// 描いた 1 枚。左上が原点の BGRA。
struct Frame {
    let width: Int
    let height: Int
    let pixels: [UInt8]

    /// シーンの座標（原点は左下）にある画素の色を 0〜1 で返す。
    func color(at point: CGPoint) -> Theme.RGB {
        let column = min(max(Int(point.x), 0), width - 1)
        let row = min(max(height - 1 - Int(point.y), 0), height - 1)
        let offset = (row * width + column) * 4
        return Theme.RGB(
            Double(pixels[offset + 2]) / 255, Double(pixels[offset + 1]) / 255,
            Double(pixels[offset]) / 255,
        )
    }

    func writePNG(to url: URL) throws {
        let bitmapInfo: CGBitmapInfo = [
            .byteOrder32Little,
            CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue),
        ]
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let image = CGImage(
                  width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
                  bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
                  bitmapInfo: bitmapInfo,
                  provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent,
              ),
              let destination = CGImageDestinationCreateWithURL(
                  url as CFURL, UTType.png.identifier as CFString, 1, nil,
              )
        else { throw PreviewError("could not create the image for \(url.path)") }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw PreviewError("could not write \(url.path)")
        }
    }
}

/// シーンを SKView なしで描く。時刻は呼ぶ側が決めるので、同じ操作列からは同じ絵になる。
@MainActor
final class OffscreenRenderer {
    private let queue: any MTLCommandQueue
    private let texture: any MTLTexture
    private let renderer: SKRenderer
    private let pass = MTLRenderPassDescriptor()
    private let size: CGSize

    init(scene: SKScene) throws {
        guard let device = MTLCreateSystemDefaultDevice(),
              let commandQueue = device.makeCommandQueue()
        else {
            throw PreviewError("Metal is not available")
        }
        size = scene.size
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .bgra8Unorm, width: Int(size.width), height: Int(size.height),
            mipmapped: false,
        )
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .shared
        guard let target = device.makeTexture(descriptor: descriptor) else {
            throw PreviewError("could not create the render target")
        }
        queue = commandQueue
        texture = target
        renderer = SKRenderer(device: device)
        renderer.scene = scene
        pass.colorAttachments[0].texture = target
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        // SKRenderer は背景色を塗らないことがあるため、クリア色をシーンに合わせる。
        if let background = scene.backgroundColor.usingColorSpace(.sRGB) {
            pass.colorAttachments[0].clearColor = MTLClearColor(
                red: background.redComponent, green: background.greenComponent,
                blue: background.blueComponent, alpha: 1,
            )
        }
    }

    /// シーンをその時刻まで進める（`SKScene.update` とアクションが動く）。描きはしない。
    func update(atTime time: TimeInterval) {
        renderer.update(atTime: time)
    }

    func render() throws -> Frame {
        guard let commandBuffer = queue.makeCommandBuffer() else {
            throw PreviewError("could not create a command buffer")
        }
        renderer.render(
            withViewport: CGRect(origin: .zero, size: size),
            commandBuffer: commandBuffer, renderPassDescriptor: pass,
        )
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        guard commandBuffer.status == .completed else { throw PreviewError("rendering failed") }
        let width = texture.width
        let height = texture.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        texture.getBytes(
            &pixels, bytesPerRow: width * 4,
            from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0,
        )
        return Frame(width: width, height: height, pixels: pixels)
    }
}
